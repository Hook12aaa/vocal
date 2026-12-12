package io.github.vocal.prefs

import io.github.vocal.core.BubblePlacement
import io.github.vocal.core.ScreenShape
import io.github.vocal.core.Spot
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test

class StoredSpotTest {
    private val strings = MapStrings()
    private val placement = BubblePlacement(
        load = { shape -> StoredSpot.read(strings, shape) },
        save = { shape, spot -> StoredSpot.write(strings, shape, spot) },
    )

    @Test
    fun noSpotIsReadUntilOneIsWritten() {
        assertNull(StoredSpot.read(strings, "360x380"))
        assertEquals(0, strings.size)
    }

    @Test
    fun aStoredSpotIsReadFromItsString() {
        strings["spot_360x380"] = "true:0.62"
        assertEquals(Spot(edgeRight = true, yFraction = 0.62f), StoredSpot.read(strings, "360x380"))
    }

    @Test
    fun aWrittenSpotIsRead() {
        StoredSpot.write(strings, "360x380", Spot(edgeRight = false, yFraction = 0.25f))
        assertEquals(Spot(edgeRight = false, yFraction = 0.25f), StoredSpot.read(strings, "360x380"))
    }

    @Test
    fun aWrittenSpotKeepsItsStringForm() {
        StoredSpot.write(strings, "360x380", Spot(edgeRight = false, yFraction = 0.25f))
        assertEquals("false:0.25", strings["spot_360x380"])
    }

    @Test
    fun damagedSpotFailsLoudly() {
        strings["spot_360x380"] = "left"
        assertThrows(IllegalArgumentException::class.java) { placement.spot(ScreenShape(360, 380)) }
    }
}
