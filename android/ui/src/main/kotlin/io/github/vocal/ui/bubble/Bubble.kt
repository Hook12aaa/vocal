package io.github.vocal.ui.bubble

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.unit.dp
import io.github.vocal.core.BubbleState
import io.github.vocal.ui.parts.LabelTape
import io.github.vocal.ui.theme.Space

private const val READING_TURN_MILLIS = 1_200

@Composable
fun Bubble(look: BubbleLook, sizeDp: Int, onTap: () -> Unit, modifier: Modifier = Modifier) {
    val readingPhase = if (look.state is BubbleState.Reading) readingPhase() else 0f
    Bubble(look, sizeDp, readingPhase, onTap, modifier)
}

@Composable
internal fun Bubble(look: BubbleLook, sizeDp: Int, readingPhase: Float, onTap: () -> Unit, modifier: Modifier = Modifier) {
    val size = sizeDp.dp
    val layers = look.layers(readingPhase)
    Row(
        modifier.clickable(interactionSource = null, indication = null, onClick = onTap).clearAndSetSemantics {
            contentDescription = look.spokenLabel
            role = Role.Button
        },
        horizontalArrangement = Arrangement.spacedBy(Space.x1),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        val label = look.label
        if (label != null && look.edgeRight) LabelTape(label)
        ReelArt(size, layers)
        if (label != null && !look.edgeRight) LabelTape(label)
    }
}

@Composable
private fun readingPhase(): Float {
    val turn = rememberInfiniteTransition(label = "reading")
    val phase = turn.animateFloat(0f, 1f, infiniteRepeatable(tween(READING_TURN_MILLIS, easing = LinearEasing)), label = "readingPhase")
    return phase.value
}
