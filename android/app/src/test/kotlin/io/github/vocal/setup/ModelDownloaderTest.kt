package io.github.vocal.setup

import io.github.vocal.core.DownloadResult
import io.github.vocal.core.MobileData
import io.github.vocal.core.Network
import io.github.vocal.prefs.MapStrings
import io.github.vocal.prefs.StoredMobileData
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.withContext
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class ModelDownloaderTest {
    private class Run(val report: (Float) -> Unit) {
        val result = CompletableDeferred<DownloadResult>()
        var cancelled = false
    }

    private val strings = MapStrings()
    private val runs = mutableListOf<Run>()
    private var installedCalls = 0
    private var ignoresCancelWhileReading = false
    private var filesInstalled = false

    private val fetch: suspend ((Float) -> Unit) -> DownloadResult = { report ->
        val run = Run(report)
        runs += run
        try {
            if (ignoresCancelWhileReading) withContext(NonCancellable) { run.result.await() } else run.result.await()
        } catch (cancelled: CancellationException) {
            run.cancelled = true
            throw cancelled
        }
    }

    private fun downloader(scope: CoroutineScope) =
        ModelDownloader(fetch, { filesInstalled }, strings, scope, onInstalled = { installedCalls += 1 })

    private fun TestScope.downloadingOnWifi(): ModelDownloader {
        val downloads = downloader(backgroundScope)
        downloads.networkChanged(Network.WiFi)
        runCurrent()
        return downloads
    }

    private fun TestScope.finish(run: Run, result: DownloadResult) {
        run.result.complete(result)
        runCurrent()
    }

    @Test
    fun wifiDownloadsWithoutAsking() = runTest {
        val downloads = downloadingOnWifi()

        assertEquals(1, runs.size)
        assertFalse(downloads.asking.value)
    }

    @Test
    fun noNetworkWaits() = runTest {
        val downloads = downloader(backgroundScope)
        downloads.networkChanged(Network.None)
        runCurrent()

        assertEquals(0, runs.size)
        assertFalse(downloads.asking.value)
    }

    @Test
    fun mobileDataWithNoAnswerAsks() = runTest {
        val downloads = downloader(backgroundScope)
        downloads.networkChanged(Network.Metered)
        runCurrent()

        assertEquals(0, runs.size)
        assertTrue(downloads.asking.value)
    }

    @Test
    fun downloadNowStartsOnMobileDataAndIsRemembered() = runTest {
        val downloads = downloader(backgroundScope)
        downloads.networkChanged(Network.Metered)
        downloads.downloadNow()
        runCurrent()

        assertEquals(1, runs.size)
        assertFalse(downloads.asking.value)
        assertEquals(MobileData.Allowed, StoredMobileData.read(strings))

        val afterRestart = downloader(backgroundScope)
        afterRestart.networkChanged(Network.Metered)
        runCurrent()
        assertFalse(afterRestart.asking.value)
    }

    @Test
    fun waitForWifiHoldsOffUntilWifiArrives() = runTest {
        val downloads = downloader(backgroundScope)
        downloads.networkChanged(Network.Metered)
        downloads.waitForWifi()
        runCurrent()

        assertEquals(0, runs.size)
        assertFalse(downloads.asking.value)
        assertEquals(MobileData.Refused, StoredMobileData.read(strings))

        downloads.networkChanged(Network.WiFi)
        runCurrent()
        assertEquals(1, runs.size)
    }

    @Test
    fun aRepeatedNetworkChangeNeverStartsASecondDownload() = runTest {
        val downloads = downloadingOnWifi()
        downloads.networkChanged(Network.WiFi)
        runCurrent()

        assertEquals(1, runs.size)
    }

    @Test
    fun losingWifiStopsTheDownloadAndItsReturnResumesIt() = runTest {
        val downloads = downloadingOnWifi()
        downloads.networkChanged(Network.None)
        runCurrent()

        assertTrue(runs.single().cancelled)
        assertFalse(downloads.failed.value)

        downloads.networkChanged(Network.WiFi)
        runCurrent()
        assertEquals(2, runs.size)
    }

    @Test
    fun movingToUnansweredMobileDataStopsAndAsks() = runTest {
        val downloads = downloadingOnWifi()
        downloads.networkChanged(Network.Metered)
        runCurrent()

        assertTrue(runs.single().cancelled)
        assertTrue(downloads.asking.value)
    }

    @Test
    fun aResumedDownloadWaitsForTheStoppedOneToEnd() = runTest {
        ignoresCancelWhileReading = true
        val downloads = downloadingOnWifi()
        downloads.networkChanged(Network.None)
        downloads.networkChanged(Network.WiFi)
        runCurrent()

        assertEquals(1, runs.size)

        finish(runs.single(), DownloadResult.Failed)
        assertEquals(2, runs.size)
        assertFalse(downloads.failed.value)
    }

    @Test
    fun twoQuickFlapsStillRunOneDownloadAtATime() = runTest {
        ignoresCancelWhileReading = true
        val downloads = downloadingOnWifi()
        downloads.networkChanged(Network.None)
        downloads.networkChanged(Network.WiFi)
        runCurrent()
        downloads.networkChanged(Network.None)
        downloads.networkChanged(Network.WiFi)
        runCurrent()

        assertEquals(1, runs.size)

        finish(runs.single(), DownloadResult.Failed)
        assertEquals(2, runs.size)
    }

    @Test
    fun aStopThatLandsAfterTheLastFileMovedStillReportsInstalled() = runTest {
        val downloads = downloadingOnWifi()
        filesInstalled = true
        downloads.networkChanged(Network.None)
        runCurrent()

        assertTrue(downloads.installed.value)
        assertEquals(1, installedCalls)
        downloads.networkChanged(Network.WiFi)
        runCurrent()
        assertEquals(1, runs.size)
        assertEquals(1, installedCalls)
    }

    @Test
    fun fractionIsPublishedInWholePercentSteps() = runTest {
        val downloads = downloadingOnWifi()
        assertNull(downloads.fraction.value)

        val run = runs.single()
        run.report(0.011f)
        assertEquals(0.011f, downloads.fraction.value)
        run.report(0.015f)
        assertEquals(0.011f, downloads.fraction.value)
        run.report(0.02f)
        assertEquals(0.02f, downloads.fraction.value)
    }

    @Test
    fun doneMarksTheModelInstalled() = runTest {
        val downloads = downloadingOnWifi()
        finish(runs.single(), DownloadResult.Done)

        assertTrue(downloads.installed.value)
        assertEquals(1, installedCalls)

        downloads.networkChanged(Network.WiFi)
        runCurrent()
        assertEquals(1, runs.size)
    }

    @Test
    fun failureWaitsForRetry() = runTest {
        val downloads = downloadingOnWifi()
        finish(runs.single(), DownloadResult.Failed)

        assertTrue(downloads.failed.value)
        downloads.networkChanged(Network.WiFi)
        runCurrent()
        assertEquals(1, runs.size)

        downloads.retry()
        runCurrent()
        assertFalse(downloads.failed.value)
        assertEquals(2, runs.size)
    }

    @Test
    fun fullStorageShowsAsAFailedDownload() = runTest {
        val downloads = downloadingOnWifi()
        finish(runs.single(), DownloadResult.StorageFull)

        assertTrue(downloads.failed.value)
        assertFalse(downloads.installed.value)
        assertEquals(0, installedCalls)
    }

    @Test
    fun anInstalledModelIsNeverDownloaded() = runTest {
        filesInstalled = true
        val downloads = downloader(backgroundScope)
        downloads.networkChanged(Network.Metered)
        runCurrent()

        assertEquals(0, runs.size)
        assertFalse(downloads.asking.value)
    }
}
