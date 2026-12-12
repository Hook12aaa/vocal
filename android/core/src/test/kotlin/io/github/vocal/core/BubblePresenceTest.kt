package io.github.vocal.core

import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class BubblePresenceTest {
    private var clock = 1_000L
    private val presence = BubblePresence { clock }
    private val take = TakeId(UUID.randomUUID())

    private fun advance(millis: Long) {
        clock += millis
    }

    @Test
    fun hiddenWhenNoKeyboardAndIdle() {
        assertEquals(Presence.Hidden, presence.presence())
        assertFalse(presence.labelVisible())
        assertNull(presence.nextChangeAt())
    }

    @Test
    fun fullWhileTheKeyboardIsOpen() {
        presence.keyboardOpened(true)
        advance(60_000)
        assertEquals(Presence.Full, presence.presence())
        presence.keyboardOpened(false)
        assertEquals(Presence.Hidden, presence.presence())
    }

    @Test
    fun hiddenInAPasswordFieldEvenWithTheKeyboardOpenUnlessBusy() {
        presence.keyboardOpened(true)
        presence.secretFieldFocused(true)
        assertEquals(Presence.Hidden, presence.presence())
        assertFalse(presence.labelVisible())
        assertNull(presence.nextChangeAt())
        presence.stateChanged(BubbleState.Listening(0.4f, take))
        assertEquals(Presence.Full, presence.presence())
        presence.stateChanged(BubbleState.Landed(3, true))
        assertEquals(Presence.Hidden, presence.presence())
        presence.secretFieldFocused(false)
        assertEquals(Presence.Full, presence.presence())
    }

    @Test
    fun recordingStaysFullWithKeyboardClosed() {
        presence.stateChanged(BubbleState.Starting(take))
        presence.stateChanged(BubbleState.Listening(0.4f, take))
        advance(120_000)
        assertEquals(Presence.Full, presence.presence())
        assertNull(presence.nextChangeAt())
        presence.stateChanged(BubbleState.Reading(take))
        advance(30_000)
        assertEquals(Presence.Full, presence.presence())
        presence.stateChanged(BubbleState.Noticed(Notice.UsingPhoneMic, 0.3f, take))
        advance(30_000)
        assertEquals(Presence.Full, presence.presence())
    }

    @Test
    fun keyboardClosingMidTakeKeepsTheReelUntilTheOutcomeLabelsWindowEnds() {
        presence.keyboardOpened(true)
        presence.stateChanged(BubbleState.Listening(0.4f, take))
        presence.keyboardOpened(false)
        assertEquals(Presence.Full, presence.presence())
        presence.stateChanged(BubbleState.Landed(3, true))
        advance(LabelTiming.PLAIN_MILLIS - 1)
        assertEquals(Presence.Full, presence.presence())
        advance(1)
        assertEquals(Presence.Hidden, presence.presence())
    }

    @Test
    fun anUntypedLandingWithTheKeyboardClosedStaysForTenSeconds() {
        presence.stateChanged(BubbleState.Landed(3, false))
        advance(LabelTiming.TAP_TO_MILLIS - 1)
        assertEquals(Presence.Full, presence.presence())
        assertTrue(presence.labelVisible())
        assertEquals(clock + 1, presence.nextChangeAt())
        advance(1)
        assertEquals(Presence.Hidden, presence.presence())
        assertFalse(presence.labelVisible())
        assertNull(presence.nextChangeAt())
    }

    @Test
    fun anUntypedLandingInAPasswordFieldWithNoKeyboardIsHiddenWithNoLabel() {
        presence.secretFieldFocused(true)
        presence.stateChanged(BubbleState.Landed(3, false))
        assertEquals(Presence.Hidden, presence.presence())
        assertFalse(presence.labelVisible())
    }

    @Test
    fun plainLabelFadesAfterThePlainTime() {
        presence.stateChanged(BubbleState.Landed(24, true))
        assertTrue(presence.labelVisible())
        assertEquals(clock + LabelTiming.PLAIN_MILLIS, presence.nextChangeAt())
        advance(LabelTiming.PLAIN_MILLIS - 1)
        assertTrue(presence.labelVisible())
        advance(1)
        assertFalse(presence.labelVisible())
        assertEquals(Presence.Hidden, presence.presence())
    }

    @Test
    fun nextChangeReportsLabelDeadlinesWithTheKeyboardOpen() {
        presence.keyboardOpened(true)
        presence.stateChanged(BubbleState.Landed(24, true))
        assertEquals(clock + LabelTiming.PLAIN_MILLIS, presence.nextChangeAt())
        presence.stateChanged(BubbleState.Jammed(Jam.MicBusy))
        assertEquals(clock + LabelTiming.TAP_TO_MILLIS, presence.nextChangeAt())
    }

    @Test
    fun storageFullBehavesAsPlainLabel() {
        presence.stateChanged(BubbleState.Jammed(Jam.StorageFull))
        assertTrue(presence.labelVisible())
        advance(LabelTiming.PLAIN_MILLIS)
        assertFalse(presence.labelVisible())
        assertEquals(Presence.Hidden, presence.presence())
    }

    @Test
    fun noticedLabelShowsWhileTheStateHolds() {
        presence.stateChanged(BubbleState.Noticed(Notice.SwitchedToPhoneMic, 0.2f, take))
        advance(30_000)
        assertTrue(presence.labelVisible())
        presence.stateChanged(BubbleState.Listening(0.2f, take))
        assertFalse(presence.labelVisible())
    }

    @Test
    fun tapToLabelHoldsTenSeconds() {
        presence.stateChanged(BubbleState.Jammed(Jam.TranscriptionFailed))
        advance(LabelTiming.TAP_TO_MILLIS - 1)
        assertEquals(Presence.Full, presence.presence())
        assertEquals(clock + 1, presence.nextChangeAt())
        advance(1)
        assertEquals(Presence.Hidden, presence.presence())
    }

    @Test
    fun tapToLabelStaysWhileKeyboardOpen() {
        presence.keyboardOpened(true)
        presence.stateChanged(BubbleState.Jammed(Jam.MicAccessOff))
        advance(60_000)
        assertTrue(presence.labelVisible())
        assertNull(presence.nextChangeAt())
    }

    @Test
    fun keyboardReopenShowsTapToLabelAgain() {
        presence.stateChanged(BubbleState.Jammed(Jam.DownloadFailed))
        advance(LabelTiming.TAP_TO_MILLIS)
        assertFalse(presence.labelVisible())
        presence.keyboardOpened(true)
        assertTrue(presence.labelVisible())
        presence.stateChanged(BubbleState.Idle)
        assertFalse(presence.labelVisible())
    }

    @Test
    fun reemittedSameStateDoesNotExtendALabel() {
        presence.stateChanged(BubbleState.NothingHeard)
        advance(2_000)
        presence.stateChanged(BubbleState.NothingHeard)
        advance(400)
        assertFalse(presence.labelVisible())
        assertEquals(Presence.Hidden, presence.presence())
    }
}
