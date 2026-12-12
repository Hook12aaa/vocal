package io.github.vocal.core

class PieceStream {
    class Piece(val range: IntRange, val samples: FloatArray)

    private val window = FloatArray(PieceCutter.MAX_PIECE_SAMPLES + 1)
    private var start = 0
    private var held = 0

    fun append(chunk: FloatArray): List<Piece> {
        val settled = mutableListOf<Piece>()
        var taken = 0
        while (taken < chunk.size) {
            val count = minOf(chunk.size - taken, window.size - held)
            chunk.copyInto(window, held, taken, taken + count)
            held += count
            taken += count
            if (held > PieceCutter.MAX_PIECE_SAMPLES) settled += cut()
        }
        return settled
    }

    fun finish(): List<Piece> {
        if (held == 0) return emptyList()
        val tail = Piece(start until start + held, window.copyOf(held))
        start += held
        held = 0
        return listOf(tail)
    }

    private fun cut(): Piece {
        val cut = PieceCutter.quietestPoint(
            window,
            PieceCutter.MAX_PIECE_SAMPLES - PieceCutter.SEARCH_WINDOW_SAMPLES,
            PieceCutter.MAX_PIECE_SAMPLES,
        )
        val piece = Piece(start until start + cut, window.copyOf(cut))
        window.copyInto(window, 0, cut, held)
        held -= cut
        start += cut
        return piece
    }
}
