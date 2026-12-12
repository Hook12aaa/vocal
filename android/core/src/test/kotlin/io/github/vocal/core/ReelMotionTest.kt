package io.github.vocal.core

import kotlin.math.PI
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class ReelMotionTest {
    private val sideCapacity = PI * (ReelMotion.FULL * ReelMotion.FULL - ReelMotion.HUB * ReelMotion.HUB) / ReelMotion.THICKNESS

    @Test
    fun stillWhenSilent() {
        val reel = ReelMotion()
        reel.advance(0.0, 1.0)
        assertEquals(0.0, reel.angle)
        assertEquals(ReelMotion.HUB, reel.packRadius)
    }

    @Test
    fun turnsFasterWithLevel() {
        val quiet = ReelMotion()
        val loud = ReelMotion()
        quiet.advance(0.25, 0.1)
        loud.advance(0.75, 0.1)
        assertTrue(loud.angle > quiet.angle * 2.9)
        assertTrue(quiet.angle > 0.0)
    }

    @Test
    fun packGrowsByArea() {
        val reel = ReelMotion()
        val wound = PI * (8.0 * 8.0 - 4.0 * 4.0) / ReelMotion.THICKNESS
        reel.advance(1.0, wound / ReelMotion.SPEED)
        assertEquals(8.0, reel.packRadius, 1e-9)
    }

    @Test
    fun wrapsWhenFull() {
        val reel = ReelMotion()
        reel.advance(1.0, sideCapacity / ReelMotion.SPEED * 1.01)
        assertEquals(ReelMotion.HUB, reel.packRadius, 1e-9)
    }
}
