package io.github.vocal.core

class BubblePresence(private val now: () -> Long) {
    private var keyboardOpen = false
    private var secretFieldHasFocus = false
    private var state: BubbleState = BubbleState.Idle
    private var stateSince = now()

    fun keyboardOpened(open: Boolean) {
        keyboardOpen = open
    }

    fun secretFieldFocused(focused: Boolean) {
        secretFieldHasFocus = focused
    }

    fun stateChanged(state: BubbleState) {
        if (state == this.state) return
        this.state = state
        stateSince = now()
    }

    fun presence(): Presence =
        when {
            isBusy() -> Presence.Full
            secretFieldHasFocus -> Presence.Hidden
            keyboardOpen -> Presence.Full
            else -> labelDeadline()?.let(::fullUntil) ?: Presence.Hidden
        }

    fun labelVisible(): Boolean {
        if (presence() == Presence.Hidden) return false
        if (state is BubbleState.Noticed) return true
        val deadline = labelDeadline() ?: return false
        return (state.asksForTap && keyboardOpen) || now() < deadline
    }

    fun nextChangeAt(): Long? {
        if (presence() == Presence.Hidden) return null
        return labelDeadline()?.takeIf { it > now() }
    }

    private fun labelDeadline(): Long? =
        when {
            state.asksForTap -> stateSince + LabelTiming.TAP_TO_MILLIS
            state is BubbleState.NothingHeard || state is BubbleState.Landed || state is BubbleState.Jammed ->
                stateSince + LabelTiming.PLAIN_MILLIS
            else -> null
        }

    private fun isBusy(): Boolean =
        state is BubbleState.Starting ||
            state is BubbleState.Listening ||
            state is BubbleState.Reading ||
            state is BubbleState.Noticed

    private fun fullUntil(deadline: Long): Presence = if (now() < deadline) Presence.Full else Presence.Hidden
}
