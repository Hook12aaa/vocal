package io.github.vocal.core

import java.io.File

fun wavSamples(file: File): FloatArray =
    WavReader.open(file).use { wav ->
        generateSequence { wav.next(4096) }.flatMap { it.asSequence() }.toList().toFloatArray()
    }

fun tempWavFile(): File = File.createTempFile("take", ".wav").also { it.deleteOnExit() }

fun ramp(count: Int): ShortArray = ShortArray(count) { (it + 1).toShort() }
