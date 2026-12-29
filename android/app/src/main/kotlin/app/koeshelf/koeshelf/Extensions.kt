package app.koeshelf.koeshelf

import android.app.Application
import android.content.Context
import android.content.SharedPreferences
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.LruCache
import androidx.core.content.edit
import androidx.core.content.pm.PackageInfoCompat
import androidx.preference.EditTextPreference
import androidx.preference.ListPreference
import androidx.preference.MultiSelectListPreference
import androidx.preference.Preference
import androidx.preference.PreferenceDataStore
import androidx.preference.PreferenceManager
import androidx.preference.TwoStatePreference
import eu.kanade.tachiyomi.AppInfo
import eu.kanade.tachiyomi.network.GET
import eu.kanade.tachiyomi.network.HttpException
import eu.kanade.tachiyomi.network.JavaScriptEngine
import eu.kanade.tachiyomi.network.NetworkHelper
import eu.kanade.tachiyomi.network.awaitSuccess
import eu.kanade.tachiyomi.source.ConfigurableSource
import eu.kanade.tachiyomi.source.Source
import eu.kanade.tachiyomi.source.SourceFactory
import eu.kanade.tachiyomi.source.model.Filter
import eu.kanade.tachiyomi.source.model.MangasPage
import eu.kanade.tachiyomi.source.model.Page
import eu.kanade.tachiyomi.source.model.SChapter
import eu.kanade.tachiyomi.source.model.SManga
import eu.kanade.tachiyomi.source.online.HttpSource
import eu.kanade.tachiyomi.source.sourcePreferences
import eu.kanade.tachiyomi.util.lang.Hash
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.protobuf.ProtoBuf
import mihon.data.dalvik.DelegateLastClassLoaderCompat
import mihon.source.StoreIndex
import org.json.JSONArray
import org.json.JSONObject
import uy.kohesive.injekt.Injekt
import uy.kohesive.injekt.api.addSingleton
import uy.kohesive.injekt.api.addSingletonFactory
import java.io.File
import java.io.IOException
import java.util.concurrent.ConcurrentHashMap

private const val FLAGS = PackageManager.GET_CONFIGURATIONS or PackageManager.GET_META_DATA
private const val MAX_IMAGE = 40L * 1024 * 1024
/** Ключ основного списка сайтов. */
private const val MAIN_KEY = "9add655a78e96c4ec7a53ef89dccb557cb5d767489fac5e785d671a5a75d4da2"
private const val MAX_APK = 60L * 1024 * 1024

/** Настройки расширения лежат в его собственном файле, отдельно от настроек приложения. */
private class SourceStore(private val p: SharedPreferences) : PreferenceDataStore() {
    override fun getBoolean(key: String, defValue: Boolean) = p.getBoolean(key, defValue)
    override fun putBoolean(key: String, value: Boolean) = p.edit { putBoolean(key, value) }
    override fun getString(key: String, defValue: String?): String? = p.getString(key, defValue)
    override fun putString(key: String, value: String?) = p.edit { putString(key, value) }
    override fun getStringSet(key: String, defValues: Set<String>?): Set<String>? = p.getStringSet(key, defValues)
    override fun putStringSet(key: String, values: Set<String>?) = p.edit { putStringSet(key, values) }
    override fun getInt(key: String, defValue: Int) = p.getInt(key, defValue)
    override fun putInt(key: String, value: Int) = p.edit { putInt(key, value) }
    override fun getLong(key: String, defValue: Long) = p.getLong(key, defValue)
    override fun putLong(key: String, value: Long) = p.edit { putLong(key, value) }
    override fun getFloat(key: String, defValue: Float) = p.getFloat(key, defValue)
    override fun putFloat(key: String, value: Float) = p.edit { putFloat(key, value) }
}

/** Ошибка, у которой есть понятный код: текст на языке приложения подставляет Dart. */
private class ExtError(val code: String, message: String) : Exception(message)

/**
 * Расширения Mihon на Android. Устроено по образцу ExtensionLoader из Mihon (Apache-2.0): файл лежит в закрытой папке
 * приложения и принимается, только если подписан ключом, который объявил добавленный пользователем репозиторий.
 */
