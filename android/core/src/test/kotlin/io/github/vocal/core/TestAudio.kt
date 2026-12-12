package io.github.vocal.core

import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

fun syntheticSpeech(samples: Int, seed: Int): FloatArray {
    val voice = Random(seed)
    return FloatArray(samples) {
        (voice.nextFloat() - 0.5f) * (0.1f + 0.9f * sin(2.0 * PI * it / (WavFormat.SAMPLE_RATE * 1.7)).toFloat().let { s -> s * s })
    }
}

fun chunked(all: FloatArray, chunk: Int = 5 * WavFormat.SAMPLE_RATE): suspend () -> FloatArray? = inChunks(all) { chunk }

fun inChunks(all: FloatArray, nextChunkLength: () -> Int): suspend () -> FloatArray? {
    var at = 0
    return {
        if (at == all.size) {
            null
        } else {
            all.copyOfRange(at, minOf(at + nextChunkLength(), all.size)).also { at += it.size }
        }
    }
}
