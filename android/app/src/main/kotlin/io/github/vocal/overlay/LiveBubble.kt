package io.github.vocal.overlay

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.graphics.GraphicsLayerScope
import androidx.compose.ui.unit.dp
import io.github.vocal.core.BubbleState
import io.github.vocal.core.ReelMotion
import io.github.vocal.ui.bubble.Bubble
import io.github.vocal.ui.bubble.BubbleLook
import io.github.vocal.ui.motion.Entrance
import io.github.vocal.ui.motion.EntranceMotion
import kotlin.math.PI
import kotlinx.coroutines.flow.StateFlow

private const val NANOS_PER_SECOND = 1e9
private const val SILENT = 0f

@Composable
internal fun LiveBubble(
    shown: BubbleShown,
    present: Boolean,
    downloadFraction: StateFlow<Float?>,
    reel: ReelMotion,
    sizeDp: Int,
    onEntered: () -> Unit,
    onLeft: () -> Unit,
    onTap: () -> Unit,
) {
    val fraction by downloadFraction.collectAsState()
    val state = shown.state
    val level = when (state) {
        is BubbleState.Listening -> state.level
        is BubbleState.Noticed -> state.level
        else -> null
    }
    val heard by rememberUpdatedState(level)
    var reelAngle by remember { mutableFloatStateOf(reel.degrees()) }
    val turning = level != null && !shown.reduceMotion
    LaunchedEffect(turning) {
        if (!turning) return@LaunchedEffect
        var previous = withFrameNanos { it }
        while (true) {
            val now = withFrameNanos { it }
            val current = heard ?: break
            reel.advance(current.toDouble(), (now - previous) / NANOS_PER_SECOND)
            previous = now
            reelAngle = reel.degrees()
        }
    }
    val edgeRight = shown.edgeRight
    val reelCentre: GraphicsLayerScope.() -> Float = {
        val halfReel = sizeDp.dp.toPx() / 2
        if (edgeRight) size.width - halfReel else halfReel
    }
    Entrance(present, shown.reduceMotion, EntranceMotion.reel, reelCentre, onEntered, onLeft) {
        val look = BubbleLook(
            state,
            reelAngle,
            level ?: SILENT,
            fraction,
            shown.reduceMotion,
            edgeRight,
            shown.labelVisible,
        )
        Bubble(look, sizeDp, onTap)
    }
}

private fun ReelMotion.degrees(): Float = Math.toDegrees(angle % (2 * PI)).toFloat()
