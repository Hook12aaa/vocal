package io.github.vocal.overlay

import io.github.vocal.core.Spot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

internal object BubbleFrame {
    const val BUBBLE_DP = 64
    const val RISE_ROOM_DP = 4
    private const val EDGE_MARGIN_DP = 8

    fun place(
        screenHeight: Int,
        bars: ScreenEdges,
        keyboardTop: Int?,
        spot: Spot,
        density: Float,
        dragX: Float,
        dragY: Float,
    ): BubblePlace {
        val sizePx = px(BUBBLE_DP, density)
        val marginPx = px(EDGE_MARGIN_DP, density)
        val clearOfBars = screenHeight - bars.bottom - sizePx
        val lowestTop = keyboardTop?.let { min(it - sizePx - marginPx, clearOfBars) } ?: clearOfBars
        val restingY = (spot.yFraction * screenHeight - sizePx / 2f).roundToInt()
        val sideInset = if (spot.edgeRight) bars.right else bars.left
        val x = sideInset + marginPx + (if (spot.edgeRight) -dragX else dragX).roundToInt()
        val y = min(max(restingY + dragY.roundToInt(), bars.top), lowestTop)
        return BubblePlace(spot.edgeRight, x, y)
    }

    fun dropCentreDp(
        screenWidth: Int,
        place: BubblePlace,
        frameWidth: Int,
        frameHeight: Int,
        density: Float,
    ): Pair<Float, Float> {
        val anchorPx = min(frameWidth, px(BUBBLE_DP, density))
        val fromEdgePx = place.x + anchorPx / 2f
        val centreX = if (place.edgeRight) screenWidth - fromEdgePx else fromEdgePx
        val reelRowPx = frameHeight - px(RISE_ROOM_DP, density)
        val centreY = place.y + reelRowPx / 2f
        return centreX / density to centreY / density
    }

    fun px(dp: Int, density: Float): Int = (dp * density).roundToInt()
}
