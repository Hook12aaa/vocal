package io.github.vocal.audio

import io.github.vocal.core.InputMic
import io.github.vocal.core.MicOption
import io.github.vocal.prefs.MapStrings
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class MicPreferenceTest {
    private val strings = MapStrings()
    private val buds = InputMic("7:AA:BB", "Galaxy Buds3 Pro")

    @Test
    fun choosingAnExternalMicStoresItsKey() {
        MicPreference(strings).choose(MicOption.External(buds))
        assertEquals("7:AA:BB", strings["mic_choice"])
    }

    @Test
    fun aStoredChoiceReadsBackAfterARestart() {
        strings["mic_choice"] = "22:usb"
        assertEquals("22:usb", MicPreference(strings).chosenKey)
    }

    @Test
    fun choosingPhoneMicForgetsTheExternalOne() {
        val preference = MicPreference(strings)
        preference.choose(MicOption.External(buds))
        preference.choose(MicOption.Phone)
        assertNull(preference.chosenKey)
        assertEquals(0, strings.size)
    }
}
