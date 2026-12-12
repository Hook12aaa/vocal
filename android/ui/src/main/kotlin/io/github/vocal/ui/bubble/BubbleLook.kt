package io.github.vocal.ui.bubble

import androidx.compose.ui.graphics.Color
import io.github.vocal.core.BubbleCopy
import io.github.vocal.core.BubbleState
import io.github.vocal.ui.theme.Ink

data class BubbleLook(
    val state: BubbleState,
    val reelAngle: Float,
    val level: Float,
    val downloadFraction: Float?,
    val reduceMotion: Boolean,
    val edgeRight: Boolean,
    val labelVisible: Boolean,
) {
    internal val label: String?
        get() = if (labelVisible) BubbleCopy.label(state, downloadFraction) else null

    internal val spokenLabel: String
        get() = BubbleCopy.spokenLabel(state, downloadFraction)

    internal fun layers(readingPhase: Float): ReelLayers =
        ReelLayers(
            angle = if (reduceMotion) 0f else reelAngle,
            glow = glow(),
            ring = if (state is BubbleState.Reading) ReadingRing(readingPhase, pulsing = reduceMotion) else null,
        )

    private fun glow(): Color =
        when (state) {
            BubbleState.Idle, is BubbleState.Starting, is BubbleState.Landed, BubbleState.NothingHeard -> Color.Transparent
            is BubbleState.Listening -> Ink.rec.copy(alpha = level)
            is BubbleState.Noticed -> if (state.level == null) Color.Transparent else Ink.rec.copy(alpha = level)
            is BubbleState.Reading -> Ink.read
            is BubbleState.Jammed -> Ink.jam
        }
}
