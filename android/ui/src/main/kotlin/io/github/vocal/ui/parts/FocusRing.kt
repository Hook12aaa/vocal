package io.github.vocal.ui.parts

import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink

internal fun Modifier.focusRing(focused: Boolean, outset: Dp, corner: Dp): Modifier =
    drawWithContent {
        drawContent()
        if (focused) {
            val stroke = 2.dp.toPx()
            val reach = outset.toPx() + stroke / 2f
            drawRoundRect(
                color = Ink.ink,
                topLeft = Offset(-reach, -reach),
                size = Size(size.width + reach * 2f, size.height + reach * 2f),
                cornerRadius = CornerRadius(corner.toPx() + outset.toPx().coerceAtLeast(0f)),
                style = Stroke(stroke),
            )
        }
    }
