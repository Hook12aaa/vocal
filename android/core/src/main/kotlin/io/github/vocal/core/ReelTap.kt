package io.github.vocal.core

object ReelTap {
    fun route(state: BubbleState): ReelTapAction {
        if ((state as? BubbleState.Landed)?.typed == false) return ReelTapAction.OpenRecent
        return when ((state as? BubbleState.Jammed)?.jam) {
            Jam.MicAccessOff, Jam.ModelMissing, Jam.DownloadFailed -> ReelTapAction.OpenSetup
            Jam.StorageFull -> ReelTapAction.OpenStorage
            Jam.TranscriptionFailed, Jam.MicBusy, null -> ReelTapAction.Toggle
        }
    }
}
