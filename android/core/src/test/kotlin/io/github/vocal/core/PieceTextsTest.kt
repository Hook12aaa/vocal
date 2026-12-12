package io.github.vocal.core

import org.junit.Assert.assertEquals
import org.junit.Test

class PieceTextsTest {
    @Test
    fun joinsTrimmedPiecesWithOneSpace() {
        assertEquals("hello world again", joinPieces(listOf(" hello ", "world", "again\n")))
    }

    @Test
    fun skipsEmptyAndBlankPieces() {
        assertEquals("a b", joinPieces(listOf("a", "", "   ", "b")))
    }

    @Test
    fun noPiecesIsEmptyText() {
        assertEquals("", joinPieces(emptyList()))
    }
}
