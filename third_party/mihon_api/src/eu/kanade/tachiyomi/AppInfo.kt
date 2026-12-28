package eu.kanade.tachiyomi

/** Used by extensions. KoeShelf: версия берётся из манифеста при запуске. */
@Suppress("UNUSED")
object AppInfo {
    internal var code = 0
    internal var name = ""

    fun getVersionCode(): Int = code
    fun getVersionName(): String = name
    fun getSupportedImageMimeTypes(): List<String> =
        listOf("image/jpeg", "image/png", "image/gif", "image/webp", "image/avif")
}
