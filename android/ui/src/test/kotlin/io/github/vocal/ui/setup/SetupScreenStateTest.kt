package io.github.vocal.ui.setup

import io.github.vocal.ui.SetupFixtures.micGranted
import org.junit.Assert.assertEquals
import org.junit.Test

class SetupScreenStateTest {
    private fun line(fraction: Float?, failed: Boolean, installed: Boolean) =
        SetupScreenState(micGranted, fraction, failed, askMobileData = false, modelInstalled = installed).downloadLine

    @Test
    fun downloadingShowsItsFraction() = assertEquals(DownloadLineContent.Progress(0.4f), line(0.4f, failed = false, installed = false))

    @Test
    fun noFractionYetIsWaiting() = assertEquals(DownloadLineContent.Waiting, line(null, failed = false, installed = false))

    @Test
    fun failedShowsFailed() = assertEquals(DownloadLineContent.Failed, line(0.4f, failed = true, installed = false))

    @Test
    fun installedShowsNothingEvenAfterAFailure() = assertEquals(DownloadLineContent.None, line(null, failed = true, installed = true))
}
