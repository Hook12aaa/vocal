package io.github.vocal.core

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.launch

class ReadAheadFeed(private val take: TakeId, private val readAhead: ReadAhead, scope: CoroutineScope) {
    private val chunks = Channel<FloatArray>(Channel.UNLIMITED)
    private val feeder = scope.launch {
        val stream = PieceStream()
        for (chunk in chunks) stream.append(chunk).forEach { readAhead.heard(take, it) }
    }
    private var filling = FloatArray(FEED_CHUNK_SAMPLES)
    private var filled = 0

    fun append(pcm: ShortArray, count: Int) {
        for (i in 0 until count) {
            filling[filled] = pcm[i] / WavFormat.PCM_FULL_SCALE
            filled += 1
            if (filled == filling.size) {
                check(chunks.trySend(filling).isSuccess) { "audio heard after the take ended" }
                filling = FloatArray(FEED_CHUNK_SAMPLES)
                filled = 0
            }
        }
    }

    suspend fun drain() {
        chunks.close()
        feeder.join()
    }

    suspend fun abandon() {
        chunks.close()
        feeder.cancelAndJoin()
        readAhead.forget(take)
    }

    private companion object {
        const val FEED_CHUNK_SAMPLES = 5 * WavFormat.SAMPLE_RATE
    }
}
