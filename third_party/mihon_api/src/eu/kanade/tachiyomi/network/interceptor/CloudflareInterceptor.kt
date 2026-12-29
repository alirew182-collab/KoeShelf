package eu.kanade.tachiyomi.network.interceptor

import okhttp3.Interceptor
import okhttp3.Response
import java.io.IOException

/**
 * KoeShelf: расширения ищут этот класс по имени и без него не работают вовсе. В Mihon он проходит проверку сайта за
 * человека, здесь нет: обычные ответы идут без изменений, а о проверке приложение честно сообщает.
 */
class CloudflareInterceptor : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response {
        val response = chain.proceed(chain.request())
        if (response.header("cf-mitigated") == "challenge") {
            response.close()
            throw IOException("Cloudflare challenge")
        }
        return response
    }
}
