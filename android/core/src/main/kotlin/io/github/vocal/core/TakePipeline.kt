package io.github.vocal.core

import java.io.IOException
import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

internal class TakePipeline(
    private val transcriber: Transcriber,
    private val inserter: Inserter,
    private val filing: TakeFiling,
    private val history: DictationHistory,
    private val storage: CoroutineContext,
    private val delegate: TakePipelineDelegate,
    scope: CoroutineScope,
) {
    private sealed interface QueuedTake {
        val audio: TakeAudio
        val target: FocusTarget?
        val recordedId: TakeId?

        class Recorded(
            override val audio: TakeAudio.Recorded,
            override val target: FocusTarget?,
            val finalised: Deferred<RecorderOutcome>,
        ) : QueuedTake {
            override val recordedId: TakeId get() = audio.id
        }

        class Retried(override val audio: TakeAudio.Kept, override val target: FocusTarget?) : QueuedTake {
            override val recordedId: TakeId? get() = null
        }
    }

    var retryQueued = false
        private set

    private val queue = Channel<QueuedTake>(Channel.UNLIMITED)

    init {
        scope.launch {
            for (item in queue) process(item)
        }
    }

    fun enqueueRecorded(take: TakeAudio.Recorded, target: FocusTarget?, finalised: Deferred<RecorderOutcome>) {
        enqueue(QueuedTake.Recorded(take, target, finalised))
    }

    fun enqueueRetry(take: TakeAudio.Kept, target: FocusTarget?) {
        retryQueued = true
        enqueue(QueuedTake.Retried(take, target))
    }

    private fun enqueue(item: QueuedTake) {
        delegate.takeQueued(BubbleState.Reading(item.recordedId))
        check(queue.trySend(item).isSuccess) { "take queue refused a take" }
    }

    private class TakeEnding(val audio: AudioDisposal, val conclusion: TakeConclusion)

    private sealed interface Reading {
        class Text(val text: String) : Reading

        class Failed(val ending: TakeEnding) : Reading
    }

    private suspend fun process(item: QueuedTake) {
        conclude(item, recorderEnding(item) ?: readThenLand(item))
    }

    private suspend fun recorderEnding(item: QueuedTake): TakeEnding? =
        when (item) {
            is QueuedTake.Recorded -> endingAfterRecorder(item.finalised.await(), item.audio)
            is QueuedTake.Retried ->
                if (item.audio.file.exists()) null else TakeEnding(AudioDisposal.Untouched, TakeConclusion.Resting)
        }

    private fun endingAfterRecorder(outcome: RecorderOutcome, audio: TakeAudio): TakeEnding? =
        when (outcome) {
            RecorderOutcome.Finalised -> null
            is RecorderOutcome.Jammed ->
                TakeEnding(filing.disposalAfter(outcome, audio), TakeConclusion.jammed(outcome.jam))
        }

    private suspend fun readThenLand(item: QueuedTake): TakeEnding =
        when (val reading = read(item)) {
            is Reading.Text -> land(item, reading.text)
            is Reading.Failed -> reading.ending
        }

    private suspend fun read(item: QueuedTake): Reading =
        catchingFailure { transcribeRetryingOnce(item) }.fold(
            onSuccess = { text -> Reading.Text(text) },
            onFailure = { failure -> Reading.Failed(endingAfterReadingFailed(failure, item.audio)) },
        )

    private fun endingAfterReadingFailed(failure: Throwable, audio: TakeAudio): TakeEnding =
        when (failure) {
            is ModelMissingException -> TakeEnding(AudioDisposal.Keep, TakeConclusion.jammed(Jam.ModelMissing))
            else -> TakeEnding(filing.afterReadingFailed(audio), TakeConclusion.jammed(Jam.TranscriptionFailed))
        }

    private suspend fun land(item: QueuedTake, text: String): TakeEnding {
        val words = wordCount(text)
        if (words == 0) return TakeEnding(AudioDisposal.Discard, TakeConclusion.Showing(BubbleState.NothingHeard))
        val typed = type(text, item.target)
        return TakeEnding(AudioDisposal.Discard, TakeConclusion.Showing(landing(text, words, item.target, typed)))
    }

    private suspend fun landing(text: String, words: Int, target: FocusTarget?, typed: Boolean): BubbleState =
        try {
            if (target?.isSecret != true) {
                withContext(storage) {
                    if (typed) {
                        history.keep(text, target?.app)
                    } else {
                        history.keepUntyped(text, target?.app)
                    }
                }
            }
            BubbleState.Landed(words, typed = typed)
        } catch (failure: IOException) {
            BubbleState.Jammed(failure.jam())
        }

    private suspend fun transcribeRetryingOnce(item: QueuedTake): String {
        val firstRead = catchingFailure { transcribe(item) }
        return when (val failure = firstRead.exceptionOrNull()) {
            null -> firstRead.getOrThrow()
            is ModelMissingException -> throw failure
            else -> transcribe(item)
        }
    }

    private suspend fun transcribe(item: QueuedTake): String {
        delegate.present(BubbleState.Reading(item.recordedId))
        return transcriber.transcribe(item.audio)
    }

    private suspend fun type(text: String, target: FocusTarget?): Boolean =
        target != null && target.isStillFocused() && inserter.insert(text, target)

    private fun conclude(item: QueuedTake, ending: TakeEnding) {
        if (item is QueuedTake.Retried) retryQueued = false
        delegate.takeLeftQueue()
        delegate.concluded(filing.disposeThenConclude(item.audio, ending.audio, ending.conclusion))
    }
}
