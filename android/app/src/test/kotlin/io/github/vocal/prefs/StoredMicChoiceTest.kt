package io.github.vocal.prefs

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class StoredMicChoiceTest {
    private val strings = MapStrings()

    @Test
    fun noMicIsReadUntilOneIsChosen() {
        assertNull(StoredMicChoice.read(strings))
        assertEquals(0, strings.size)
    }

    @Test
    fun chosenMicSurvivesARestart() {
        StoredMicChoice.write(strings, "7:AA:BB")
        assertEquals("7:AA:BB", StoredMicChoice.read(strings))
    }

    @Test
    fun aChosenMicKeepsItsStringForm() {
        StoredMicChoice.write(strings, "7:AA:BB")
        assertEquals("7:AA:BB", strings["mic_choice"])
    }

    @Test
    fun choosingPhoneMicForgetsTheExternalOne() {
        StoredMicChoice.write(strings, "7:AA:BB")
        StoredMicChoice.write(strings, null)
        assertNull(StoredMicChoice.read(strings))
        assertEquals(0, strings.size)
    }

    @Test
    fun readsTheMicStoredUnderItsKey() {
        strings["mic_choice"] = "22:usb"
        assertEquals("22:usb", StoredMicChoice.read(strings))
    }
}
