package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class BubbleStateTest {
    @Test
    fun idleAndNothingHeardDoNotAskForTap() {
        assertFalse(BubbleState.Idle.asksForTap)
        assertFalse(BubbleState.NothingHeard.asksForTap)
    }

    @Test
    fun anUntypedLandingAsksForTapAndATypedOneDoesNot() {
        assertTrue(BubbleState.Landed(5, false).asksForTap)
        assertFalse(BubbleState.Landed(5, true).asksForTap)
    }
}
