package io.github.vocal.ui.bubble

import androidx.compose.ui.graphics.Color
import io.github.vocal.core.BubbleState
import io.github.vocal.core.Jam
import io.github.vocal.core.Notice
import io.github.vocal.core.TakeId
import io.github.vocal.ui.theme.Ink
import org.junit.Assert.assertEquals
import org.junit.Test
import java.util.UUID

class BubbleLookTest {
    private val take = TakeId(UUID.fromString("00000000-0000-0000-0000-000000000013"))

    private fun look(state: BubbleState, level: Float = 0f, reduceMotion: Boolean = false) =
        BubbleLook(state, reelAngle = 40f, level = level, downloadFraction = null, reduceMotion = reduceMotion, edgeRight = true, labelVisible = true)

    @Test
    fun idleLampIsOffAndReelHoldsItsAngle() =
        assertEquals(ReelLayers(40f, Color.Transparent, null), look(BubbleState.Idle).layers(readingPhase = 0f))

    @Test
    fun startingLampIsOff() =
        assertEquals(Color.Transparent, look(BubbleState.Starting(take), level = 0.8f).layers(0f).glow)

    @Test
    fun listeningLampGlowsRecAtLevel() =
        assertEquals(Ink.rec.copy(alpha = 0.7f), look(BubbleState.Listening(0.7f, take), level = 0.7f).layers(0f).glow)

    @Test
    fun noticedWhileLiveGlowsRecAtLevel() =
        assertEquals(Ink.rec.copy(alpha = 0.4f), look(BubbleState.Noticed(Notice.UsingPhoneMic, 0.4f, take), level = 0.4f).layers(0f).glow)

    @Test
    fun noticedBeforeTheMicIsLiveLampIsOff() =
        assertEquals(Color.Transparent, look(BubbleState.Noticed(Notice.UsingPhoneMic, null, take), level = 0.4f).layers(0f).glow)

    @Test
    fun jammedLampIsJamAtFull() =
        assertEquals(Ink.jam, look(BubbleState.Jammed(Jam.StorageFull)).layers(0f).glow)

    @Test
    fun landedLampIsOff() =
        assertEquals(Color.Transparent, look(BubbleState.Landed(24, typed = true)).layers(0f).glow)

    @Test
    fun readingLampIsReadAndTheArcTravels() =
        assertEquals(ReelLayers(40f, Ink.read, ReadingRing(0.25f, pulsing = false)), look(BubbleState.Reading(take)).layers(readingPhase = 0.25f))

    @Test
    fun reduceMotionHoldsTheReelAndPulsesTheRing() =
        assertEquals(ReelLayers(0f, Ink.read, ReadingRing(0.25f, pulsing = true)), look(BubbleState.Reading(take), reduceMotion = true).layers(readingPhase = 0.25f))

    @Test
    fun reduceMotionStillFadesTheLamp() =
        assertEquals(ReelLayers(0f, Ink.rec.copy(alpha = 0.5f), null), look(BubbleState.Listening(0.5f, take), level = 0.5f, reduceMotion = true).layers(0f))
}
