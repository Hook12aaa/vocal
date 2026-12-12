package io.github.vocal.core

internal sealed interface TakeConclusion {
    data class Showing(val state: BubbleState) : TakeConclusion

    data object Resting : TakeConclusion

    companion object {
        fun jammed(jam: Jam): TakeConclusion = Showing(BubbleState.Jammed(jam))
    }
}
