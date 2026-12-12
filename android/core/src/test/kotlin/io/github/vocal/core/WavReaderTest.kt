package io.github.vocal.core

import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue

class WavReaderTest {
    private fun chunk(id: String, body: ByteArray): ByteArray =
        ByteBuffer.allocate(8 + body.size + (body.size and 1)).order(ByteOrder.LITTLE_ENDIAN)
            .put(id.toByteArray(Charsets.US_ASCII))
            .putInt(body.size)
            .put(body)
            .array()

    private fun format(encoding: Int, channels: Int, rate: Int, bits: Int): ByteArray =
        ByteBuffer.allocate(16).order(ByteOrder.LITTLE_ENDIAN)
            .putShort(encoding.toShort())
            .putShort(channels.toShort())
            .putInt(rate)
            .putInt(rate * channels * bits / 8)
            .putShort((channels * bits / 8).toShort())
            .putShort(bits.toShort())
            .array()

    private fun pcm16kMono(): ByteArray = format(encoding = 1, channels = 1, rate = 16_000, bits = 16)

    private fun samples(vararg values: Short): ByteArray =
        ByteBuffer.allocate(values.size * 2).order(ByteOrder.LITTLE_ENDIAN)
            .apply { values.forEach { putShort(it) } }
            .array()

    private fun wavOf(vararg chunks: ByteArray): File {
        val body = chunks.reduce { joined, next -> joined + next }
        val bytes = ByteBuffer.allocate(12 + body.size).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray(Charsets.US_ASCII))
            .putInt(4 + body.size)
            .put("WAVE".toByteArray(Charsets.US_ASCII))
            .put(body)
            .array()
        return tempWavFile().also { it.writeBytes(bytes) }
    }

    private fun rejection(file: File): String? = assertFailsWith<IOException> { wavSamples(file) }.message

    @Test
    fun streamingDataLengthReadsToEndOfFile() {
        val file = tempWavFile()
        WavTakeWriter(file).use { it.write(ramp(5), 5) }
        val bytes = file.readBytes()
        for (i in 40..43) bytes[i] = 0xFF.toByte()
        file.writeBytes(bytes)

        assertEquals(5, wavSamples(file).size)
    }

    @Test
    fun readerRejectsMalformedHeader() {
        val file = tempWavFile()
        file.writeBytes(ByteArray(10))

        assertFailsWith<IOException> { wavSamples(file) }
        assertTrue(file.exists())
    }

    @Test
    fun readerHandsOutTheTakeInChunks() {
        val file = tempWavFile()
        val take = ramp(10_001)
        WavTakeWriter(file).use { it.write(take, take.size) }

        val chunks = WavReader.open(file).use { wav -> generateSequence { wav.next(4096) }.toList() }

        assertEquals(listOf(4096, 4096, 1809), chunks.map { it.size })
        assertEquals(take.map { it / 32768f }, chunks.flatMap { it.asList() })
    }

    @Test
    fun truncatedFormatChunkIsRejected() {
        val file = wavOf(chunk("fmt ", pcm16kMono().copyOf(8)), chunk("data", samples(1, 2, 3, 4)))

        assertEquals("${file.name} has a truncated format chunk", rejection(file))
    }

    @Test
    fun formatOtherThan16kMonoPcm16IsRejected() {
        val file = wavOf(chunk("fmt ", format(encoding = 3, channels = 1, rate = 44_100, bits = 32)), chunk("data", samples(1, 2)))

        assertEquals(
            "${file.name} is not 16 kHz mono PCM16: format=3 channels=1 rate=44100 bits=32",
            rejection(file),
        )
    }

    @Test
    fun audioBeforeTheFormatChunkIsRejected() {
        val file = wavOf(chunk("data", samples(1, 2)), chunk("fmt ", pcm16kMono()))

        assertEquals("${file.name} has audio before its format chunk", rejection(file))
    }

    @Test
    fun unknownChunkOfOddLengthIsSkippedWithItsPadByte() {
        val file = wavOf(chunk("LIST", byteArrayOf(7, 7, 7)), chunk("fmt ", pcm16kMono()), chunk("data", samples(100, -200)))

        assertEquals(listOf(100 / 32768f, -200 / 32768f), wavSamples(file).asList())
    }
}
