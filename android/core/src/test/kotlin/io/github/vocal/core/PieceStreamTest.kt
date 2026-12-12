package io.github.vocal.core

import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest

class PieceStreamTest {
    private val rate = WavFormat.SAMPLE_RATE

    private fun tone(seconds: Int): FloatArray =
        FloatArray(seconds * rate) { 0.5f * sin(2.0 * PI * 220.0 * it / rate).toFloat() }

    private suspend fun streamed(nextChunk: suspend () -> FloatArray?): List<PieceStream.Piece> {
        val stream = PieceStream()
        val pieces = mutableListOf<PieceStream.Piece>()
        var chunk = nextChunk()
        while (chunk != null) {
            pieces += stream.append(chunk)
            chunk = nextChunk()
        }
        return pieces + stream.finish()
    }

    private suspend fun streamedRanges(all: FloatArray): List<IntRange> = streamed(chunked(all)).map { it.range }

    private fun assertSameAsWholeCut(all: FloatArray, pieces: List<PieceStream.Piece>) {
        assertEquals(wholeCut(all), pieces.map { it.range }, "ranges for ${all.size} samples")
        pieces.forEach { assertContentEquals(all.copyOfRange(it.range.first, it.range.last + 1), it.samples) }
    }

    @Test
    fun chunkedStreamMatchesWholeCut() = runTest {
        val lengths = listOf(0, 1, 30 * rate, 30 * rate + 1, 95 * rate, 300 * rate)
        val chunking = Random(18)
        for (length in lengths) {
            val all = syntheticSpeech(length, length)
            assertSameAsWholeCut(all, streamed(chunked(all)))
            assertSameAsWholeCut(all, streamed(inChunks(all) { chunking.nextInt(1, 200_000) }))
            assertSameAsWholeCut(all, streamed(inChunks(all) { 10_000_000 }))
        }
        val minute = syntheticSpeech(60 * rate, 60 * rate)
        assertSameAsWholeCut(minute, streamed(inChunks(minute) { 7 }))
    }

    @Test
    fun aPieceComesOutOnceItsCutIsSettled() {
        val all = syntheticSpeech(31 * rate, 31 * rate)
        val stream = PieceStream()

        assertEquals(emptyList(), stream.append(all.copyOf(30 * rate)))
        val settled = stream.append(all.copyOfRange(30 * rate, 30 * rate + 1))

        assertEquals(listOf(wholeCut(all).first()), settled.map { it.range })
    }

    @Test
    fun noCutUnderThirtySeconds() = runTest {
        val samples = tone(30)

        assertEquals(listOf(0 until samples.size), streamedRanges(samples))
    }

    @Test
    fun cutsAtQuietestPointInLastTenSeconds() = runTest {
        val samples = tone(40)
        for (i in 24 * rate until 24 * rate + rate * 3 / 10) samples[i] = 0f

        val cut = streamedRanges(samples).first().last + 1

        assertTrue(cut in 24 * rate..(24 * rate + rate * 3 / 10), "cut at $cut")
    }

    @Test
    fun noPieceIsLongerThanThirtySeconds() = runTest {
        val pieces = streamedRanges(tone(300))

        assertTrue(pieces.size >= 10)
        assertTrue(pieces.all { it.count() <= 30 * rate })
    }

    @Test
    fun piecesCoverEverySampleOnce() = runTest {
        val samples = tone(95)

        val pieces = streamedRanges(samples)

        assertEquals(0, pieces.first().first)
        assertEquals(samples.size, pieces.last().last + 1)
        pieces.zipWithNext().forEach { (a, b) -> assertEquals(a.last + 1, b.first) }
    }

    @Test
    fun earlierCutsHoldAsAudioGrows() = runTest {
        val whole = syntheticSpeech(300 * rate, 18)
        val finalPieces = streamedRanges(whole)

        for (size in 5 * rate..whole.size step 5 * rate) {
            val grown = streamedRanges(whole.copyOf(size))
            assertEquals(finalPieces.take(grown.size - 1), grown.dropLast(1), "pieces at $size samples")
        }
    }
}