class ExtensionHost private constructor(private val app: Application) {
    private class Loaded(val name: String, val code: Long, val adult: Boolean, val mixed: Boolean, val key: String, val sources: List<Source>)

    private val main = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val prefs = app.getSharedPreferences("koeshelf_ext", Context.MODE_PRIVATE)
    private val dir = File(app.filesDir, "exts").also { it.mkdirs() }
    private val network = NetworkHelper(app).also { n ->
        Access.onChange {
            // Соединения по прежнему пути не должны дожить до следующего запроса.
            scope.launch {
                n.client.dispatcher.cancelAll()
                n.client.connectionPool.evictAll()
            }
        }
    }
    private val json = Json {
        ignoreUnknownKeys = true
        explicitNulls = false
    }
    private val index = StoreIndex(network, json, ProtoBuf)
    private val lock = Mutex()
    private var loaded: Map<String, Loaded>? = null
    private val failed = HashMap<String, String>()

    /**
     * Служебные пометки сайтов: расширение кладёт их в мангу и главу и ждёт обратно, без них глава не открывается.
     * Пометки открытой манги хранятся на диске, главы — в памяти: после перезапуска список глав запрашивается ещё раз.
     */
    private val memos = app.getSharedPreferences("koeshelf_memo", Context.MODE_PRIVATE)
    private val seen = LruCache<String, JsonObject>(3000)
    private val chapters = LruCache<String, Map<String, SChapter>>(12)
    private val busy = ConcurrentHashMap<String, Mutex>()

    init {
        val me = app.packageManager.getPackageInfo(app.packageName, 0)
        AppInfo.code = PackageInfoCompat.getLongVersionCode(me).toInt()
        AppInfo.name = me.versionName.orEmpty()
        Injekt.addSingleton(app)
        Injekt.addSingleton<Context>(app)
        Injekt.addSingleton(network)
        Injekt.addSingleton(json)
        Injekt.addSingleton<ProtoBuf>(ProtoBuf)
        Injekt.addSingletonFactory { JavaScriptEngine(app) }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        scope.launch {
            val r = runCatching { run(call) }
            main.post {
                r.fold({ result.success(it) }) { e ->
                    Log.w("KoeShelf", "${call.method}: ${e.javaClass.name}", e)
                    val code = when (e) {
                        is ExtError -> e.code
                        is HttpException -> "http${e.code}"
                        is IOException -> "net"
                        // Расширение собрано под другую версию интерфейса.
                        is LinkageError -> "old"
                        else -> "source"
                    }
                    result.error(code, e.message ?: e.javaClass.simpleName, null)
                }
            }
        }
    }

    private suspend fun run(c: MethodCall): Any? {
        fun arg(n: String) = c.argument<String>(n) ?: throw ExtError("source", "Нет поля $n")
        return when (c.method) {
            "repos" -> repos().toString()
            "addRepo" -> addRepo(arg("url")).toString()
            "removeRepo" -> removeRepo(arg("url"))
            "extensions" -> extensions(c.argument<Boolean>("refresh") == true).toString()
            "install" -> install(arg("pkg"))
            "remove" -> remove(arg("pkg"))
            "wipe" -> wipe()
            "signOut" -> signOut(arg("source"))
            "sources" -> sources().toString()
            "filters" -> filters(source(arg("source")).getFilterList()).toString()
            "prefs" -> prefs(arg("source")).toString()
            "setPref" -> setPref(arg("source"), c.argument<Int>("index") ?: -1, c.argument<Any>("value"))
            "list" -> list(c).toString()
            "details" -> manga(arg("source"), arg("url"), arg("title"), chapters = false).toString()
            "chapters" -> manga(arg("source"), arg("url"), arg("title"), chapters = true).toString()
            "pages" -> pages(arg("source"), arg("url"), arg("name"), c.argument("work"), c.argument("title")).toString()
            "image" -> image(arg("address"))
            else -> throw ExtError("source", "Нет команды ${c.method}")
        }
    }

