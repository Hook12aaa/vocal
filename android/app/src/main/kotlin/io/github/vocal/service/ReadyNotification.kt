package io.github.vocal.service

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import io.github.vocal.R

object ReadyNotification {
    const val ID = 7
    private const val CHANNEL = "ready"
    private const val TEXT = "Vocal is ready"

    fun build(context: Context): Notification {
        val channel = NotificationChannel(CHANNEL, TEXT, NotificationManager.IMPORTANCE_MIN).apply { setSound(null, null) }
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        return Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_launcher_monochrome)
            .setContentTitle(TEXT)
            .setOngoing(true)
            .build()
    }
}
