package app.koeshelf.koeshelf

import android.app.ActivityManager
import android.content.Intent
import android.content.res.Configuration
import android.content.res.Resources
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapRegionDecoder
import android.graphics.Rect
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.LocaleList
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.Settings
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.view.WindowManager
import com.googlecode.tesseract.android.TessBaseAPI
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import kotlin.concurrent.thread

private const val SAVE = 4711

class MainActivity : AudioServiceActivity() {
    private var voice: VoiceChannel? = null
    private var app: MethodChannel? = null
    private var link: String? = null
    private var saving: Pair<File, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Access.install()
        link = linkOf(intent)
        app = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "koeshelf/app").also {
            it.setMethodCallHandler(::onApp)
            channel = it
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "koeshelf/extensions")
            .setMethodCallHandler { call, result -> ExtensionHost.of(application).handle(call, result) }
        voice = VoiceChannel(this).also {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "koeshelf/voice")
                .setMethodCallHandler { call, result -> it.handle(call, result) }
        }
    }

    private var language: String? = null

    private fun applyLanguage() {
        val first = Locale.forLanguageTag(language ?: return)
        val rest = Resources.getSystem().configuration.locales
        val all = listOf(first) + (0 until rest.size()).map { rest[it] }
        LocaleList.setDefault(LocaleList(*all.distinct().toTypedArray()))
    }

    // Поворот экрана возвращает язык телефона.
    override fun onConfigurationChanged(newConfig: Configuration) {
        applyLanguage()
        super.onConfigurationChanged(newConfig)
    }

    /** Приглашение koeshelf://join#… из мессенджера или с QR-кода. */
    private fun linkOf(i: Intent?): String? = i?.takeIf {
        // Из списка недавних приходит прежнее намерение: приглашение уже показывали.
        it.action == Intent.ACTION_VIEW && it.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0
    }?.dataString

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        linkOf(intent)?.let { app?.invokeMethod("link", it) }
    }

    private fun onApp(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "firstLink" -> {
                result.success(link)
                link = null
            }
            "share" -> {
                val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, call.arguments as String)
                startActivity(Intent.createChooser(send, null))
                result.success(null)
            }
            "private" -> {
                val on = call.arguments == true
                if (Build.VERSION.SDK_INT >= 33) {
                    setRecentsScreenshotEnabled(!on)
                } else if (on) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
                result.success(null)
            }
            // Разговор: служба с уведомлением, пока человек в нём.
            "call" -> {
                runCatching {
                    (call.arguments as? Map<*, *>)?.let { CallService.start(this, it) } ?: CallService.stop(this)
                }.fold({ result.success(null) }, { result.error("call", it.message, null) })
            }
            "settings" -> {
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
                result.success(null)
            }
            // Сайты спрашивают язык у телефона, а человек выбрал его в приложении.
            "language" -> {
                language = call.arguments as String
                applyLanguage()
                result.success(null)
            }
            // Плеер многих сайтов живёт во вложенном окне страницы: туда сценарий попадает только так.
            "frames" -> {
                val a = call.arguments as Map<*, *>
                val view = flutterEngine?.let {
                    WebViewFlutterAndroidExternalApi.getWebView(it, (a["id"] as Number).toLong())
                }
                val ok = view != null && WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)
                if (ok) WebViewCompat.addDocumentStartJavaScript(view!!, a["script"] as String, setOf("*"))
                result.success(ok)
            }
            "free" -> result.success(filesDir.usableSpace)
            // «Доступ»: где лежат программы режимов, куда идти запросам и чем закрыть ключи.
            "programs" -> result.success(applicationInfo.nativeLibraryDir)
            "route" -> Access.route((call.arguments as Number?)?.toInt()) { ok -> runOnUiThread { result.success(ok) } }
            "seal", "unseal" -> thread {
                val r = runCatching {
                    (call.arguments as ByteArray).let { if (call.method == "seal") Access.seal(it) else Access.unseal(it) }
                }
                runOnUiThread { r.fold({ result.success(it) }, { result.error("seal", it.javaClass.simpleName, null) }) }
            }
            "memory" -> {
                val m = ActivityManager.MemoryInfo()
                (getSystemService(ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(m)
                result.success(m.totalMem)
            }
            "save" -> {
                saving?.second?.success(false)
                saving = File(call.argument<String>("path")!!) to result
                startActivityForResult(
                    Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/octet-stream").putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")),
                    SAVE,
                )
            }
            else -> result.notImplemented()
        }
    }

    /** Файл переписывается кусками: часовая дорожка не должна проходить через память. */
    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE) return
        val (file, result) = saving ?: return
        saving = null
        val uri = data?.data ?: return result.success(false)
        thread {
            val r = runCatching {
                contentResolver.openOutputStream(uri, "wt")!!.use { o -> file.inputStream().use { it.copyTo(o) } }
            }
            // Папка не приняла запись: пустой файл с готовым именем только запутал бы.
            if (r.isFailure) runCatching { DocumentsContract.deleteDocument(contentResolver, uri) }
            runOnUiThread { r.fold({ result.success(true) }, { result.error("save", it.message, null) }) }
        }
    }

    override fun onDestroy() {
        voice?.close()
        super.onDestroy()
    }

    companion object {
        /** Живёт столько же, сколько движок: им пользуется и служба разговора. */
        var channel: MethodChannel? = null
            private set
    }
}

