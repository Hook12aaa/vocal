package io.github.vocal.core

import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals

class ReelTapTest {
    private val take = TakeId(UUID.randomUUID())

    @Test
    fun anUntypedLandingOpensRecent() {
        assertEquals(ReelTapAction.OpenRecent, ReelTap.route(BubbleState.Landed(3, typed = false)))
    }

    @Test
    fun aTypedLandingToggles() {
        assertEquals(ReelTapAction.Toggle, ReelTap.route(BubbleState.Landed(3, typed = true)))
    }

    @Test
    fun setupJamsOpenSetup() {
        for (jam in listOf(Jam.MicAccessOff, Jam.ModelMissing, Jam.DownloadFailed)) {
            assertEquals(ReelTapAction.OpenSetup, ReelTap.route(BubbleState.Jammed(jam)), "$jam")
        }
    }

    @Test
    fun storageFullOpensStorage() {
        assertEquals(ReelTapAction.OpenStorage, ReelTap.route(BubbleState.Jammed(Jam.StorageFull)))
    }

    @Test
    fun retryableJamsToggle() {
        for (jam in listOf(Jam.TranscriptionFailed, Jam.MicBusy)) {
            assertEquals(ReelTapAction.Toggle, ReelTap.route(BubbleState.Jammed(jam)), "$jam")
        }
    }

    @Test
    fun everyStateWithoutAJamToggles() {
        val unjammed =
            listOf(
                BubbleState.Idle,
                BubbleState.Starting(take),
                BubbleState.Listening(0.5f, take),
                BubbleState.Reading(take),
                BubbleState.Reading(null),
                BubbleState.NothingHeard,
            ) + Notice.entries.map { BubbleState.Noticed(it, 0.3f, take) }
        for (state in unjammed) {
            assertEquals(ReelTapAction.Toggle, ReelTap.route(state), "$state")
        }
    }
}
