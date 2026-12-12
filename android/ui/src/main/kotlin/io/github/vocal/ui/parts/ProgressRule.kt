package io.github.vocal.ui.parts

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space

@Composable
fun ProgressRule(fraction: Float, modifier: Modifier = Modifier) {
    require(fraction in 0f..1f) { "progress fraction $fraction is outside 0..1" }
    Canvas(
        modifier
            .fillMaxWidth()
            .height(Space.x2 - Space.half)
            .semantics { progressBarRangeInfo = ProgressBarRangeInfo(fraction, 0f..1f) },
    ) {
        val border = 1.5.dp.toPx()
        val corner = CornerRadius(Radius.tape.toPx())
        drawRoundRect(Ink.paper, cornerRadius = corner)
        val fill = (size.width - border * 2) * fraction
        if (fill > 0f) drawRect(Ink.oxide, Offset(border, border), Size(fill, size.height - border * 2))
        drawRoundRect(Ink.ink, Offset(border / 2, border / 2), Size(size.width - border, size.height - border), corner, style = Stroke(border))
    }
}