    // ---------- Репозитории ----------

    private fun repos() = JSONArray(prefs.getString("repos", "[]"))

    private fun rows(a: JSONArray) = List(a.length()) { a.getJSONObject(it) }

    /**
     * Что предлагают подключённые репозитории. Установленное расширение обновляет только тот, чьим ключом оно
     * подписано: чужой репозиторий с большим номером версии не подменит его. Недопустимые имена пропускаются.
     */
    private fun offers(): Map<String, JSONObject> {
        val keys = rows(repos()).associate { it.getString("url") to it.getString("key") }
        val out = HashMap<String, JSONObject>()
        for ((pkg, l) in rows(JSONArray(prefs.getString("available", "[]"))).groupBy { it.getString("pkg") }) {
            if (!goodName(pkg)) continue
            val f = file(pkg)
            val mine = if (f.exists()) archive(f)?.let(::keysOf) else null
            val fit = l.filter { val k = keys[it.getString("repo")]; k != null && (mine == null || k in mine) }
            // Свой список человека не подменяет сайт из основного большим номером версии.
            (fit.filter { keys[it.getString("repo")].equals(MAIN_KEY, true) }.ifEmpty { fit })
                .maxByOrNull { it.getLong("code") }?.let { out[pkg] = it }
        }
        return out
    }

    private suspend fun addRepo(url: String): JSONObject {
        val r = index.fetch(url)
        if (r.getString("key").isBlank()) throw ExtError("unsigned", "У репозитория нет ключа подписи")
        val rest = rows(repos()).filter { it.getString("url") != r.getString("url") }
        prefs.edit { putString("repos", JSONArray(rest + r).toString()) }
        return r
    }

    private suspend fun removeRepo(url: String): Any? {
        val a = rows(repos())
        prefs.edit { putString("repos", JSONArray(a.filter { it.getString("url") != url }).toString()) }
        // Без репозитория ключ больше не доверенный: его расширения перестают загружаться.
        lock.withLock { loaded = null }
        return null
    }

    /** Список репозиториев обновляется не чаще, чем попросит приложение, и живёт без сети. */
    private suspend fun extensions(refresh: Boolean): JSONArray {
        val repos = rows(repos())
        if (refresh) {
            val all = ArrayList<JSONObject>()
            val broken = JSONObject()
            val before = rows(JSONArray(prefs.getString("available", "[]")))
            for (r in repos) {
                try {
                    all += index.extensions(r)
                } catch (e: Exception) {
                    // Один недоступный репозиторий не прячет остальные и свои прежние записи.
                    broken.put(r.getString("url"), e.message ?: e.javaClass.simpleName)
                    all += before.filter { it.getString("repo") == r.getString("url") }
                }
            }
            prefs.edit {
                putString("available", JSONArray(all).toString())
                putString("broken", broken.toString())
            }
            if (repos.isNotEmpty() && broken.length() == repos.size) throw IOException(broken.toString())
        }
        val live = load()
        val out = ArrayList<JSONObject>()
        for (a in offers().values) {
            val pkg = a.getString("pkg")
            val mine = live[pkg]
            out += JSONObject(a.toString()).put("installed", mine != null || file(pkg).exists())
                .put("update", mine != null && a.getLong("code") > mine.code)
                .put("error", failed[pkg])
        }
        val listed = out.map { it.getString("pkg") }.toSet()
        for (pkg in files()) {
            if (pkg in listed) continue
            val x = live[pkg]
            out += JSONObject().put("pkg", pkg).put("name", x?.name ?: pkg).put("lang", langOf(x?.sources.orEmpty()))
                .put("version", "").put("code", x?.code ?: 0L).put("adult", x?.adult ?: false).put("mixed", x?.mixed ?: false).put("repo", "")
                .put("installed", true).put("update", false).put("obsolete", true).put("error", failed[pkg])
        }
        return JSONArray(out)
    }

    private fun langOf(l: List<Source>) = l.map { it.lang }.toSet().singleOrNull() ?: "all"

    // ---------- Установка ----------

