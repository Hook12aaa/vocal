package io.github.vocal.service

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.IBinder
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import kotlinx.coroutines.CompletableDeferred

class RecordService : Service() {
    companion object {
        private const val EXTRA_REQUEST = "request"
        private val requests = ConcurrentHashMap<String, CompletableDeferred<Unit>>()

        suspend fun enterForeground(context: Context) {
            val request = UUID.randomUUID().toString()
            val entered = CompletableDeferred<Unit>()
            requests[request] = entered
            try {
                context.startForegroundService(Intent(context, RecordService::class.java).putExtra(EXTRA_REQUEST, request))
            } catch (refused: RuntimeException) {
                requests.remove(request)
                throw refused
            }
            entered.await()
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, RecordService::class.java))
        }
    }

    private var inForeground = false

    override fun onBind(intent: Intent): IBinder? = null

    override fun onStartCommand(intent: Intent, flags: Int, startId: Int): Int {
        val entered = checkNotNull(requests.remove(intent.getStringExtra(EXTRA_REQUEST))) { "start without a waiting request" }
        try {
            startForeground(ReadyNotification.ID, ReadyNotification.build(this), ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
            inForeground = true
            entered.complete(Unit)
        } catch (refused: RuntimeException) {
            entered.completeExceptionally(refused)
            if (!inForeground) stopSelf(startId)
        }
        return START_NOT_STICKY
    }
}
