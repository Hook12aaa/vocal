package io.github.vocal.core

import kotlin.math.PI
import kotlin.math.sqrt

class ReelMotion {
    companion object {
        internal const val SPEED = 42.0
        internal const val HUB = 4.0
        internal const val FULL = 11.5
        internal const val THICKNESS = 1.2
        private const val CAPACITY = PI * (FULL * FULL - HUB * HUB) / THICKNESS
    }

    private var wound = 0.0

    var angle = 0.0
        private set

    var packRadius = HUB
        private set

    fun advance(level: Double, dt: Double) {
        val step = level * SPEED * dt
        angle += step / packRadius
        wound += step
        if (wound >= CAPACITY) wound = 0.0
        packRadius = sqrt(HUB * HUB + wound * THICKNESS / PI)
    }
}
