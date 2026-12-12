package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class SetupProgressTest {
    @Test
    fun nextIsFirstUndone() {
        assertEquals(SetupStep.Microphone, SetupProgress(false, false, false).next)
        assertEquals(SetupStep.Microphone, SetupProgress(false, true, true).next)
        assertEquals(SetupStep.TurnOn, SetupProgress(true, false, false).next)
        assertEquals(SetupStep.TurnOn, SetupProgress(true, false, true).next)
        assertEquals(SetupStep.KeepAwake, SetupProgress(true, true, false).next)
    }

    @Test
    fun doneNeedsAllThree() {
        assertTrue(SetupProgress(true, true, true).done)
        assertNull(SetupProgress(true, true, true).next)
        assertFalse(SetupProgress(true, true, false).done)
        assertFalse(SetupProgress(true, false, true).done)
        assertFalse(SetupProgress(false, true, true).done)
    }
}
