package io.github.vocal.core

object PieceCutter {
    internal const val MAX_PIECE_SAMPLES = 30 * WavFormat.SAMPLE_RATE
    internal const val SEARCH_WINDOW_SAMPLES = 10 * WavFormat.SAMPLE_RATE
    private const val FRAME_MILLIS = 20
    private const val SMOOTHING_MILLIS = 200

    internal fun quietestPoint(samples: FloatArray, from: Int, to: Int): Int {
        val frameLength = FRAME_MILLIS * WavFormat.SAMPLE_RATE / 1000
        val smoothingFrames = SMOOTHING_MILLIS / FRAME_MILLIS
        val frameCount = (to - from) / frameLength
        val energy = DoubleArray(frameCount) { frame ->
            val base = from + frame * frameLength
            var sum = 0.0
            for (i in base until base + frameLength) sum += samples[i] * samples[i]
            sum / frameLength
        }
        var quietestFrame = 0
        var quietestEnergy = Double.MAX_VALUE
        for (frame in 0..frameCount - smoothingFrames) {
            var windowEnergy = 0.0
            for (k in frame until frame + smoothingFrames) windowEnergy += energy[k]
            if (windowEnergy <= quietestEnergy) {
                quietestEnergy = windowEnergy
                quietestFrame = frame
            }
        }
        return from + (quietestFrame + smoothingFrames / 2) * frameLength
    }
}
