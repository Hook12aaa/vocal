package io.github.vocal.core

import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull

class BubbleCopyTest {
    private val take = TakeId(UUID.randomUUID())

    private val everyState: List<BubbleState> =
        listOf(
            BubbleState.Idle,
            BubbleState.Starting(take),
            BubbleState.Listening(0.5f, take),
            BubbleState.Reading(take),
            BubbleState.Reading(null),
            BubbleState.Landed(24, true),
            BubbleState.Landed(1, true),
            BubbleState.Landed(5, false),
            BubbleState.NothingHeard,
        ) +
            Jam.entries.map { BubbleState.Jammed(it) } +
            Notice.entries.map { BubbleState.Noticed(it, 0.3f, take) }

    @Test
    fun labelForEveryState() {
        assertEquals("24 words typed", BubbleCopy.label(BubbleState.Landed(24, true), null))
        assertEquals("1 word typed", BubbleCopy.label(BubbleState.Landed(1, true), null))
        assertEquals("Didn't type — tap to get it back", BubbleCopy.label(BubbleState.Landed(5, false), null))
        assertEquals("Getting ready… 40%", BubbleCopy.label(BubbleState.Jammed(Jam.ModelMissing), 0.4f))
        assertEquals("Setting up — tap to finish", BubbleCopy.label(BubbleState.Jammed(Jam.ModelMissing), null))
        assertEquals("Couldn't download — tap to try again", BubbleCopy.label(BubbleState.Jammed(Jam.DownloadFailed), null))
        assertEquals("Phone storage is full — free up space", BubbleCopy.label(BubbleState.Jammed(Jam.StorageFull), null))
        assertEquals("Vocal can't hear you — tap to fix", BubbleCopy.label(BubbleState.Jammed(Jam.MicAccessOff), null))
        assertEquals("Couldn't hear that — tap to try again", BubbleCopy.label(BubbleState.Jammed(Jam.TranscriptionFailed), null))
        assertEquals("Mic is busy — tap to try again", BubbleCopy.label(BubbleState.Jammed(Jam.MicBusy), null))
        assertEquals("Didn't catch anything", BubbleCopy.label(BubbleState.NothingHeard, null))
        assertEquals("Using phone mic", BubbleCopy.label(BubbleState.Noticed(Notice.UsingPhoneMic, null, take), null))
        assertEquals("Switched to phone mic", BubbleCopy.label(BubbleState.Noticed(Notice.SwitchedToPhoneMic, null, take), null))
        assertNull(BubbleCopy.label(BubbleState.Idle, null))
        assertNull(BubbleCopy.label(BubbleState.Starting(take), null))
        assertNull(BubbleCopy.label(BubbleState.Listening(0.2f, take), null))
        assertNull(BubbleCopy.label(BubbleState.Reading(take), null))
    }

    @Test
    fun gettingReadyFloors() {
        assertEquals("Getting ready… 99%", BubbleCopy.gettingReady(0.999f))
    }

    @Test
    fun noJargonAnywhere() {
        val jargon = Regex("JAM|SIDE|TAKE", RegexOption.IGNORE_CASE)
        for (state in everyState) {
            for (fraction in listOf(null, 0.4f)) {
                val texts = listOfNotNull(BubbleCopy.label(state, fraction), BubbleCopy.spokenLabel(state, fraction))
                for (text in texts) assertFalse(jargon.containsMatchIn(text), "$state -> $text")
            }
        }
    }

    @Test
    fun spokenLabels() {
        assertEquals("Vocal — tap to start dictating", BubbleCopy.spokenLabel(BubbleState.Idle, null))
        assertEquals("Recording — tap to stop", BubbleCopy.spokenLabel(BubbleState.Starting(take), null))
        assertEquals("Recording — tap to stop", BubbleCopy.spokenLabel(BubbleState.Listening(0.5f, take), null))
        assertEquals(
            "Switched to phone mic. Recording — tap to stop",
            BubbleCopy.spokenLabel(BubbleState.Noticed(Notice.SwitchedToPhoneMic, null, take), null),
        )
        assertEquals("Writing out what you said", BubbleCopy.spokenLabel(BubbleState.Reading(take), null))
        val speakingTheLabel =
            listOf(BubbleState.Landed(3, true), BubbleState.Landed(3, false), BubbleState.NothingHeard) +
                Jam.entries.map { BubbleState.Jammed(it) }
        for (state in speakingTheLabel) {
            assertEquals(BubbleCopy.label(state, 0.4f), BubbleCopy.spokenLabel(state, 0.4f), "$state")
        }
    }

    @Test
    fun tapToCopyMatchesAsksForTap() {
        val states = Jam.entries.map { BubbleState.Jammed(it) } + listOf(BubbleState.Landed(5, false), BubbleState.Landed(5, true))
        for (state in states) {
            assertEquals(state.asksForTap, "tap to" in BubbleCopy.label(state, null)!!, "$state")
        }
    }

    @Test
    fun untypedLandingSaysTapToGetItBack() {
        assertEquals("Didn't type — tap to get it back", BubbleCopy.label(BubbleState.Landed(5, false), null))
    }
}
