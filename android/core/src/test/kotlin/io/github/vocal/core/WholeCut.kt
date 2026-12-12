package io.github.vocal.core

fun wholeCut(samples: FloatArray): List<IntRange> {
    val pieces = mutableListOf<IntRange>()
    var start = 0
    while (samples.size - start > PieceCutter.MAX_PIECE_SAMPLES) {
        val limit = start + PieceCutter.MAX_PIECE_SAMPLES
        val cut = PieceCutter.quietestPoint(samples, limit - PieceCutter.SEARCH_WINDOW_SAMPLES, limit)
        pieces += start until cut
        start = cut
    }
    if (start < samples.size) pieces += start until samples.size
    return pieces
}
