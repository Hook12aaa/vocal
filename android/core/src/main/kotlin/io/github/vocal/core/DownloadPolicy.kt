package io.github.vocal.core

object DownloadPolicy {
    fun decide(network: Network, mobileData: MobileData): DownloadDecision = when (network) {
        Network.WiFi -> DownloadDecision.Go
        Network.None -> DownloadDecision.Wait
        Network.Metered -> when (mobileData) {
            MobileData.Unanswered -> DownloadDecision.Ask
            MobileData.Allowed -> DownloadDecision.Go
            MobileData.Refused -> DownloadDecision.Wait
        }
    }
}
