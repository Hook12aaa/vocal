package io.github.vocal.ui.parts

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

object Glyphs {
    @Composable
    fun Cassette(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val u = this.size.width / 24f
            val stroke = Stroke(2f * u)
            drawRoundRect(color, Offset(2f * u, 4f * u), Size(20f * u, 16f * u), CornerRadius(3f * u), style = stroke)
            drawCircle(color, 2.6f * u, Offset(8.5f * u, 10.5f * u), style = stroke)
            drawCircle(color, 2.6f * u, Offset(15.5f * u, 10.5f * u), style = stroke)
            val window = Path().apply {
                moveTo(6.5f * u, 20f * u)
                lineTo(8f * u, 16f * u)
                lineTo(16f * u, 16f * u)
                lineTo(17.5f * u, 20f * u)
            }
            drawPath(window, color, style = Stroke(2f * u, join = StrokeJoin.Round))
        }
    }

    @Composable
    fun Tick(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val u = this.size.width / 16f
            val tick = Path().apply {
                moveTo(3f * u, 8.5f * u)
                lineTo(6.5f * u, 12f * u)
                lineTo(13f * u, 4.5f * u)
            }
            drawPath(tick, color, style = Stroke(2.4f * u, cap = StrokeCap.Square, join = StrokeJoin.Miter))
        }
    }

    @Composable
    fun OpenRing(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val stroke = 2.dp.toPx()
            drawCircle(color, this.size.width / 2f - stroke / 2f, style = Stroke(stroke))
        }
    }

    @Composable
    fun PendingRing(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val stroke = 2.dp.toPx()
            val dashes = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 3.dp.toPx()))
            drawCircle(color, this.size.width / 2f - stroke / 2f, style = Stroke(stroke, pathEffect = dashes))
        }
    }

    @Composable
    fun Arrow(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val u = this.size.width / 16f
            drawLine(color, Offset(2f * u, 8f * u), Offset(13f * u, 8f * u), 2f * u)
            val head = Path().apply {
                moveTo(9f * u, 4f * u)
                lineTo(13.5f * u, 8f * u)
                lineTo(9f * u, 12f * u)
            }
            drawPath(head, color, style = Stroke(2f * u, join = StrokeJoin.Miter))
        }
    }

    @Composable
    fun Kebab(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val u = this.size.width / 16f
            listOf(3f, 8f, 13f).forEach { y -> drawCircle(color, 1.6f * u, Offset(8f * u, y * u)) }
        }
    }

    @Composable
    fun Cross(color: Color, size: Dp) {
        Canvas(Modifier.size(size)) {
            val u = this.size.width / 16f
            drawLine(color, Offset(4f * u, 4f * u), Offset(12f * u, 12f * u), 2f * u, cap = StrokeCap.Square)
            drawLine(color, Offset(12f * u, 4f * u), Offset(4f * u, 12f * u), 2f * u, cap = StrokeCap.Square)
        }
    }
}
