package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals

class BubblePlacementTest {
    private val stored = mutableMapOf<String, Spot>()
    private val placement = BubblePlacement(load = { stored[it] }, save = { key, spot -> stored[key] = spot })

    private val phone = ScreenShape(412, 915)
    private val cover = ScreenShape(360, 380)

    @Test
    fun eachScreenShapeRemembersItsSpot() {
        assertEquals(Spot(edgeRight = true, yFraction = 0.62f), placement.spot(phone))
        placement.dropped(phone, 10f, 457.5f)
        placement.dropped(cover, 350f, 95f)
        assertEquals(Spot(edgeRight = false, yFraction = 0.5f), placement.spot(phone))
        assertEquals(Spot(edgeRight = true, yFraction = 0.25f), placement.spot(cover))
        assertEquals("412x915", phone.key)
        assertEquals("412x915", stored.keys.first())
    }

    @Test
    fun dropSnapsToNearerEdge() {
        placement.dropped(phone, 205f, 100f)
        assertEquals(false, placement.spot(phone).edgeRight)
        placement.dropped(phone, 206f, 100f)
        assertEquals(true, placement.spot(phone).edgeRight)
    }
}
