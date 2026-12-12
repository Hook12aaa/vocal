package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals

class RecorderOutcomeTest {
    @Test
    fun eachOutcomeNamesItsJam() {
        assertEquals(Jam.StorageFull, RecorderOutcome.StorageFull.jam)
        assertEquals(Jam.MicAccessOff, RecorderOutcome.StartFailed(Jam.MicAccessOff).jam)
        assertEquals(Jam.MicBusy, RecorderOutcome.StopFailed.jam)
    }
}