    private fun goodName(pkg: String) = Regex("[A-Za-z0-9_.]+").matches(pkg) && !pkg.contains("..")

    private fun file(pkg: String): File {
        if (!goodName(pkg)) throw ExtError("source", "Имя $pkg")
        return File(dir, "$pkg.ext")
    }

    private fun files() = dir.listFiles().orEmpty().filter { it.name.endsWith(".ext") }.map { it.name.removeSuffix(".ext") }

    private suspend fun install(pkg: String): Any? {
        val a = offers()[pkg] ?: throw ExtError("gone", "Расширения $pkg больше нет в репозитории")
        val key = rows(repos()).first { it.getString("url") == a.getString("repo") }.getString("key")
        val tmp = File(app.cacheDir, "$pkg.apk")
        try {
            network.client.newCall(GET(a.getString("apk"))).awaitSuccess().use { r ->
                if (r.body.contentLength() > MAX_APK) throw ExtError("big", "Файл расширения слишком большой")
                tmp.outputStream().use { o -> copyLimited(r.body.byteStream(), o, MAX_APK) }
            }
            val info = archive(tmp) ?: throw ExtError("broken", "Файл расширения повреждён")
            if (info.packageName != pkg) throw ExtError("broken", "В файле другое расширение: ${info.packageName}")
            // Проверка происхождения: подпись должна совпасть с ключом репозитория.
            if (key !in keysOf(info)) throw ExtError("signature", "Подпись расширения не совпала с ключом репозитория")
            val old = file(pkg)
            if (old.exists()) {
                val was = archive(old)
                if (was != null && keysOf(was).none { it in keysOf(info) }) {
                    throw ExtError("signature", "Обновление подписано другим ключом")
                }
                if (was != null && PackageInfoCompat.getLongVersionCode(was) > PackageInfoCompat.getLongVersionCode(info)) {
                    throw ExtError("older", "Установлена более новая версия")
                }
            }
            // Android 14+ загружает код только из файлов, закрытых для записи.
            val staged = File(dir, "$pkg.part")
            staged.delete()
            tmp.copyTo(staged)
            staged.setReadOnly()
            old.delete()
            if (!staged.renameTo(old)) throw IOException("Не удалось сохранить расширение")
        } finally {
            tmp.delete()
        }
        lock.withLock { loaded = loaded?.minus(pkg) }
        load()
        failed[pkg]?.let { throw ExtError(it, "Расширение $pkg не загрузилось") }
        return null
    }

    private suspend fun remove(pkg: String): Any? {
        // Вместе с сайтом уходят и его настройки: в них бывает пароль.
        runCatching { load()[pkg] }.getOrNull()?.sources?.forEach { s ->
            app.deleteSharedPreferences("source_${s.id}")
            memos.edit { memos.all.keys.filter { it == "${s.id}" || it.startsWith("${s.id}|") }.forEach(::remove) }
        }
        file(pkg).delete()
        lock.withLock {
            loaded = loaded?.minus(pkg)
            failed.remove(pkg)
        }
        return null
    }

    /** Стирает всё, что накопили расширения: сами файлы, настройки с паролями и ответы сайтов. */
    private suspend fun wipe(): Any? {
        for (pkg in files()) file(pkg).delete()
        lock.withLock {
            loaded = null
            failed.clear()
        }
        File(app.applicationInfo.dataDir, "shared_prefs").list().orEmpty()
            .filter { it.startsWith("source_") && it.endsWith(".xml") }
            .forEach { app.deleteSharedPreferences(it.removeSuffix(".xml")) }
        prefs.edit(commit = true) { clear() }
        memos.edit(commit = true) { clear() }
        seen.evictAll()
        chapters.evictAll()
        runCatching { network.client.cache?.evictAll() }
        return null
    }

