package io.github.vocal.core

sealed interface BubbleState {
    data object Idle : BubbleState

    data class Starting(val take: TakeId) : BubbleState

    data class Listening(val level: Float, val take: TakeId) : BubbleState

    data class Reading(val take: TakeId?) : BubbleState

    data class Landed(val words: Int, val typed: Boolean) : BubbleState

    data object NothingHeard : BubbleState

    data class Jammed(val jam: Jam) : BubbleState

    data class Noticed(val notice: Notice, val level: Float?, val take: TakeId) : BubbleState
}

val BubbleState.asksForTap: Boolean
    get() =
        when (this) {
            is BubbleState.Landed -> !typed
            is BubbleState.Jammed -> jam.asksForTap
            BubbleState.Idle, is BubbleState.Starting, is BubbleState.Listening, is BubbleState.Reading,
            BubbleState.NothingHeard, is BubbleState.Noticed,
            -> false
        }
