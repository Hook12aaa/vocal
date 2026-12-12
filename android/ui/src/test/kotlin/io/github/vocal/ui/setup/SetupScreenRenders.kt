package io.github.vocal.ui.setup

import app.cash.paparazzi.Paparazzi
import io.github.vocal.core.SetupProgress
import io.github.vocal.ui.Devices
import io.github.vocal.ui.SetupFixtures.allGranted
import io.github.vocal.ui.SetupFixtures.micGranted
import io.github.vocal.ui.SetupFixtures.serviceOn
import org.junit.Rule
import org.junit.Test

class SetupScreenRenders {
    @get:Rule
    val paparazzi = Paparazzi(deviceConfig = Devices.flipMain, useDeviceResolution = true)

    private val nothingGranted = SetupProgress(micGranted = false, serviceOn = false, unrestricted = false)

    private val midway = SetupScreenState(micGranted, downloadFraction = 0.4f, downloadFailed = false, askMobileData = false, modelInstalled = false)

    @Test
    fun setupFresh() = setup(SetupScreenState(nothingGranted, downloadFraction = 0f, downloadFailed = false, askMobileData = false, modelInstalled = false))

    @Test
    fun setupMidway() = setup(midway)

    @Test
    fun setupMidwayFont130() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.flipMainLargeText)
        setup(midway)
    }

    @Test
    fun setupMobileData() = setup(SetupScreenState(micGranted, downloadFraction = null, downloadFailed = false, askMobileData = true, modelInstalled = false))

    @Test
    fun setupDownloadFailed() = setup(SetupScreenState(serviceOn, downloadFraction = null, downloadFailed = true, askMobileData = false, modelInstalled = false))

    @Test
    fun setupDone() = setup(SetupScreenState(allGranted, downloadFraction = null, downloadFailed = false, askMobileData = false, modelInstalled = true))

    @Test
    fun foldSetupMobileData() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        setup(SetupScreenState(micGranted, downloadFraction = null, downloadFailed = false, askMobileData = true, modelInstalled = false))
    }

    @Test
    fun foldSetupMidway() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        setup(midway)
    }

    private fun setup(state: SetupScreenState) = paparazzi.snapshot {
        SetupScreen(state, SetupActions(onStep = {}, onDownloadNow = {}, onWaitForWifi = {}, onRetryDownload = {}))
    }
}