    /** Забывает вход на сайт: расширение и браузер приложения пользуются общими cookie. */
    private suspend fun signOut(id: String): Any? {
        val base = (source(id) as? HttpSource)?.baseUrl ?: return false
        val host = Uri.parse(base).host ?: return false
        val m = android.webkit.CookieManager.getInstance()
        val names = m.getCookie(base).orEmpty().split(";").map { it.substringBefore("=").trim() }.filter { it.isNotEmpty() }
        val parts = host.split(".")
        for (n in names) {
            m.setCookie(base, "$n=; Max-Age=0; Path=/")
            for (i in 0..parts.size - 2) m.setCookie(base, "$n=; Max-Age=0; Path=/; Domain=${parts.drop(i).joinToString(".")}")
        }
        m.flush()
        return m.getCookie(base).isNullOrBlank()
    }

    @Suppress("DEPRECATION")
    private fun archive(f: File): PackageInfo? {
        val sign = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val i = app.packageManager.getPackageArchiveInfo(f.absolutePath, FLAGS or sign) ?: return null
        if (i.reqFeatures.orEmpty().none { it.name == "tachiyomi.extension" }) return null
        return i
    }

    @Suppress("DEPRECATION")
    private fun keysOf(i: PackageInfo): List<String> {
        val l = if (Build.VERSION.SDK_INT >= 28) {
            val s = i.signingInfo ?: return emptyList()
            if (s.hasMultipleSigners()) s.apkContentsSigners else s.signingCertificateHistory
        } else {
            i.signatures
        }
        return l.orEmpty().map { Hash.sha256(it.toByteArray()) }
    }

    /** Загружает установленные расширения. Сломанное не мешает остальным. */
    private suspend fun load(): Map<String, Loaded> = lock.withLock {
        val trusted = rows(repos()).map { it.getString("key") }.toSet()
        val out = HashMap<String, Loaded>()
        for (pkg in files()) {
            val had = loaded?.get(pkg)
            if (had != null && had.key in trusted) {
                out[pkg] = had
                continue
            }
            try {
                out[pkg] = open(pkg, trusted)
                failed.remove(pkg)
            } catch (e: Throwable) {
                failed[pkg] = (e as? ExtError)?.code ?: if (e is LinkageError) "old" else "broken"
            }
        }
        loaded = out
        out
    }

    private fun open(pkg: String, trusted: Set<String>): Loaded {
        val f = file(pkg)
        if (f.canWrite()) f.setReadOnly()
        val info = archive(f) ?: throw ExtError("broken", "Файл расширения повреждён")
        val key = keysOf(info).firstOrNull { it in trusted } ?: throw ExtError("signature", "Репозиторий расширения удалён")
        val meta = info.applicationInfo?.metaData ?: throw ExtError("broken", "Нет описания расширения")
        val lib = meta.getFloat("tachiyomix.extensionLib").takeUnless { it == 0f }?.toString()?.toDouble()
            ?: info.versionName.orEmpty().substringBeforeLast('.').toDoubleOrNull()
        if (lib != 1.4 && lib != 1.6) throw ExtError("old", "Расширение собрано для версии $lib, поддерживаются 1.4 и 1.6")
        val loader = DelegateLastClassLoaderCompat(f.absolutePath, null, app.classLoader)
        val sources = meta.getString("tachiyomi.extension.class").orEmpty().split(";").map { it.trim() }
            .filter { it.isNotEmpty() }
            .flatMap { n ->
                val cls = Class.forName(if (n.startsWith(".")) pkg + n else n, false, loader)
                when (val o = cls.getDeclaredConstructor().newInstance()) {
                    is Source -> listOf(o)
                    is SourceFactory -> o.createSources()
                    else -> throw ExtError("broken", "Неизвестный источник $n")
                }
            }
        val name = meta.getString("tachiyomix.name") ?: rows(JSONArray(prefs.getString("available", "[]")))
            .firstOrNull { it.getString("pkg") == pkg }?.getString("name") ?: pkg
        // 0 — без взрослого, 1 — есть разделы 18+, 2 — сайт для взрослых. Старая пометка этих случаев не различает.
        val warn = if (meta.containsKey("tachiyomix.contentWarning")) meta.getInt("tachiyomix.contentWarning")
        else meta.getInt("tachiyomi.extension.nsfw") * 2
        return Loaded(name, PackageInfoCompat.getLongVersionCode(info), warn >= 2, warn == 1, key, sources)
    }

