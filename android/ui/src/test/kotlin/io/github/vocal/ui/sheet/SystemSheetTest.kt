package io.github.vocal.ui.sheet

import app.cash.paparazzi.DeviceConfig
import app.cash.paparazzi.Paparazzi
import com.android.resources.Density
import org.junit.Rule
import org.junit.Test

class SystemSheetTest {
    @get:Rule
    val paparazzi = Paparazzi(
        deviceConfig = DeviceConfig.PIXEL_5.copy(
            screenWidth = 3200,
            screenHeight = 5600,
            xdpi = 320,
            ydpi = 320,
            density = Density.XHIGH,
        ),
        useDeviceResolution = true,
    )

    @Test
    fun system() = paparazzi.snapshot { SystemSheet() }
}
