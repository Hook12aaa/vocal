package io.github.vocal.core

import java.nio.ByteBuffer
import java.nio.ByteOrder

object WavFormat {
    const val SAMPLE_RATE = 16_000
    internal const val HEADER_BYTES = 44
    internal const val BYTES_PER_SAMPLE = 2
    internal const val PCM_FULL_SCALE = 32768f
    private const val PCM = 1
    private const val MONO = 1
    private const val BITS = 16

    internal fun header(dataBytes: Int): ByteBuffer =
        ByteBuffer.allocate(HEADER_BYTES).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray())
            putInt(HEADER_BYTES - 8 + dataBytes)
            put("WAVE".toByteArray())
            put("fmt ".toByteArray())
            putInt(16)
            putShort(PCM.toShort())
            putShort(MONO.toShort())
            putInt(SAMPLE_RATE)
            putInt(SAMPLE_RATE * BYTES_PER_SAMPLE)
            putShort(BYTES_PER_SAMPLE.toShort())
            putShort(BITS.toShort())
            put("data".toByteArray())
            putInt(dataBytes)
            flip()
        }

    internal fun isPcm16kMono(format: Int, channels: Int, rate: Int, bits: Int): Boolean =
        format == PCM && channels == MONO && rate == SAMPLE_RATE && bits == BITS
}
