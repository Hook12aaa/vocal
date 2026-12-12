package io.github.vocal.overlay

import io.github.vocal.core.Spot
import org.junit.Assert.assertEquals
import org.junit.Test

class BubbleFrameTest {
    private val screenWidth = 1080
    private val screenHeight = 2400
    private val density = 2.75f
    private val bars = ScreenEdges(0, 80, 0, 60)

    private fun place(
        spot: Spot,
        bars: ScreenEdges = this.bars,
        keyboardTop: Int? = null,
        dragX: Float = 0f,
        dragY: Float = 0f,
    ): BubblePlace = BubbleFrame.place(screenHeight, bars, keyboardTop, spot, density, dragX, dragY)

    @Test
    fun restsAtTheSpotHeight() {
        assertEquals(BubblePlace(true, 22, 1112), place(Spot(true, 0.5f)))
    }

    @Test
    fun staysAboveTheKeyboard() {
        assertEquals(1302, place(Spot(true, 0.9f), keyboardTop = 1500).y)
    }

    @Test
    fun staysAboveTheBottomBarWithNoKeyboard() {
        assertEquals(2164, place(Spot(true, 0.5f), dragY = 5000f).y)
    }

    @Test
    fun staysAboveTheBottomBarWhenTheKeyboardSitsLower() {
        assertEquals(2164, place(Spot(true, 0.5f), keyboardTop = 2380, dragY = 5000f).y)
    }

    @Test
    fun staysBelowTheStatusBar() {
        assertEquals(80, place(Spot(true, 0.5f), dragY = -5000f).y)
    }

    @Test
    fun aLeftSpotInsetsFromTheLeftBar() {
        assertEquals(62, place(Spot(false, 0.5f), bars = ScreenEdges(40, 80, 0, 60)).x)
    }

    @Test
    fun dragFollowsTheFingerOnEitherEdge() {
        assertEquals(BubblePlace(true, 122, 1162), place(Spot(true, 0.5f), dragX = -100f, dragY = 50f))
        assertEquals(BubblePlace(false, 122, 1162), place(Spot(false, 0.5f), dragX = 100f, dragY = 50f))
    }

    @Test
    fun dropCentreMeasuresFromTheRightEdge() {
        val (x, y) = BubbleFrame.dropCentreDp(screenWidth, BubblePlace(true, 22, 1112), 600, 187, density)

        assertEquals(970 / density, x, 0.001f)
        assertEquals(1200 / density, y, 0.001f)
    }

    @Test
    fun dropCentreMeasuresFromTheLeftEdge() {
        val (x, y) = BubbleFrame.dropCentreDp(screenWidth, BubblePlace(false, 22, 1112), 600, 187, density)

        assertEquals(110 / density, x, 0.001f)
        assertEquals(1200 / density, y, 0.001f)
    }
}
