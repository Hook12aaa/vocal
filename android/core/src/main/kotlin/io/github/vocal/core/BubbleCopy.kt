package io.github.vocal.core

object BubbleCopy {
    private const val RECORDING_SPOKEN = "Recording — tap to stop"
    private const val NOTHING_HEARD = "Didn't catch anything"

    val couldntDownload: String = "Couldn't download — tap to try again"

    fun label(state: BubbleState, downloadFraction: Float?): String? =
        when (state) {
            BubbleState.Idle, is BubbleState.Starting, is BubbleState.Listening, is BubbleState.Reading -> null
            is BubbleState.Landed -> landed(state)
            BubbleState.NothingHeard -> NOTHING_HEARD
            is BubbleState.Jammed -> jammed(state.jam, downloadFraction)
            is BubbleState.Noticed -> notice(state.notice)
        }

    fun spokenLabel(state: BubbleState, downloadFraction: Float?): String =
        when (state) {
            BubbleState.Idle -> "Vocal — tap to start dictating"
            is BubbleState.Starting, is BubbleState.Listening -> RECORDING_SPOKEN
            is BubbleState.Reading -> "Writing out what you said"
            is BubbleState.Noticed -> "${notice(state.notice)}. $RECORDING_SPOKEN"
            is BubbleState.Landed -> landed(state)
            BubbleState.NothingHeard -> NOTHING_HEARD
            is BubbleState.Jammed -> jammed(state.jam, downloadFraction)
        }

    fun gettingReady(fraction: Float): String = "Getting ready… ${(fraction * 100).toInt()}%"

    private fun landed(state: BubbleState.Landed): String =
        when {
            !state.typed -> "Didn't type — tap to get it back"
            state.words == 1 -> "1 word typed"
            else -> "${state.words} words typed"
        }

    private fun notice(notice: Notice): String =
        when (notice) {
            Notice.UsingPhoneMic -> "Using phone mic"
            Notice.SwitchedToPhoneMic -> "Switched to phone mic"
        }

    private fun jammed(jam: Jam, downloadFraction: Float?): String =
        when (jam) {
            Jam.MicAccessOff -> "Vocal can't hear you — tap to fix"
            Jam.ModelMissing -> downloadFraction?.let(::gettingReady) ?: "Setting up — tap to finish"
            Jam.DownloadFailed -> couldntDownload
            Jam.TranscriptionFailed -> "Couldn't hear that — tap to try again"
            Jam.StorageFull -> "Phone storage is full — free up space"
            Jam.MicBusy -> "Mic is busy — tap to try again"
        }
}
