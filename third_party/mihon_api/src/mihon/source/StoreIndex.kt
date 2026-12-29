package mihon.source

import eu.kanade.tachiyomi.network.GET
import eu.kanade.tachiyomi.network.NetworkHelper
import eu.kanade.tachiyomi.network.awaitSuccess
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromByteArray
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonNames
import kotlinx.serialization.protobuf.ProtoBuf
import kotlinx.serialization.protobuf.ProtoNumber
import okio.Buffer
import okio.GzipSource
import okio.buffer
import org.json.JSONObject

/**
 * Каталог репозитория расширений: прежний формат (repo.json и index.min.json) и новый (JSON или protobuf).
 * По ExtensionStoreService и моделям Mihon (Apache-2.0); для KoeShelf результат отдаётся как JSON.
 */
class StoreIndex(private val network: NetworkHelper, private val json: Json, private val proto: ProtoBuf) {
    @Serializable
    private class Legacy(@SerialName("index_v2") val v2: String? = null, val meta: Meta)

    @Serializable
    private class Meta(val name: String, val website: String = "", val signingKeyFingerprint: String)

    @Serializable
    private class LegacyExt(
        val name: String,
        val pkg: String,
        val apk: String,
        val lang: String,
        val code: Long,
        val version: String,
        val nsfw: Int = 0,
    )

    @Serializable
    private class Store(
        @ProtoNumber(1) val name: String,
        @ProtoNumber(3) val signingKey: String,
        @ProtoNumber(4) val contact: Contact? = null,
        @ProtoNumber(101) val extensionList: ExtList? = null,
        @ProtoNumber(102) val extensionListUrl: String? = null,
    )

    @Serializable
    private class Contact(@ProtoNumber(1) val website: String = "")

    @Serializable
    private class ExtList(@ProtoNumber(1) val extensions: List<Ext> = emptyList())

    @Serializable
    private class Ext(
        @ProtoNumber(1) val name: String,
        @ProtoNumber(2) val packageName: String,
        @ProtoNumber(3) val resources: Res,
        @ProtoNumber(5) val versionCode: Long,
        @ProtoNumber(6) val versionName: String,
        @ProtoNumber(7) val contentWarning: Warning = Warning.UNSPECIFIED,
        @ProtoNumber(8) val sources: List<Src> = emptyList(),
    )

    @Serializable
    private class Res(@ProtoNumber(1) val apkUrl: String)

    @Serializable
    private class Src(@ProtoNumber(3) val language: String)

    @Serializable
    private enum class Warning {
        @ProtoNumber(0)
        @JsonNames("CONTENT_WARNING_UNSPECIFIED")
        UNSPECIFIED,

        @ProtoNumber(1)
        @JsonNames("CONTENT_WARNING_SAFE")
        SAFE,

        @ProtoNumber(2)
        @JsonNames("CONTENT_WARNING_MIXED")
        MIXED,

        @ProtoNumber(3)
        @JsonNames("CONTENT_WARNING_NSFW")
        NSFW,
    }

    private suspend fun get(url: String): ByteArray = network.client.newCall(GET(url)).awaitSuccess().use { r ->
        val b = Buffer()
        val from = r.body.source()
        while (from.read(b, 65536) >= 0) require(b.size <= LIMIT) { "Каталог репозитория слишком большой" }
        val raw = b.readByteArray()
        if (raw.size < 2 || raw[0] != 0x1f.toByte() || raw[1] != 0x8b.toByte()) return@use raw
        val open = GzipSource(Buffer().write(raw)).buffer()
        require(!open.request(LIMIT + 1)) { "Каталог репозитория слишком большой" }
        open.readByteArray()
    }

    private inline fun <reified T> read(b: ByteArray): T =
        if (b.firstOrNull() == '{'.code.toByte()) json.decodeFromString<T>(b.decodeToString()) else proto.decodeFromByteArray<T>(b)

    /** Адрес каталога → сведения о репозитории: url, name, site, key, legacy, list. */
    suspend fun fetch(url: String, hop: Int = 0): JSONObject {
        var at = url
        var b = get(at)
        if (b.firstOrNull() == '['.code.toByte()) {
            require(at.endsWith("/index.min.json")) { "Адрес не похож на каталог расширений" }
            at = at.removeSuffix("index.min.json") + "repo.json"
            b = get(at)
        }
        if (b.firstOrNull() == '{'.code.toByte()) {
            val old = runCatching { json.decodeFromString<Legacy>(b.decodeToString()) }.getOrNull()
            if (old != null) {
                if (old.v2 != null && hop < 3) return fetch(old.v2, hop + 1)
                return JSONObject().put("url", at).put("name", old.meta.name).put("site", old.meta.website)
                    .put("key", old.meta.signingKeyFingerprint.lowercase()).put("legacy", true)
            }
        }
        val s = read<Store>(b)
        return JSONObject().put("url", at).put("name", s.name).put("site", s.contact?.website.orEmpty())
            .put("key", s.signingKey.lowercase()).put("legacy", false).put("list", s.extensionListUrl.orEmpty())
    }

    suspend fun extensions(repo: JSONObject): List<JSONObject> {
        val url = repo.getString("url")
        if (repo.getBoolean("legacy")) {
            val base = url.removeSuffix("/repo.json")
            return json.decodeFromString<List<LegacyExt>>(get("$base/index.min.json").decodeToString()).map {
                JSONObject().put("pkg", it.pkg).put("name", it.name.removePrefix("Tachiyomi: ")).put("lang", it.lang)
                    .put("version", it.version).put("code", it.code).put("adult", it.nsfw == 1)
                    .put("apk", "$base/apk/${it.apk}").put("repo", url)
            }
        }
        val list = repo.optString("list")
        val l = if (list.isEmpty()) read<Store>(get(url)).extensionList else read<ExtList>(get(list))
        return l?.extensions.orEmpty().map { e ->
            JSONObject().put("pkg", e.packageName).put("name", e.name)
                .put("lang", e.sources.map { it.language }.toSet().singleOrNull() ?: "all")
                .put("version", e.versionName).put("code", e.versionCode)
                .put("adult", e.contentWarning == Warning.NSFW)
                .put("mixed", e.contentWarning == Warning.MIXED).put("apk", e.resources.apkUrl).put("repo", url)
        }
    }

    private companion object {
        const val LIMIT = 30L * 1024 * 1024
    }
}
