package io.github.vocal.core

import java.io.Closeable
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.SeekableByteChannel
import java.nio.file.Files
import java.nio.file.StandardOpenOption

class WavTakeWriter internal constructor(private val channel: SeekableByteChannel) : Closeable {
    constructor(file: File) : this(
        Files.newByteChannel(
            file.toPath(),
            StandardOpenOption.CREATE,
            StandardOpenOption.WRITE,
            StandardOpenOption.TRUNCATE_EXISTING,
        ),
    )

    private var dataBytes = 0
    private var samplesSincePatch = 0
    private var failed = false

    init {
        try {
            guardingStorage { writeFully(WavFormat.header(0)) }
        } catch (failure: IOException) {
            channel.close()
            throw failure
        }
    }

    fun write(samples: ShortArray, count: Int) {
        check(!failed) { "take writer already failed" }
        val buffer = ByteBuffer.allocate(count * WavFormat.BYTES_PER_SAMPLE).order(ByteOrder.LITTLE_ENDIAN)
        for (i in 0 until count) buffer.putShort(samples[i])
        buffer.flip()
        guardingStorage {
            while (buffer.hasRemaining()) {
                val written = channel.write(buffer)
                dataBytes += written
                samplesSincePatch += written / WavFormat.BYTES_PER_SAMPLE
            }
            if (samplesSincePatch >= WavFormat.SAMPLE_RATE) patchHeader()
        }
    }

    override fun close() {
        try {
            guardingStorage { patchHeader() }
        } finally {
            channel.close()
        }
    }

    private fun patchHeader() {
        val end = channel.position()
        channel.position(0)
        writeFully(WavFormat.header(dataBytes - dataBytes % WavFormat.BYTES_PER_SAMPLE))
        channel.position(end)
        samplesSincePatch = 0
    }

    private fun writeFully(buffer: ByteBuffer) {
        while (buffer.hasRemaining()) channel.write(buffer)
    }

    private inline fun guardingStorage(action: () -> Unit) {
        try {
            action()
        } catch (failure: IOException) {
            failed = true
            if (failure.isOutOfSpace()) throw StorageFullException(failure)
            throw failure
        }
    }
}
