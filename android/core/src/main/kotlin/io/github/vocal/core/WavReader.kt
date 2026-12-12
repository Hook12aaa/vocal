package io.github.vocal.core

import java.io.Closeable
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel
import java.nio.file.StandardOpenOption

class WavReader private constructor(
    private val name: String,
    private val channel: FileChannel,
    private var remainingBytes: Long,
) : Closeable {
    fun next(maxSamples: Int): FloatArray? {
        require(maxSamples > 0) { "a chunk holds at least one sample" }
        val count = minOf(maxSamples.toLong(), remainingBytes / WavFormat.BYTES_PER_SAMPLE).toInt()
        if (count == 0) return null
        val bytes = ByteBuffer.allocate(count * WavFormat.BYTES_PER_SAMPLE).order(ByteOrder.LITTLE_ENDIAN)
        while (bytes.hasRemaining()) {
            if (channel.read(bytes) < 0) throw IOException("$name ended inside its data chunk")
        }
        bytes.flip()
        remainingBytes -= bytes.limit()
        return FloatArray(count) { bytes.getShort() / WavFormat.PCM_FULL_SCALE }
    }

    override fun close() {
        channel.close()
    }

    companion object {
        private const val RIFF_HEADER_BYTES = 12
        private const val CHUNK_HEADER_BYTES = 8
        private const val FORMAT_CHUNK_BYTES = 16

        fun open(file: File): WavReader {
            val channel = FileChannel.open(file.toPath(), StandardOpenOption.READ)
            try {
                return WavReader(file.name, channel, seekToData(file.name, channel))
            } catch (failure: Exception) {
                try {
                    channel.close()
                } catch (closeFailure: IOException) {
                    failure.addSuppressed(closeFailure)
                }
                throw failure
            }
        }

        private fun seekToData(name: String, channel: FileChannel): Long {
            val size = channel.size()
            if (size < RIFF_HEADER_BYTES) throw IOException("$name is not a WAV file")
            val riff = readAt(channel, 0, RIFF_HEADER_BYTES)
            if (tag(riff, 0) != "RIFF" || tag(riff, 8) != "WAVE") throw IOException("$name is not a WAV file")
            var position = RIFF_HEADER_BYTES.toLong()
            var formatSeen = false
            while (position + CHUNK_HEADER_BYTES <= size) {
                val header = readAt(channel, position, CHUNK_HEADER_BYTES)
                val id = tag(header, 0)
                val length = header.getInt(4)
                val body = position + CHUNK_HEADER_BYTES
                if (id == "fmt ") {
                    checkFormat(name, channel, body, length, size)
                    formatSeen = true
                }
                if (id == "data") {
                    if (!formatSeen) throw IOException("$name has audio before its format chunk")
                    channel.position(body)
                    return dataLength(length, size - body)
                }
                if (length < 0) throw IOException("$name has a corrupt chunk length")
                position = body + length + (length and 1)
            }
            throw IOException("$name has no data chunk")
        }

        private fun checkFormat(name: String, channel: FileChannel, body: Long, length: Int, size: Long) {
            if (length < FORMAT_CHUNK_BYTES || body + FORMAT_CHUNK_BYTES > size) {
                throw IOException("$name has a truncated format chunk")
            }
            val format = readAt(channel, body, FORMAT_CHUNK_BYTES)
            val encoding = format.getShort(0).toInt()
            val channels = format.getShort(2).toInt()
            val rate = format.getInt(4)
            val bits = format.getShort(14).toInt()
            if (!WavFormat.isPcm16kMono(encoding, channels, rate, bits)) {
                throw IOException("$name is not 16 kHz mono PCM16: format=$encoding channels=$channels rate=$rate bits=$bits")
            }
        }

        private fun dataLength(length: Int, available: Long): Long =
            if (length < 0) available else minOf(length.toLong(), available)

        private fun readAt(channel: FileChannel, position: Long, length: Int): ByteBuffer {
            val bytes = ByteBuffer.allocate(length).order(ByteOrder.LITTLE_ENDIAN)
            while (bytes.hasRemaining()) {
                if (channel.read(bytes, position + bytes.position()) < 0) throw IOException("header ended early")
            }
            return bytes.flip()
        }

        private fun tag(bytes: ByteBuffer, offset: Int): String =
            String(ByteArray(4) { bytes.get(offset + it) }, Charsets.US_ASCII)
    }
}
