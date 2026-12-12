package io.github.vocal.audio

import android.media.AudioRecord
import android.media.AudioRouting
import android.os.Handler
import android.os.Looper
import io.github.vocal.core.Interruption
import io.github.vocal.core.LevelMeter
import io.github.vocal.core.ReadAheadFeed
import io.github.vocal.core.StorageFullException
import io.github.vocal.core.WavTakeWriter
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.withContext

internal class MicCapture(
    private val record: AudioRecord,
    private val writer: WavTakeWriter,
    private val feed: ReadAheadFeed,
    private val routingWatch: AudioRouting.OnRoutingChangedListener?,
    private val onLevel: (Float) -> Unit,
    private val onInterruption: (Interruption) -> Unit,
) {
    private companion object {
        const val LEVELS_PER_SECOND = 30
    }

    @Volatile private var stopRequested = false
    @Volatile private var storageFull = false
    private val firstBuffer = CompletableDeferred<Unit>()
    private val finished = CompletableDeferred<Unit>()
    private val meter = LevelMeter()
    private val thread = Thread(::run, "take capture")

    suspend fun begin() {
        thread.start()
        firstBuffer.await()
    }

    suspend fun end() {
        stopRequested = true
        try {
            finished.await()
        } catch (failure: Throwable) {
            withContext(NonCancellable) { feed.abandon() }
            throw failure
        }
        if (storageFull) feed.abandon() else feed.drain()
    }

    private fun run() {
        val failure = attempt(null) {
            routingWatch?.let { record.addOnRoutingChangedListener(it, Handler(Looper.getMainLooper())) }
            readUntilStopped()
        }
            .let { attempt(it) { routingWatch?.let(record::removeOnRoutingChangedListener) } }
            .let { attempt(it) { record.stop() } }
            .let { attempt(it) { record.release() } }
            .let { attempt(it) { writer.close() } }
        if (failure == null) {
            finished.complete(Unit)
        } else {
            firstBuffer.completeExceptionally(failure)
            finished.completeExceptionally(failure)
        }
    }

    private inline fun attempt(earlier: Throwable?, step: () -> Unit): Throwable? =
        try {
            step()
            earlier
        } catch (thrown: Throwable) {
            earlier?.apply { addSuppressed(thrown) } ?: thrown
        }

    private fun readUntilStopped() {
        record.startRecording()
        val chunk = ShortArray(record.sampleRate / LEVELS_PER_SECOND)
        while (!stopRequested) {
            val count = record.read(chunk, 0, chunk.size)
            check(count >= 0) { "AudioRecord read failed with $count" }
            if (count == 0) continue
            firstBuffer.complete(Unit)
            onLevel(meter.level(chunk, count))
            try {
                writer.write(chunk, count)
            } catch (full: StorageFullException) {
                storageFull = true
                onInterruption(Interruption.StorageFull)
                return
            }
            feed.append(chunk, count)
        }
    }
}