/** Системный голос Android и распознавание Tesseract на самом устройстве. */
class VoiceChannel(private val activity: MainActivity) {
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val waiting = ConcurrentHashMap<String, MethodChannel.Result>()
    private var tts: TextToSpeech? = null
    private var ready: Boolean? = null
    private val onReady = mutableListOf<(Boolean) -> Unit>()

    private fun withTts(then: (Boolean) -> Unit) {
        ready?.let { return then(it) }
        onReady.add(then)
        if (tts != null) return
        tts = TextToSpeech(activity.applicationContext) { status ->
            main.post {
                ready = status == TextToSpeech.SUCCESS
                tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(id: String) {}
                    override fun onDone(id: String) = finish(id, null)
                    @Deprecated("Deprecated in Java")
                    override fun onError(id: String) = finish(id, "tts")
                    override fun onError(id: String, code: Int) = finish(id, "tts $code")
                })
                onReady.forEach { it(ready!!) }
                onReady.clear()
            }
        }
    }

    private fun finish(id: String, error: String?) {
        main.post {
            val r = waiting.remove(id) ?: return@post
            if (error == null) r.success("") else r.error("speak", error, null)
        }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "voices" -> withTts { ok ->
                val list = if (ok) tts?.voices.orEmpty() else emptyList()
                result.success(
                    list.filter { !it.isNetworkConnectionRequired && "notInstalled" !in it.features.orEmpty() }
                        .joinToString("\n") { "${it.name}\t${it.name}\t${it.locale.toLanguageTag()}" },
                )
            }
            "speak" -> withTts { ok ->
                val t = tts
                if (!ok || t == null) return@withTts result.error("speak", "no-engine", null)
                val name = call.argument<String>("voice")
                t.voices?.firstOrNull { it.name == name }?.let { t.voice = it }
                t.setSpeechRate((call.argument<Double>("rate") ?: 1.0).toFloat())
                val path = call.argument<String>("path")!!
                waiting[path] = result
                val code = t.synthesizeToFile(call.argument<String>("text")!!, Bundle(), File(path), path)
                if (code != TextToSpeech.SUCCESS) finish(path, "queue")
            }
            "ocr" -> worker.execute {
                val r = runCatching { recognize(call.argument("data")!!, call.argument("language")!!) }
                main.post {
                    r.fold({ result.success(it) }, { result.error("ocr", it.message, null) })
                }
            }
            else -> result.notImplemented()
        }
    }

    /** Языковые данные лежат в приложении; Tesseract читает их только с диска. */
    private fun data(language: String): File {
        val root = File(activity.filesDir, "ocr")
        val f = File(root, "tessdata/$language.traineddata")
        if (!f.exists()) {
            f.parentFile!!.mkdirs()
            val part = File(f.path + ".part")
            activity.assets.open("tessdata/$language.traineddata").use { i -> part.outputStream().use { i.copyTo(it) } }
            part.renameTo(f)
        }
        return root
    }

    private inline fun lines(api: TessBaseAPI, put: (Rect, Int, String) -> Unit) {
        api.utF8Text
        val it = api.resultIterator ?: return
        val level = TessBaseAPI.PageIteratorLevel.RIL_TEXTLINE
        it.begin()
        do {
            val text = it.getUTF8Text(level)?.replace(Regex("\\s+"), " ")?.trim().orEmpty()
            if (text.isNotEmpty()) put(it.getBoundingRect(level), it.confidence(level).toInt().coerceIn(0, 100), text)
        } while (it.next(level))
        it.delete()
    }

    private fun recognize(bytes: ByteArray, language: String): String {
        val code = if (language == "en") "eng" else "rus"
        val api = TessBaseAPI()
        try {
            check(api.init(data(code).path, code)) { "init" }
            val box = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, box)
            val out = StringBuilder()
            val tile = 2000
            val lap = 250
            val region = BitmapRegionDecoder.newInstance(bytes, 0, bytes.size, false)
                ?: error("decode")
            var top = 0
            while (top < box.outHeight) {
                val bottom = minOf(top + tile, box.outHeight)
                val last = bottom == box.outHeight
                val source = region.decodeRegion(Rect(0, top, box.outWidth, bottom), BitmapFactory.Options().apply {
                    inPreferredConfig = Bitmap.Config.ARGB_8888
                })
                val k = if (box.outWidth < 1200) 2 else 1
                val bmp = if (k == 1) source else Bitmap.createScaledBitmap(source, source.width * k, source.height * k, true)
                var pass = 0
                fun put(r: Rect, sure: Int, text: String) {
                    val mid = r.exactCenterY() / k
                    if (!last && mid >= bottom - top - lap / 2f || top > 0 && mid < lap / 2f) return
                    out.append("${r.left / k}\t${top + r.top / k}\t${r.width() / k}\t${r.height() / k}\t")
                        .append("${pass * 1000 + sure}\t$text\n")
                }
                // Сначала каждое облачко отдельно, рисунок вокруг закрыт: штрихи фона сбивают распознавание целой страницы.
                api.pageSegMode = TessBaseAPI.PageSegMode.PSM_SINGLE_BLOCK
                val read = ArrayList<Balloon>()
                for (b in Balloons.find(bmp)) {
                    var good = 0
                    val cut = b.cut(bmp)
                    api.setImage(cut)
                    lines(api) { r, sure, text ->
                        if (sure >= 60) good += text.count(Char::isLetter)
                        put(r.apply { offset(b.x - Balloons.EDGE, b.y - Balloons.EDGE) }, sure, text)
                    }
                    if (good >= 4) read += b
                    cut.recycle()
                }
                // Потом вся страница: текст бывает и вне облачков.
                pass = 1
                api.pageSegMode = TessBaseAPI.PageSegMode.PSM_SPARSE_TEXT
                api.setImage(bmp)
                lines(api) { r, sure, text -> if (read.none { it.holds(r) }) put(r, sure, text) }
                if (bmp !== source) bmp.recycle()
                source.recycle()
                if (last) break
                top = bottom - lap
            }
            region.recycle()
            return out.toString()
        } finally {
            api.recycle()
        }
    }

    fun close() {
        tts?.shutdown()
        worker.shutdown()
    }
}
