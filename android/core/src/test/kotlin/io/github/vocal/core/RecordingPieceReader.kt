package io.github.vocal.core

class RecordingPieceReader(private val textOf: (FloatArray) -> String) {
    val pieces = mutableListOf<FloatArray>()
    var failure: Exception? = null

    suspend fun read(samples: FloatArray): String {
        pieces += samples
        failure?.let { throw it }
        return textOf(samples)
    }
}
