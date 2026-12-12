package io.github.vocal.ui.settings

import app.cash.paparazzi.Paparazzi
import io.github.vocal.core.InputMic
import io.github.vocal.core.MicOption
import io.github.vocal.ui.Devices
import io.github.vocal.ui.SetupFixtures.allGranted
import io.github.vocal.ui.SetupFixtures.serviceOn
import org.junit.Rule
import org.junit.Test

class SettingsScreenRenders {
    @get:Rule
    val paparazzi = Paparazzi(deviceConfig = Devices.flipMain, useDeviceResolution = true)

    private val buds = InputMic("bt:buds3", "Galaxy Buds3 Pro")
    private val budsOrPhone = listOf(MicOption.Phone, MicOption.External(buds))

    @Test
    fun settingsMicOpen() = paparazzi.snapshot {
        SettingsScreen(
            SettingsScreenState(allGranted, mics = budsOrPhone, chosen = MicOption.Phone),
            onChoose = {},
            onStep = {},
            onHistory = {},
        )
    }

    @Test
    fun settingsStepUndone() = paparazzi.snapshot {
        SettingsScreen(
            SettingsScreenState(serviceOn, mics = budsOrPhone, chosen = MicOption.External(buds)),
            onChoose = {},
            onStep = {},
            onHistory = {},
        )
    }
}
