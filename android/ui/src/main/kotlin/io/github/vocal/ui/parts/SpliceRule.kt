package io.github.vocal.ui.parts

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space

@Composable
fun SpliceRule(modifier: Modifier = Modifier) {
    Canvas(modifier.fillMaxWidth().height(Space.x2)) {
        val u = 1.dp.toPx()
        val y = size.height / 2f
        val dashes = PathEffect.dashPathEffect(floatArrayOf(4f * u, 3f * u))
        val cuts = listOf(Space.x2.toPx(), size.width - Space.x2.toPx() - 9f * u)
        val runs = listOf(0f to cuts[0] - 3f * u, cuts[0] + 12f * u to cuts[1] - 3f * u, cuts[1] + 12f * u to size.width)
        runs.forEach { (start, end) -> drawLine(Ink.rule, Offset(start, y), Offset(end, y), u, pathEffect = dashes) }
        cuts.forEach { x ->
            drawLine(Ink.ink, Offset(x, y + 5f * u), Offset(x + 5f * u, y - 5f * u), 1.5f * u)
            drawLine(Ink.ink, Offset(x + 4f * u, y + 5f * u), Offset(x + 9f * u, y - 5f * u), 1.5f * u)
        }
    }
}
