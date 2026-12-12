package io.github.vocal.service

import android.app.ForegroundServiceStartNotAllowedException
import io.github.vocal.prefs.StoredRecordPath
import io.github.vocal.prefs.StoredStrings

class ForegroundGate(
    private val strings: StoredStrings,
    private val micGranted: () -> Boolean,
    private val enterForeground: suspend () -> Unit,
    private val leaveForeground: () -> Unit,
) {
    suspend fun enter() {
        try {
            enterForeground()
        } catch (refused: RuntimeException) {
            if (!refused.isForegroundRefusal() || StoredRecordPath.read(strings) == RecordPath.Persistent) throw refused
            StoredRecordPath.write(strings, RecordPath.Persistent)
            enterForeground()
        }
    }

    suspend fun keepReadyIfAllowed() {
        if (!micGranted() || StoredRecordPath.read(strings) != RecordPath.Persistent) return
        try {
            enterForeground()
        } catch (refused: RuntimeException) {
            if (!refused.isForegroundRefusal()) throw refused
        }
    }

    fun leave() {
        if (StoredRecordPath.read(strings) == RecordPath.Tap) leaveForeground()
    }

    private fun RuntimeException.isForegroundRefusal(): Boolean =
        this is ForegroundServiceStartNotAllowedException || this is SecurityException
}
