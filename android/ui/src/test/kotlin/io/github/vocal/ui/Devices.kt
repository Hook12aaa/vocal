package io.github.vocal.ui

import app.cash.paparazzi.DeviceConfig
import com.android.resources.Density
import com.android.resources.ScreenOrientation

object Devices {
    private fun device(widthPx: Int, heightPx: Int, dpi: Int, fontScale: Float) = DeviceConfig.PIXEL_5.copy(
        screenWidth = widthPx,
        screenHeight = heightPx,
        xdpi = dpi,
        ydpi = dpi,
        density = Density.create(dpi),
        fontScale = fontScale,
        orientation = if (widthPx > heightPx) ScreenOrientation.LANDSCAPE else ScreenOrientation.PORTRAIT,
    )

    val flipMain = device(1080, 2640, 425, 1f)
    val flipMainLargeText = device(1080, 2640, 425, 1.3f)
    val foldInner = device(2184, 1968, 420, 1f)
    val bubbleStage = device(1082, 788, 420, 1f)
    val flipCover = device(720, 748, 360, 1f)
}
