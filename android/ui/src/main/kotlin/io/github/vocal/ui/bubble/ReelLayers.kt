package io.github.vocal.ui.bubble

import androidx.compose.ui.graphics.Color

internal data class ReelLayers(val angle: Float, val glow: Color, val ring: ReadingRing?) {
    companion object {
        val still = ReelLayers(0f, Color.Transparent, null)
    }
}
