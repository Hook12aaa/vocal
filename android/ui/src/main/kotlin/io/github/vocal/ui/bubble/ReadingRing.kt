package io.github.vocal.ui.bubble

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import io.github.vocal.ui.theme.Ink
import kotlin.math.PI
import kotlin.math.cos

internal data class ReadingRing(val phase: Float, val pulsing: Boolean) {
    fun draw(scope: DrawScope) = with(scope) {
        val radius = size.minDimension * RADIUS
        val stroke = Stroke(size.minDimension * WIDTH, cap = StrokeCap.Round)
        if (pulsing) {
            drawCircle(Ink.read.copy(alpha = pulse()), radius, center, style = stroke)
        } else {
            drawCircle(Ink.read.copy(alpha = TRACK), radius, center, style = stroke)
            drawArc(Ink.read, phase * FULL_TURN - QUARTER, QUARTER, false, center - Offset(radius, radius), Size(radius * 2f, radius * 2f), style = stroke)
        }
    }

    private fun pulse(): Float = DIMMEST + (1f - DIMMEST) * (0.5f - 0.5f * cos(2f * PI.toFloat() * phase))

    private companion object {
        const val RADIUS = 0.462f
        const val WIDTH = 0.045f
        const val TRACK = 0.18f
        const val DIMMEST = 0.4f
        const val FULL_TURN = 360f
        const val QUARTER = 90f
    }
}
