package io.github.vocal.history

import io.github.vocal.core.Dictation
import io.github.vocal.core.DictationHistory
import io.github.vocal.core.Retention
import io.github.vocal.prefs.StoredRetention
import io.github.vocal.prefs.StoredStrings
import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class HistoryKeeper(
    private val history: DictationHistory,
    private val strings: StoredStrings,
    private val storage: CoroutineContext,
    private val scope: CoroutineScope,
    private val now: () -> Long,
) {
    private companion object {
        const val QUIET_HISTORY_MILLIS = 3_600_000L
        const val SOONEST_EXPIRY_MILLIS = 1_000L
    }

    private var expiry: Job? = null

    suspend fun current(): KeptHistory =
        withContext(storage) { KeptHistory(StoredRetention.read(strings), history.recent()) }

    suspend fun recent(): List<Dictation> = withContext(storage) { history.recent() }

    suspend fun keepFor(retention: Retention) {
        withContext(storage) {
            StoredRetention.write(strings, retention)
            history.expire()
        }
        expireNow()
    }

    suspend fun delete(id: String) {
        withContext(storage) { history.delete(id) }
    }

    suspend fun deleteAll() {
        withContext(storage) { history.deleteAll() }
    }

    fun expireNow() {
        expiry?.cancel()
        expiry = scope.launch {
            while (true) {
                val next = withContext(storage) {
                    history.expire()
                    history.nextExpiryAt()
                }
                delay(untilExpiry(next))
            }
        }
    }

    private fun untilExpiry(next: Long?): Long {
        val from = now()
        return ((next ?: (from + QUIET_HISTORY_MILLIS)) - from).coerceAtLeast(SOONEST_EXPIRY_MILLIS)
    }
}