    // ---------- Источники ----------

    private suspend fun sources() = JSONArray(
        load().flatMap { (pkg, x) ->
            x.sources.map {
                JSONObject().put("id", it.id.toString()).put("name", it.name).put("lang", it.lang.ifEmpty { "all" })
                    .put("latest", it.supportsLatest).put("adult", x.adult).put("mixed", x.mixed).put("pkg", pkg)
                    .put("home", runCatching { (it as? HttpSource)?.getHomeUrl() }.getOrNull())
            }
        },
    )

    private suspend fun source(id: String): Source =
        load().values.firstNotNullOfOrNull { x -> x.sources.firstOrNull { it.id.toString() == id } }
            ?: throw ExtError("missing", "Источник не установлен")

    private suspend fun list(c: MethodCall): JSONObject {
        val s = source(c.argument<String>("source")!!)
        val page = c.argument<Int>("page") ?: 1
        val r: MangasPage = when (c.argument<String>("mode")) {
            "popular" -> s.getPopularManga(page)
            "latest" -> s.getLatestUpdates(page)
            else -> {
                val f = s.getFilterList()
                c.argument<String>("filters")?.let { apply(f, JSONArray(it)) }
                s.getSearchManga(page, c.argument<String>("query").orEmpty(), f)
            }
        }
        for (m in r.mangas) if (m.memo.isNotEmpty()) seen.put("${s.id}|${m.url}", m.memo)
        return JSONObject().put("more", r.hasNextPage).put("items", JSONArray(r.mangas.map(::row)))
    }

    private fun row(m: SManga) = JSONObject().put("url", m.url).put("title", m.title).put("cover", m.thumbnail_url)
        .put("author", m.author).put("artist", m.artist).put("about", m.description).put("status", m.status)
        .put("genres", JSONArray(m.getGenres().orEmpty()))

    private suspend fun manga(id: String, url: String, title: String, chapters: Boolean): Any {
        val m = SManga.create().also {
            it.url = url
            it.title = title
        }
        val key = "$id|$url"
        // Расширение не разрешает спрашивать об одной манге дважды одновременно.
        val r = busy.computeIfAbsent(key) { Mutex() }.withLock {
            memo(key)?.let { m.memo = it }
            source(id).getMangaUpdate(m, emptyList(), fetchDetails = !chapters, fetchChapters = chapters).also { u ->
                val now = u.manga.memo.ifEmpty { m.memo }
                if (now.isNotEmpty()) {
                    seen.put(key, JsonObject(now))
                    memos.edit { putString(key, now.toString()) }
                }
                if (chapters) {
                    this.chapters.put(key, u.chapters.associateBy { it.url })
                    if (u.chapters.any { it.memo.isNotEmpty() }) memos.edit { putBoolean(id, true) }
                }
            }
        }
        if (!chapters) {
            // Источник вправе не повторять адрес и название.
            val d = r.manga
            if (runCatching { d.url }.isFailure) d.url = url
            if (runCatching { d.title }.isFailure) d.title = title
            return row(d)
        }
        return JSONArray(
            r.chapters.map {
                JSONObject().put("url", it.url).put("name", it.name).put("n", it.chapter_number.toDouble())
                    .put("team", it.scanlator).put("at", it.date_upload)
            },
        )
    }

    private fun memo(key: String): JsonObject? = seen.get(key)
        ?: memos.getString(key, null)?.let { runCatching { json.parseToJsonElement(it).jsonObject }.getOrNull() }

    /** Глава такой, какой её дал сайт. Если приложение перезапускали, а сайту нужны его пометки, список спрашивается снова. */
    private suspend fun chapter(id: String, url: String, work: String?, title: String?): SChapter? {
        if (work.isNullOrEmpty()) return null
        chapters.get("$id|$work")?.get(url)?.let { return it }
        if (!memos.getBoolean(id, false)) return null
        manga(id, work, title.orEmpty(), chapters = true)
        return chapters.get("$id|$work")?.get(url)
    }

