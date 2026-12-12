package io.github.vocal.setup

import io.github.vocal.core.Network
import org.junit.Assert.assertEquals
import org.junit.Test

class NetworkReadingTest {
    @Test
    fun validatedUnmeteredIsWifi() {
        assertEquals(Network.WiFi, NetworkReading.of(validated = true, unmetered = true))
    }

    @Test
    fun validatedMeteredIsMobileData() {
        assertEquals(Network.Metered, NetworkReading.of(validated = true, unmetered = false))
    }

    @Test
    fun aCaptivePortalWaits() {
        assertEquals(Network.None, NetworkReading.of(validated = false, unmetered = true))
        assertEquals(Network.None, NetworkReading.of(validated = false, unmetered = false))
    }
}
