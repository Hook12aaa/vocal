package io.github.vocal.core

import java.io.IOException
import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertSame
import kotlin.test.assertTrue
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.job
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest

@OptIn(ExperimentalCoroutinesApi::class)
class ReadAheadTest {
    private val rate = WavFormat.SAMPLE_RATE
    private val take = TakeId(UUID.randomUUID())

    private fun sampleIndices(seconds: Int): FloatArray = FloatArray(seconds * rate) { it.toFloat() }

    private fun pieceStarts(all: FloatArray): List<Int> = wholeCut(all).map { it.first }

    private fun startReader(): RecordingPieceReader = RecordingPieceReader { it.first().toInt().toString() }

    private val RecordingPieceReader.starts: List<Int> get() = pieces.map { it.first().toInt() }

    private fun TestScope.heardLive(readAhead: ReadAhead, all: FloatArray) {
        val stream = PieceStream()
        for (at in all.indices step 5 * rate) {
            stream.append(all.copyOfRange(at, minOf(at + 5 * rate, all.size))).forEach { readAhead.heard(take, it) }
        }
        runCurrent()
    }

    @Test
    fun finishJoinsInOrder() = runTest {
        val reader = startReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val all = sampleIndices(95)

        heardLive(readAhead, all)
        val text = readAhead.finish(take, chunked(all))

        assertTrue(pieceStarts(all).size >= 4)
        assertEquals(pieceStarts(all).joinToString(" "), text)
        assertEquals(pieceStarts(all), reader.starts)
    }

    @Test
    fun completedPiecesReadBeforeFinish() = runTest {
        val reader = startReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val all = sampleIndices(45)

        heardLive(readAhead, all)

        assertEquals(listOf(0), reader.starts)
        readAhead.finish(take, chunked(all))
        assertEquals(pieceStarts(all), reader.starts)
    }

    @Test
    fun failureSurfacesAtFinish() = runTest {
        val reader = startReader()
        val jam = IOException("decoder jammed")
        reader.failure = jam
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val all = sampleIndices(45)

        heardLive(readAhead, all)

        assertEquals(listOf(0), reader.starts)
        val surfaced = assertFailsWith<IOException> { readAhead.finish(take, chunked(all)) }
        assertSame(jam, surfaced)
    }

    @Test
    fun forgetClearsCache() = runTest {
        val reader = startReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val all = sampleIndices(45)
        heardLive(readAhead, all)

        readAhead.forget(take)
        val text = readAhead.finish(take, chunked(all))

        assertEquals(listOf(0) + pieceStarts(all), reader.starts)
        assertEquals(pieceStarts(all).joinToString(" "), text)
    }

    @Test
    fun shortTakeReadsOnlyAtFinish() = runTest {
        val reader = startReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val all = sampleIndices(29)

        heardLive(readAhead, all)

        assertEquals(emptyList(), reader.starts)
        assertEquals("0", readAhead.finish(take, chunked(all)))
        assertEquals(listOf(0), reader.starts)
    }

    @Test
    fun forgetMidReadStartsNoFurtherPiece() = runTest {
        val starts = mutableListOf<Int>()
        val decoding = CompletableDeferred<Unit>()
        val readAhead = ReadAhead({ samples ->
            starts += samples.first().toInt()
            decoding.await()
            "words"
        }, backgroundScope)
        val all = sampleIndices(95)
        heardLive(readAhead, all)
        assertEquals(listOf(0), starts)

        readAhead.forget(take)
        decoding.complete(Unit)
        runCurrent()

        assertEquals(listOf(0), starts)
        assertTrue(backgroundScope.coroutineContext.job.children.none())
    }

    @Test
    fun readAllReadsEveryPieceInOrder() = runTest {
        val reader = startReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val all = sampleIndices(95)

        val text = readAhead.readAll(chunked(all))

        assertEquals(pieceStarts(all).joinToString(" "), text)
        assertEquals(pieceStarts(all), reader.starts)
    }
}
