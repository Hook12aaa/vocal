package io.github.vocal.overlay

import android.graphics.Insets
import android.view.WindowInsets
import android.view.WindowMetrics

internal fun WindowMetrics.bars(): Insets =
    windowInsets.getInsetsIgnoringVisibility(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