    private suspend fun pages(id: String, url: String, name: String, work: String?, title: String?): JSONArray {
        val ch = chapter(id, url, work, title) ?: SChapter.create().also {
            it.url = url
            it.name = name
        }
        return JSONArray(
            source(id).getPageList(ch).mapIndexed { i, p ->
                Uri.Builder().scheme("ext").authority(id).path("page").appendQueryParameter("i", "$i")
                    .appendQueryParameter("u", p.url).appendQueryParameter("img", p.imageUrl.orEmpty()).build().toString()
            },
        )
    }

    /** Картинку просит сам источник: у него свои заголовки и правила. */
    private suspend fun image(address: String): ByteArray {
        val u = Uri.parse(address)
        val s = source(u.authority.orEmpty()) as? HttpSource ?: throw ExtError("source", "Источник не отдаёт картинки")
        var img = u.getQueryParameter("img").orEmpty()
        val page = Page(u.getQueryParameter("i")?.toIntOrNull() ?: 0, u.getQueryParameter("u").orEmpty(), img.ifEmpty { null })
        if (img.isEmpty()) {
            // Источник сам откроет этот адрес: он тоже не должен вести в домашнюю сеть.
            val to = Uri.parse(page.url).host.orEmpty()
            if (to.isNotEmpty() && to != Uri.parse(s.baseUrl).host && home(to)) throw ExtError("source", "Адрес картинки не из интернета")
            img = s.getImageUrl(page)
            page.imageUrl = img
        }
        // Адрес картинки бывает из чужой копии или комнаты: в домашнюю сеть он вести не должен.
        // MangaDex даёт картинку без сервера, а сервер — в адресе страницы, до запятой.
        val host = Uri.parse(img).host ?: Uri.parse(page.url.substringBefore(',')).host.orEmpty()
        if (host.isNotEmpty() && host != Uri.parse(s.baseUrl).host && home(host)) throw ExtError("source", "Адрес картинки не из интернета")
        return s.getImage(page).use { r ->
            java.io.ByteArrayOutputStream().also { copyLimited(r.body.byteStream(), it, MAX_IMAGE) }.toByteArray()
        }
    }

    private fun home(host: String): Boolean {
        // С «Доступом» имя узнаёт шлюз: вопрос к системе выдал бы провайдеру, что здесь читают.
        if (Access.on) return Access.isHome(host) || !host.contains('.') && !host.contains(':')
        val all = runCatching { java.net.InetAddress.getAllByName(host).toList() }.getOrDefault(emptyList())
        return all.any {
            it.isLoopbackAddress || it.isSiteLocalAddress || it.isLinkLocalAddress || it.isAnyLocalAddress ||
                (it is java.net.Inet6Address && (it.address[0].toInt() and 0xfe) == 0xfc)
        }
    }

    private fun copyLimited(from: java.io.InputStream, to: java.io.OutputStream, limit: Long) {
        val b = ByteArray(65536)
        var n = 0L
        while (true) {
            val k = from.read(b)
            if (k < 0) return
            n += k
            if (n > limit) throw ExtError("big", "Файл слишком большой")
            to.write(b, 0, k)
        }
    }

    // ---------- Настройки сайта ----------

    /** Настройки описывает само расширение: строим его экран, но не показываем, а читаем. Делается в главном потоке. */
    private suspend fun screen(id: String): List<Preference> {
        val s = source(id) as? ConfigurableSource ?: return emptyList()
        return withContext(Dispatchers.Main) {
            @Suppress("RestrictedApi")
            val m = PreferenceManager(app)
            m.preferenceDataStore = SourceStore(s.sourcePreferences())
            @Suppress("RestrictedApi")
            val screen = m.createPreferenceScreen(app)
            s.setupPreferenceScreen(screen)
            List(screen.preferenceCount) { screen.getPreference(it) }
        }
    }

