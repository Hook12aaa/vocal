package io.github.vocal.overlay

import io.github.vocal.core.BubbleState

internal data class BubbleShown(
    val state: BubbleState,
    val labelVisible: Boolean,
    val reduceMotion: Boolean,
    val edgeRight: Boolean,
)
