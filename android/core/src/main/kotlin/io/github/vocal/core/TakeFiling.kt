package io.github.vocal.core

import java.io.IOException

internal class TakeFiling(private val store: TakeStore) {
    fun disposalAfter(outcome: RecorderOutcome.Jammed, audio: TakeAudio): AudioDisposal =
        when (outcome) {
            is RecorderOutcome.StartFailed -> discardIfWritten(audio)
            RecorderOutcome.StorageFull, RecorderOutcome.StopFailed -> keepIfWritten(audio)
        }

    fun afterReadingFailed(audio: TakeAudio): AudioDisposal =
        when (audio) {
            is TakeAudio.Recorded -> AudioDisposal.Keep
            is TakeAudio.Kept -> AudioDisposal.Discard
        }

    fun concludeAfter(take: TakeAudio.Recorded, outcome: RecorderOutcome.Jammed): TakeConclusion =
        disposeThenConclude(take, disposalAfter(outcome, take), TakeConclusion.jammed(outcome.jam))

    fun disposeThenConclude(audio: TakeAudio, disposal: AudioDisposal, conclusion: TakeConclusion): TakeConclusion =
        try {
            dispose(audio, disposal)
            conclusion
        } catch (failure: IOException) {
            TakeConclusion.jammed(failure.jam())
        }

    private fun keepIfWritten(audio: TakeAudio): AudioDisposal =
        if (audio.file.exists()) AudioDisposal.Keep else AudioDisposal.Untouched

    private fun discardIfWritten(audio: TakeAudio): AudioDisposal =
        if (audio.file.exists()) AudioDisposal.Discard else AudioDisposal.Untouched

    private fun dispose(audio: TakeAudio, disposal: AudioDisposal) {
        when (audio) {
            is TakeAudio.Recorded -> when (disposal) {
                AudioDisposal.Keep -> store.markFailed(audio.id)
                AudioDisposal.Discard -> store.discard(audio.id)
                AudioDisposal.Untouched -> Unit
            }
            is TakeAudio.Kept -> when (disposal) {
                AudioDisposal.Discard -> store.discardFailed(audio.file)
                AudioDisposal.Keep, AudioDisposal.Untouched -> Unit
            }
        }
    }
}
