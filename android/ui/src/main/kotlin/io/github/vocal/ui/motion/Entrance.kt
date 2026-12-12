package io.github.vocal.ui.motion

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.GraphicsLayerScope
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch

private const val ENTER_MILLIS = 220
private const val LEAVE_MILLIS = 150
private const val REST_SCALE = 1f
private const val CENTRE = 0.5f
private val emphasizedDecelerate = CubicBezierEasing(0.05f, 0.7f, 0.1f, 1f)
private val accelerate = CubicBezierEasing(0.3f, 0f, 1f, 1f)

@Composable
fun Entrance(
    present: Boolean,
    reduceMotion: Boolean,
    motion: EntranceMotion,
    pivotX: GraphicsLayerScope.() -> Float,
    onEntered: () -> Unit,
    onLeft: () -> Unit,
    content: @Composable () -> Unit,
) {
    val alpha = remember { Animatable(0f) }
    val scale = remember { Animatable(motion.enterScale) }
    val drop = remember { Animatable(motion.rise.value) }
    val entered by rememberUpdatedState(onEntered)
    val left by rememberUpdatedState(onLeft)
    LaunchedEffect(present, reduceMotion) {
        if (reduceMotion) {
            scale.snapTo(REST_SCALE)
            drop.snapTo(0f)
        }
        if (present) {
            val spec = tween<Float>(ENTER_MILLIS, easing = emphasizedDecelerate)
            coroutineScope {
                launch { scale.animateTo(REST_SCALE, spec) }
                launch { drop.animateTo(0f, spec) }
                alpha.animateTo(1f, spec)
            }
            entered()
        } else {
            val spec = tween<Float>(LEAVE_MILLIS, easing = accelerate)
            coroutineScope {
                launch { scale.animateTo(if (reduceMotion) REST_SCALE else motion.leaveScale, spec) }
                launch { drop.animateTo(0f, spec) }
                alpha.animateTo(0f, spec)
            }
            left()
        }
    }
    Box(
        Modifier.graphicsLayer {
            this.alpha = alpha.value
            scaleX = scale.value
            scaleY = scale.value
            translationY = drop.value * density
            transformOrigin = TransformOrigin(pivotX() / size.width, CENTRE)
        },
    ) {
        content()
    }
}
