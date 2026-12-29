package eu.kanade.tachiyomi.network

import android.content.Context
import eu.kanade.tachiyomi.network.interceptor.CloudflareInterceptor
import eu.kanade.tachiyomi.network.interceptor.UncaughtExceptionInterceptor
import eu.kanade.tachiyomi.network.interceptor.UserAgentInterceptor
import okhttp3.Cache
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Response
import java.io.File
import java.io.IOException
import java.net.Inet6Address
import java.net.Proxy
import java.util.concurrent.TimeUnit

/**
 * KoeShelf: упрощённая версия класса Mihon. Настроек DNS и прохождения проверок Cloudflare нет намеренно:
 * защиту сайтов приложение не обходит, такой источник сообщает об ошибке.
 */
class NetworkHelper(context: Context) {
    val cookieJar = AndroidCookieJar()

    val client: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .cookieJar(cookieJar)
            .connectTimeout(30, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .callTimeout(2, TimeUnit.MINUTES)
            .cache(Cache(File(context.cacheDir, "ext_network"), 5L * 1024 * 1024))
            .addInterceptor(UncaughtExceptionInterceptor())
            .addInterceptor(UserAgentInterceptor(::defaultUserAgentProvider))
            .addInterceptor(CloudflareInterceptor())
            .addNetworkInterceptor(::noHomeRedirect)
            .build()
    }

    /** Сайт из интернета не должен перенаправить приложение в домашнюю сеть человека. */
    private fun noHomeRedirect(chain: Interceptor.Chain): Response {
        val to = chain.connection()?.route()
        if (to != null && to.proxy.type() == Proxy.Type.DIRECT && chain.request().url.host != chain.call().request().url.host) {
            val a = to.socketAddress.address
            if (a == null || a.isLoopbackAddress || a.isSiteLocalAddress || a.isLinkLocalAddress || a.isAnyLocalAddress ||
                (a is Inet6Address && (a.address[0].toInt() and 0xfe) == 0xfc)
            ) {
                throw IOException("Redirect to a local address")
            }
        }
        return chain.proceed(chain.request())
    }

    @Deprecated("The regular client is enough")
    @Suppress("UNUSED")
    val cloudflareClient: OkHttpClient get() = client

    fun defaultUserAgentProvider() =
        "Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Mobile Safari/537.36"
}
