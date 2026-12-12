package io.github.vocal.overlay

import android.graphics.PixelFormat
import android.view.ViewGroup
import android.view.WindowManager

internal fun overlayParams(flags: Int): WindowManager.LayoutParams =
    WindowManager.LayoutParams(
        ViewGroup.LayoutParams.WRAP_CONTENT,
        ViewGroup.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or flags,
        PixelFormat.TRANSLUCENT,
    ).apply { fitInsetsTypes = 0 }
