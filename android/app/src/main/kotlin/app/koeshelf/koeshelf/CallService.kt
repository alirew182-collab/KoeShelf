package app.koeshelf.koeshelf

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

private const val CHANNEL = "call"
private const val ID = 4712
private const val LEAVE = "leave"

/** Держит разговор, пока приложение свёрнуто: без видимой службы Android глушит микрофон и связь. */
class CallService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == LEAVE) {
            end()
            return START_NOT_STICKY
        }
        val note = note(intent)
        try {
            if (Build.VERSION.SDK_INT >= 30) {
                // Кто только слушает, тому микрофон не нужен: и системе говорим то же.
                val type = if (intent.getBooleanExtra("mic", false)) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                } else {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                }
                startForeground(ID, note, type)
            } else {
                startForeground(ID, note)
            }
        } catch (e: Exception) {
            // Система не разрешила: разговор идёт, пока приложение открыто.
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun note(i: Intent): Notification {
        val m = getSystemService(NotificationManager::class.java)
        m.createNotificationChannel(
            NotificationChannel(CHANNEL, i.getStringExtra("channel"), NotificationManager.IMPORTANCE_LOW),
        )
        val open = PendingIntent.getActivity(
            this, 0, packageManager.getLaunchIntentForPackage(packageName), PendingIntent.FLAG_IMMUTABLE,
        )
        val leave = PendingIntent.getService(
            this, 1, Intent(this, CallService::class.java).setAction(LEAVE), PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(i.getStringExtra("title"))
            .setContentText(i.getStringExtra("text"))
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
            .setContentIntent(open)
            .addAction(Notification.Action.Builder(null, i.getStringExtra("leave"), leave).build())
            .build()
    }

    /** Приложение смахнули из недавних: микрофон не должен остаться включённым. */
    override fun onTaskRemoved(rootIntent: Intent?) = end()

    private fun end() {
        MainActivity.channel?.invokeMethod("callLeave", null)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    companion object {
        fun start(c: Context, a: Map<*, *>) {
            val i = Intent(c, CallService::class.java).putExtra("mic", a["mic"] == true)
            for (k in listOf("title", "text", "leave", "channel")) i.putExtra(k, a[k] as? String)
            c.startForegroundService(i)
        }

        fun stop(c: Context) {
            c.stopService(Intent(c, CallService::class.java))
        }
    }
}
