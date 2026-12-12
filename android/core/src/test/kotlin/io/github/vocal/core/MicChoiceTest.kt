package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class MicChoiceTest {
    private val headset = InputMic("7:AA:BB", "Headset")
    private val usb = InputMic("11:usb-1", "USB mic")

    @Test
    fun phoneIsAlwaysTheFirstOption() {
        assertEquals(
            listOf(MicOption.Phone, MicOption.External(headset), MicOption.External(usb)),
            MicChoice.options(listOf(headset, usb)),
        )
        assertEquals(listOf<MicOption>(MicOption.Phone), MicChoice.options(emptyList()))
    }

    @Test
    fun chosenConnectedResolves() {
        assertEquals(usb, MicChoice.resolve(usb.key, listOf(headset, usb)))
        assertEquals(MicOption.External(usb), MicChoice.chosen(usb.key, listOf(headset, usb)))
    }

    @Test
    fun chosenAbsentFallsBackToPhone() {
        assertNull(MicChoice.resolve(usb.key, listOf(headset)))
        assertEquals(MicOption.Phone, MicChoice.chosen(usb.key, listOf(headset)))
    }

    @Test
    fun noChoiceIsPhone() {
        assertNull(MicChoice.resolve(null, listOf(headset, usb)))
        assertEquals(MicOption.Phone, MicChoice.chosen(null, listOf(headset, usb)))
    }

    @Test
    fun aConnectedChosenMicRoutesChosen() {
        assertEquals(MicRoute.Chosen, MicChoice.route(usb.key, usb))
    }

    @Test
    fun anAbsentChosenMicRoutesPhoneBecauseChosenAbsent() {
        assertEquals(MicRoute.PhoneBecauseChosenAbsent, MicChoice.route(usb.key, null))
    }

    @Test
    fun noChoiceRoutesPhone() {
        assertEquals(MicRoute.Phone, MicChoice.route(null, null))
    }
}
