package io.github.vocal.core

import java.io.IOException

internal class OutcomeBoard(private val store: TakeStore) {
    private var unsettled: BubbleState? = null

    fun resting(): BubbleState =
        try {
            if (store.failedTake() == null) BubbleState.Idle else BubbleState.Jammed(Jam.TranscriptionFailed)
        } catch (failure: IOException) {
            BubbleState.Jammed(failure.jam())
        }

    fun remember(outcome: BubbleState) {
        unsettled = moreImportant(unsettled, outcome)
    }

    fun summary(queueEmpty: Boolean, outcome: BubbleState): BubbleState {
        val remembered = unsettled
        if (!queueEmpty || remembered == null) return outcome
        unsettled = null
        return remembered
    }

    fun forget(jam: Jam) {
        if (unsettled == BubbleState.Jammed(jam)) unsettled = null
    }

    private fun moreImportant(earlier: BubbleState?, later: BubbleState): BubbleState =
        when {
            later is BubbleState.Jammed -> later
            earlier is BubbleState.Jammed -> earlier
            else -> later
        }
}