    private suspend fun prefs(id: String) = JSONArray(
        screen(id).map { p ->
            val o = JSONObject().put("key", p.key.orEmpty()).put("title", p.title?.toString().orEmpty())
                .put("summary", runCatching { p.summary?.toString() }.getOrNull().orEmpty())
            when (p) {
                is TwoStatePreference -> o.put("t", "check").put("v", p.isChecked)
                is ListPreference -> o.put("t", "list").put("v", p.value.orEmpty())
                    .put("names", JSONArray(p.entries.orEmpty().map { "$it" }))
                    .put("values", JSONArray(p.entryValues.orEmpty().map { "$it" }))
                is MultiSelectListPreference -> o.put("t", "multi").put("v", JSONArray(p.values.toList()))
                    .put("names", JSONArray(p.entries.orEmpty().map { "$it" }))
                    .put("values", JSONArray(p.entryValues.orEmpty().map { "$it" }))
                else -> o.put("t", "text").put("v", (p as? EditTextPreference)?.text.orEmpty())
            }
        },
    )

    private suspend fun setPref(id: String, index: Int, value: Any?): Any? {
        val p = screen(id).getOrNull(index) ?: throw ExtError("source", "Нет настройки $index")
        withContext(Dispatchers.Main) {
            val v: Any = if (p is MultiSelectListPreference) (value as List<*>).map { "$it" }.toSet() else value!!
            // Расширение вправе отказаться от значения или сохранить его само.
            if (!p.callChangeListener(v)) return@withContext
            when (p) {
                is TwoStatePreference -> p.isChecked = v == true
                is ListPreference -> p.value = "$v"
                is MultiSelectListPreference -> p.values = (v as Set<*>).map { "$it" }.toSet()
                is EditTextPreference -> p.text = "$v"
                else -> Unit
            }
        }
        // Многие расширения читают настройки один раз, при загрузке: берём сайт заново, иначе перемена видна только после перезапуска.
        lock.withLock { loaded = loaded?.filterValues { l -> l.sources.none { "${it.id}" == id } } }
        return null
    }

    // ---------- Фильтры ----------

    private fun filters(l: List<*>): JSONArray = JSONArray(
        l.map { f ->
            val o = JSONObject().put("name", (f as Filter<*>).name)
            when (f) {
                is Filter.Header -> o.put("t", "header")
                is Filter.Separator -> o.put("t", "line")
                is Filter.Select<*> -> o.put("t", "select").put("v", f.state).put("values", JSONArray(f.values.map { "$it" }))
                is Filter.Text -> o.put("t", "text").put("v", f.state)
                is Filter.CheckBox -> o.put("t", "check").put("v", f.state)
                is Filter.TriState -> o.put("t", "tri").put("v", f.state)
                is Filter.Group<*> -> o.put("t", "group").put("items", filters(f.state))
                is Filter.Sort -> o.put("t", "sort").put("values", JSONArray(f.values.toList())).put("v", f.state?.index ?: -1)
                    .put("up", f.state?.ascending ?: false)
            }
        },
    )

    /** Порядок фильтров у источника постоянный: значения приходят списком той же длины. */
    private fun apply(l: List<*>, v: JSONArray) {
        for (i in 0 until minOf(l.size, v.length())) {
            val j = v.optJSONObject(i) ?: continue
            when (val f = l[i]) {
                is Filter.Select<*> -> f.state = j.getInt("v").coerceIn(0, maxOf(0, f.values.size - 1))
                is Filter.Text -> f.state = j.getString("v")
                is Filter.CheckBox -> f.state = j.getBoolean("v")
                is Filter.TriState -> f.state = j.getInt("v").coerceIn(0, 2)
                is Filter.Group<*> -> apply(f.state, j.getJSONArray("items"))
                is Filter.Sort -> f.state = j.getInt("v").takeIf { it in f.values.indices }
                    ?.let { Filter.Sort.Selection(it, j.getBoolean("up")) }
            }
        }
    }

    companion object {
        private var one: ExtensionHost? = null

        /** Один на процесс: повторное создание экрана не загружает расширения заново. */
        @Synchronized
        fun of(app: Application) = one ?: ExtensionHost(app).also { one = it }
    }
}
