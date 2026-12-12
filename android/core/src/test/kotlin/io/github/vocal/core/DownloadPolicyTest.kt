package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals

class DownloadPolicyTest {
    @Test
    fun wifiAlwaysGoes() {
        assertEquals(DownloadDecision.Go, DownloadPolicy.decide(Network.WiFi, MobileData.Unanswered))
        assertEquals(DownloadDecision.Go, DownloadPolicy.decide(Network.WiFi, MobileData.Allowed))
        assertEquals(DownloadDecision.Go, DownloadPolicy.decide(Network.WiFi, MobileData.Refused))
    }

    @Test
    fun meteredAsksUntilAnswered() {
        assertEquals(DownloadDecision.Ask, DownloadPolicy.decide(Network.Metered, MobileData.Unanswered))
        assertEquals(DownloadDecision.Go, DownloadPolicy.decide(Network.Metered, MobileData.Allowed))
        assertEquals(DownloadDecision.Wait, DownloadPolicy.decide(Network.Metered, MobileData.Refused))
    }

    @Test
    fun noNetworkWaits() {
        assertEquals(DownloadDecision.Wait, DownloadPolicy.decide(Network.None, MobileData.Unanswered))
        assertEquals(DownloadDecision.Wait, DownloadPolicy.decide(Network.None, MobileData.Allowed))
        assertEquals(DownloadDecision.Wait, DownloadPolicy.decide(Network.None, MobileData.Refused))
    }
}
