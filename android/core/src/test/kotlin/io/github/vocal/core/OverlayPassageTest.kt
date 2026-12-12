package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class OverlayPassageTest {
    private val passage = OverlayPassage()

    @Test
    fun startsGoneAndTakesNoTaps() {
        assertEquals(OverlayStage.Gone, passage.stage)
        assertFalse(passage.present)
        assertFalse(passage.takesTaps)
    }

    @Test
    fun entersThenSettlesShown() {
        passage.enter()
        assertEquals(OverlayStage.Entering, passage.stage)
        assertTrue(passage.present)
        assertTrue(passage.takesTaps)
        passage.entered()
        assertEquals(OverlayStage.Shown, passage.stage)
        assertTrue(passage.takesTaps)
    }

    @Test
    fun aTapIsIgnoredWhileLeaving() {
        passage.enter()
        passage.entered()
        passage.leave()
        assertEquals(OverlayStage.Leaving, passage.stage)
        assertFalse(passage.present)
        assertFalse(passage.takesTaps)
    }

    @Test
    fun theWindowIsRemovedOnlyAfterTheExitCompletes() {
        passage.enter()
        passage.entered()
        passage.leave()
        assertEquals(OverlayStage.Leaving, passage.stage)
        assertTrue(passage.left())
        assertEquals(OverlayStage.Gone, passage.stage)
    }

    @Test
    fun leavingThenShownReversesWithoutRemoval() {
        passage.enter()
        passage.entered()
        passage.leave()
        passage.enter()
        assertEquals(OverlayStage.Entering, passage.stage)
        assertTrue(passage.takesTaps)
        assertFalse(passage.left())
        assertEquals(OverlayStage.Entering, passage.stage)
    }

    @Test
    fun aLateEnterCompletionDoesNotCancelALeaveThatBeganDuringTheEnter() {
        passage.enter()
        passage.leave()
        assertEquals(OverlayStage.Leaving, passage.stage)
        passage.entered()
        assertEquals(OverlayStage.Leaving, passage.stage)
        assertTrue(passage.left())
        assertEquals(OverlayStage.Gone, passage.stage)
    }

    @Test
    fun enteredIsIgnoredWhenGone() {
        passage.entered()
        assertEquals(OverlayStage.Gone, passage.stage)
    }

    @Test
    fun enteredIsIgnoredWhenAlreadyShown() {
        passage.enter()
        passage.entered()
        passage.entered()
        assertEquals(OverlayStage.Shown, passage.stage)
    }

    @Test
    fun anExitCompletionWhileEnteringOrShownRemovesNothing() {
        passage.enter()
        assertFalse(passage.left())
        assertEquals(OverlayStage.Entering, passage.stage)
        passage.entered()
        assertFalse(passage.left())
        assertEquals(OverlayStage.Shown, passage.stage)
    }

    @Test
    fun aForcedRemovalEndsAShownWindow() {
        passage.enter()
        passage.entered()
        passage.removed()
        assertEquals(OverlayStage.Gone, passage.stage)
        assertFalse(passage.present)
    }

    @Test
    fun enteringAgainWhileShownChangesNothing() {
        passage.enter()
        passage.entered()
        passage.enter()
        assertEquals(OverlayStage.Shown, passage.stage)
    }

    @Test
    fun leavingWhenGoneChangesNothing() {
        passage.leave()
        assertEquals(OverlayStage.Gone, passage.stage)
        assertFalse(passage.left())
    }

    @Test
    fun aForcedRemovalEndsAnyStage() {
        passage.enter()
        passage.leave()
        passage.removed()
        assertEquals(OverlayStage.Gone, passage.stage)
        assertFalse(passage.left())
    }
}
