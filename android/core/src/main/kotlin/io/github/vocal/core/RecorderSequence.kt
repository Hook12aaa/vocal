package io.github.vocal.core

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Job
import kotlinx.coroutines.async

internal class RecorderSequence(private val recorder: Recorder, private val scope: CoroutineScope) {
    private var lastOperation: Job? = null

    fun start(
        take: TakeAudio.Recorded,
        onLevel: (Float) -> Unit,
        onInterruption: (Interruption) -> Unit,
    ): Deferred<StartResult> {
        val previous = lastOperation
        val started = scope.async(start = CoroutineStart.LAZY) {
            previous?.join()
            startRecorder(take, onLevel, onInterruption)
        }
        lastOperation = started
        started.start()
        return started
    }

    fun finalise(started: Deferred<StartResult>, storageFull: () -> Boolean): Deferred<RecorderOutcome> {
        val previous = lastOperation
        val finalised = scope.async {
            previous?.join()
            when (val result = started.await()) {
                is StartResult.Failed -> RecorderOutcome.StartFailed(result.jam)
                is StartResult.Running -> stopRecorder(storageFull)
            }
        }
        lastOperation = finalised
        return finalised
    }

    suspend fun settled() {
        lastOperation?.join()
    }

    private suspend fun startRecorder(
        take: TakeAudio.Recorded,
        onLevel: (Float) -> Unit,
        onInterruption: (Interruption) -> Unit,
    ): StartResult {
        val started = catchingFailure { recorder.start(take.id, take.file, onLevel, onInterruption) }
        return when (val failure = started.exceptionOrNull()) {
            null -> StartResult.Running(started.getOrThrow())
            is StorageFullException -> StartResult.Failed(failure.jam())
            else -> StartResult.Failed(Jam.MicBusy)
        }
    }

    private suspend fun stopRecorder(storageFull: () -> Boolean): RecorderOutcome {
        if (catchingFailure { recorder.stop() }.isFailure) return RecorderOutcome.StopFailed
        return if (storageFull()) RecorderOutcome.StorageFull else RecorderOutcome.Finalised
    }
}
