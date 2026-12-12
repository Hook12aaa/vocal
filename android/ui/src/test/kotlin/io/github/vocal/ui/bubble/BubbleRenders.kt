package io.github.vocal.ui.bubble

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import app.cash.paparazzi.Paparazzi
import io.github.vocal.core.BubbleState
import io.github.vocal.core.Jam
import io.github.vocal.core.Notice
import io.github.vocal.core.TakeId
import io.github.vocal.ui.Devices
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space
import org.junit.Rule
import org.junit.Test
import java.util.UUID

class BubbleRenders {
    @get:Rule
    val paparazzi = Paparazzi(deviceConfig = Devices.bubbleStage, useDeviceResolution = true)

    private val take = TakeId(UUID.fromString("00000000-0000-0000-0000-000000000013"))
    private val bubble = 64
    private val coverBubble = 56
    private val readingPhase = 0.15f

    private fun look(
        state: BubbleState,
        reelAngle: Float = 0f,
        level: Float = 0f,
        downloadFraction: Float? = null,
        reduceMotion: Boolean = false,
        edgeRight: Boolean = true,
    ) = BubbleLook(state, reelAngle, level, downloadFraction, reduceMotion, edgeRight, labelVisible = true)

    @Test
    fun idle() = stage(look(BubbleState.Idle))

    @Test
    fun starting() = stage(look(BubbleState.Starting(take), reelAngle = 40f))

    @Test
    fun recording() = stage(look(BubbleState.Listening(0.7f, take), reelAngle = 40f, level = 0.7f))

    @Test
    fun reading() = stage(look(BubbleState.Reading(take), reelAngle = 40f))

    @Test
    fun typed24() = stage(look(BubbleState.Landed(24, typed = true), reelAngle = 40f))

    @Test
    fun copied() = stage(look(BubbleState.Landed(24, typed = false), reelAngle = 40f))

    @Test
    fun couldntHear() = stage(look(BubbleState.Jammed(Jam.TranscriptionFailed)))

    @Test
    fun gettingReady40() = stage(look(BubbleState.Jammed(Jam.ModelMissing), downloadFraction = 0.4f))

    @Test
    fun storageFull() = stage(look(BubbleState.Jammed(Jam.StorageFull), reelAngle = 40f))

    @Test
    fun usingPhoneMic() = stage(look(BubbleState.Noticed(Notice.UsingPhoneMic, 0.4f, take), reelAngle = 12f, level = 0.4f))

    @Test
    fun coverSize() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.flipCover)
        render(Ink.ink, look(BubbleState.Landed(24, typed = true)), coverBubble)
    }

    @Test
    fun reduceMotionReading() = stage(look(BubbleState.Reading(take), reelAngle = 40f, reduceMotion = true))

    private fun stage(look: BubbleLook) = render(Ink.paper, look, bubble)

    private fun render(backdrop: Color, look: BubbleLook, sizeDp: Int) = paparazzi.snapshot {
        Stage(backdrop, look, sizeDp)
    }

    @Composable
    private fun Stage(backdrop: Color, look: BubbleLook, sizeDp: Int) {
        Box(Modifier.fillMaxSize().background(backdrop)) {
            Bubble(
                look,
                sizeDp,
                readingPhase,
                onTap = {},
                modifier = Modifier.padding(horizontal = Space.gutter).align(if (look.edgeRight) Alignment.CenterEnd else Alignment.CenterStart),
            )
        }
    }
}
