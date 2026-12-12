package io.github.vocal.core

import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals

class LevelMeterTest {
    private val meter = LevelMeter()

    private fun constant(amplitude: Int, count: Int = 1_600) = ShortArray(count) { amplitude.toShort() }

    @Test
    fun levelOfSilenceIsZero() {
        assertEquals(0f, meter.level(constant(0), 1_600))
    }

    @Test
    fun levelOfFullScaleSquareWaveIsOne() {
        val square = ShortArray(1_600) { if (it % 2 == 0) Short.MAX_VALUE else Short.MIN_VALUE }
        assertEquals(1f, meter.level(square, 1_600), 1e-4f)
    }

    @Test
    fun levelOfFullScaleSineIsMinus3dBOnSixtyDbRange() {
        val sine = ShortArray(1_600) { (32767 * sin(2 * PI * 440 * it / 16_000)).roundToInt().toShort() }
        assertEquals((60 - 3.0103f) / 60f, meter.level(sine, 1_600), 1e-3f)
    }

    @Test
    fun levelOfMinus30dBIsHalf() {
        val amplitude = (32768 * Math.pow(10.0, -30.0 / 20)).roundToInt()
        assertEquals(0.5f, meter.level(constant(amplitude), 1_600), 1e-3f)
    }

    @Test
    fun onlyCountedSamplesAreMeasured() {
        val samples = ShortArray(1_600) { Short.MAX_VALUE }
        assertEquals(0f, meter.level(samples, 0))
    }
}
