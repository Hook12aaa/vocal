package io.github.vocal.core

import java.io.File
import java.util.UUID
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class ReadAheadFeedTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val rate = WavFormat.SAMPLE_RATE
    private val chunkLength = 533
    private val take = TakeId(UUID.randomUUID())

    private fun speech(seconds: Int): ShortArray {
        val voice = Random(18)
        return ShortArray(seconds * rate) { voice.nextInt(-12000, 12000).toShort() }
    }

    private fun asRead(pcm: ShortArray): FloatArray {
        val file = File(folder.root, "${UUID.randomUUID()}.wav")
        WavTakeWriter(file).use { it.write(pcm, pcm.size) }
        return wavSamples(file)
    }

    private fun sizeReader(): RecordingPieceReader = RecordingPieceReader { it.size.toString() }

    private fun ReadAheadFeed.hear(pcm: ShortArray) {
        for (start in pcm.indices step chunkLength) {
            val chunk = pcm.copyOfRange(start, minOf(start + chunkLength, pcm.size))
            append(chunk, chunk.size)
        }
    }

    @Test
    fun heardAudioReachesTheReadAheadAsWavSamples() = runTest {
        val reader = sizeReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val feed = ReadAheadFeed(take, readAhead, backgroundScope)
        val pcm = speech(45)
        val first = wholeCut(asRead(pcm)).first()

        feed.hear(pcm)
        runCurrent()

        assertEquals(1, reader.pieces.size)
        assertContentEquals(asRead(pcm).copyOfRange(first.first, first.last + 1), reader.pieces.single())
    }

    @Test
    fun drainedFeedLetsFinishUseTheEarlyPieces() = runTest {
        val reader = sizeReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val feed = ReadAheadFeed(take, readAhead, backgroundScope)
        val pcm = speech(95)
        val pieces = wholeCut(asRead(pcm))

        feed.hear(pcm)
        feed.drain()
        val text = readAhead.finish(take, chunked(asRead(pcm)))

        assertEquals(pieces.size, reader.pieces.size)
        assertEquals(pieces.joinToString(" ") { it.count().toString() }, text)
    }

    @Test
    fun abandonedFeedForgetsTheTake() = runTest {
        val reader = sizeReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val feed = ReadAheadFeed(take, readAhead, backgroundScope)
        val pcm = speech(45)
        feed.hear(pcm)
        runCurrent()

        feed.abandon()
        readAhead.finish(take, chunked(asRead(pcm)))

        assertEquals(1 + wholeCut(asRead(pcm)).size, reader.pieces.size)
    }

    @Test
    fun underFiveSecondsFeedsNothing() = runTest {
        val reader = sizeReader()
        val readAhead = ReadAhead(reader::read, backgroundScope)
        val feed = ReadAheadFeed(take, readAhead, backgroundScope)

        feed.hear(speech(4))
        feed.drain()
        readAhead.forget(take)

        assertEquals(0, reader.pieces.size)
    }
}
