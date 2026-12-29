package app.koeshelf.koeshelf

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import java.io.IOException
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Proxy
import java.net.ProxySelector
import java.net.SocketAddress
import java.net.URI
import java.security.KeyStore
import java.util.concurrent.Executor
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** «Доступ» на Android: расширения и встроенный браузер идут в шлюз приложения. Другие приложения это не трогает. */
object Access {
    @Volatile
    private var port: Int? = null
    private var cut: (() -> Unit)? = null

    /** Кто держит открытые соединения: при смене пути они закрываются. */
    fun onChange(f: () -> Unit) {
        cut = f
    }

    /** Один раз и до первого запроса: клиент запоминает, у кого спрашивать путь. */
    fun install() {
        if (ProxySelector.getDefault() is Selector) return
        ProxySelector.setDefault(Selector(ProxySelector.getDefault()))
    }

    private class Selector(private val system: ProxySelector?) : ProxySelector() {
        override fun select(uri: URI): List<Proxy> {
            val p = port ?: return system?.select(uri) ?: listOf(Proxy.NO_PROXY)
            if (isHome(uri.host)) return listOf(Proxy.NO_PROXY)
            // Имя сайта уходит в шлюз как есть: система его не спрашивает.
            return listOf(Proxy(Proxy.Type.HTTP, InetSocketAddress("127.0.0.1", p)))
        }

        override fun connectFailed(uri: URI?, address: SocketAddress?, e: IOException?) {
            if (port == null) system?.connectFailed(uri, address, e)
        }
    }

    /** Включён ли «Доступ»: тогда имена сайтов у системы не спрашиваем. */
    val on get() = port != null

    fun isHome(host: String?): Boolean {
        val h = host?.trim('[', ']')?.lowercase() ?: return false
        if (h == "localhost" || h.endsWith(".localhost") || h.endsWith(".local")) return true
        // Только числовые адреса: имя здесь спрашивать нельзя.
        if (!Regex("[0-9.]+|[0-9a-f:.]*:[0-9a-f:.]*").matches(h)) return false
        val a = runCatching { InetAddress.getByName(h) }.getOrNull() ?: return false
        val b = a.address
        // 0.0.0.0/8 и 100.64.0.0/10 — тоже свои, как и в lib/core/network/gate.dart.
        if (b.size == 4 && (b[0].toInt() == 0 || b[0].toInt() == 100 && (b[1].toInt() and 0xC0) == 64)) return true
        return a.isLoopbackAddress || a.isSiteLocalAddress || a.isLinkLocalAddress
    }

    /** null — как обычно. [done] получает false, если браузер телефона не умеет ходить через шлюз. */
    fun route(to: Int?, done: (Boolean) -> Unit) {
        install()
        port = to
        cut?.invoke()
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) return done(to == null)
        val now = Executor { it.run() }
        if (to == null) {
            ProxyController.getInstance().clearProxyOverride(now) { done(true) }
        } else {
            val c = ProxyConfig.Builder().addProxyRule("http://127.0.0.1:$to").build()
            ProxyController.getInstance().setProxyOverride(c, now) { done(true) }
        }
    }

    private const val KEY = "koeshelf-access"

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(KEY, null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(
                KeyGenParameterSpec.Builder(KEY, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .build(),
            )
            generateKey()
        }
    }

    fun seal(data: ByteArray): ByteArray {
        val c = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, key()) }
        return c.iv + c.doFinal(data)
    }

    fun unseal(data: ByteArray): ByteArray {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, data, 0, 12))
        return c.doFinal(data, 12, data.size - 12)
    }
}
