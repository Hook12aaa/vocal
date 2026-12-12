package io.github.vocal.core

import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.SeekableByteChannel
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class WavTakeWriterTest {
    private fun header(file: File): ByteBuffer =
        ByteBuffer.wrap(file.readBytes()).order(ByteOrder.LITTLE_ENDIAN)

    @Test
    fun roundTripsSamples() {
        val file = tempWavFile()
        val pcm = shortArrayOf(0, 1000, -1000, Short.MAX_VALUE, Short.MIN_VALUE, 5)

        WavTakeWriter(file).use { it.write(pcm, 5) }

        val samples = wavSamples(file)
        assertEquals(5, samples.size)
        assertEquals(1000 / 32768f, samples[1])
        assertEquals(-1f, samples[4])
    }

    @Test
    fun headerValidAfterCrashWithoutClose() {
        val file = tempWavFile()
        val writer = WavTakeWriter(file)

        writer.write(ShortArray(16000), 16000)

        val bytes = header(file)
        assertEquals(44 + 32000, file.length().toInt())
        assertEquals(36 + 32000, bytes.getInt(4))
        assertEquals(32000, bytes.getInt(40))
        assertEquals(16000, wavSamples(file).size)
        writer.close()
    }

    private class LimitedChannel(
        private val capacity: Int,
        private val failHeaderPatch: Boolean = false,
    ) : SeekableByteChannel {
        val bytes = ByteArray(capacity)
        private var size = 0
        private var cursor = 0
        private var headerWrites = 0

        override fun read(dst: ByteBuffer): Int = throw UnsupportedOperationException()
        override fun write(src: ByteBuffer): Int {
            if (cursor == 0 && ++headerWrites > 1 && failHeaderPatch) throw IOException("patch failed")
            val room = capacity - cursor
            if (room <= 0) throw IOException("write failed: ENOSPC (No space left on device)")
            val accepted = minOf(room, src.remaining())
            src.get(bytes, cursor, accepted)
            cursor += accepted
            size = maxOf(size, cursor)
            return accepted
        }
        override fun position(): Long = cursor.toLong()
        override fun position(newPosition: Long): SeekableByteChannel = also { cursor = newPosition.toInt() }
        override fun size(): Long = size.toLong()
        override fun truncate(size: Long): SeekableByteChannel = this
        override fun isOpen(): Boolean = true
        override fun close() {}

        fun toFile(): File = tempWavFile().also { it.writeBytes(bytes.copyOf(size)) }
    }

    private fun assertKeptReadable(channel: LimitedChannel, expectedSamples: Int) {
        val file = channel.toFile()
        val samples = wavSamples(file)
        assertEquals(expectedSamples, samples.size)
        for (i in samples.indices) assertEquals((i + 1) / 32768f, samples[i])
        val bytes = header(file)
        assertEquals(expectedSamples * 2, bytes.getInt(40))
        assertEquals(36 + expectedSamples * 2, bytes.getInt(4))
    }

    @Test
    fun enospcBecomesStorageFullAndKeepsAcceptedSamples() {
        val channel = LimitedChannel(capacity = 44 + 20)
        val writer = WavTakeWriter(channel)

        assertFailsWith<StorageFullException> { writer.write(ramp(30), 30) }
        writer.close()

        assertKeptReadable(channel, 10)
    }

    @Test
    fun partialWriteEndingMidSampleKeepsWholeSamples() {
        val channel = LimitedChannel(capacity = 44 + 21)
        val writer = WavTakeWriter(channel)

        assertFailsWith<StorageFullException> { writer.write(ramp(30), 30) }
        writer.close()

        assertKeptReadable(channel, 10)
    }

    @Test
    fun enospcAfterEarlierWritesKeepsThem() {
        val channel = LimitedChannel(capacity = 44 + 40)
        val writer = WavTakeWriter(channel)
        writer.write(ramp(10), 10)

        assertFailsWith<StorageFullException> { writer.write(ramp(30), 30) }
        writer.close()

        assertEquals(20, wavSamples(channel.toFile()).size)
    }

    @Test
    fun failedHeaderPatchRefusesFurtherWrites() {
        val channel = LimitedChannel(capacity = 44 + 200_000, failHeaderPatch = true)
        val writer = WavTakeWriter(channel)

        assertFailsWith<IOException> { writer.write(ShortArray(16000), 16000) }
        assertFailsWith<IllegalStateException> { writer.write(ShortArray(10), 10) }

        assertEquals("RIFF", String(channel.bytes, 0, 4))
    }
}
