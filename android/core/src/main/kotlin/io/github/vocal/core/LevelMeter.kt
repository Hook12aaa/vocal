package io.github.vocal.core

import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

class LevelMeter {
    private companion object {
        const val FULL_SCALE = WavFormat.PCM_FULL_SCALE.toDouble()
        const val QUIETEST_AMPLITUDE = 1e-6
        const val RANGE_DB = 60.0
    }

    fun level(samples: ShortArray, count: Int): Float {
        var sumOfSquares = 0.0
        for (index in 0 until count) {
            val normalised = samples[index] / FULL_SCALE
            sumOfSquares += normalised * normalised
        }
        val rms = if (count == 0) 0.0 else sqrt(sumOfSquares / count)
        val decibels = 20 * log10(max(rms, QUIETEST_AMPLITUDE))
        return min(max((decibels + RANGE_DB) / RANGE_DB, 0.0), 1.0).toFloat()
    }
}
