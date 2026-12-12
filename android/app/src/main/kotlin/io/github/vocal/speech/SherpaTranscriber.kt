package io.github.vocal.speech

import com.k2fsa.sherpa.onnx.OfflineModelConfig
import com.k2fsa.sherpa.onnx.OfflineRecognizer
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig
import com.k2fsa.sherpa.onnx.OfflineTransducerModelConfig
import io.github.vocal.core.ModelManifest
import io.github.vocal.core.ModelMissingException
import io.github.vocal.core.ReadAhead
import io.github.vocal.core.TakeAudio
import io.github.vocal.core.Transcriber
import io.github.vocal.core.WavFormat
import io.github.vocal.core.WavReader
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

class SherpaTranscriber(
    private val directory: File,
    private val installed: () -> Boolean,
    scope: CoroutineScope,
) : Transcriber {
    private val lock = Mutex()
    private var recognizer: OfflineRecognizer? = null
    val readAhead = ReadAhead(::readPiece, scope)

    override suspend fun transcribe(audio: TakeAudio): String =
        when (audio) {
            is TakeAudio.Recorded -> try {
                read(audio) { nextChunk -> readAhead.finish(audio.id, nextChunk) }
            } finally {
                readAhead.forget(audio.id)
            }
            is TakeAudio.Kept -> read(audio) { nextChunk -> readAhead.readAll(nextChunk) }
        }

    private suspend fun read(audio: TakeAudio, reader: suspend (suspend () -> FloatArray?) -> String): String =
        withContext(Dispatchers.Default) {
            withContext(Dispatchers.IO) { WavReader.open(audio.file) }.use { wav ->
                reader { withContext(Dispatchers.IO) { wav.next(READ_CHUNK_SAMPLES) } }
            }
        }

    private suspend fun readPiece(samples: FloatArray): String =
        withContext(Dispatchers.Default) { lock.withLock { decode(loaded(), samples) } }

    suspend fun warmIfInstalled() {
        withContext(Dispatchers.Default) { lock.withLock { if (installed()) loaded() } }
    }

    suspend fun release() {
        lock.withLock {
            recognizer?.release()
            recognizer = null
        }
    }

    private fun loaded(): OfflineRecognizer {
        recognizer?.let { return it }
        if (!installed()) throw ModelMissingException()
        return OfflineRecognizer(config = recognizerConfig()).also { recognizer = it }
    }

    private fun decode(loaded: OfflineRecognizer, samples: FloatArray): String {
        val stream = loaded.createStream()
        try {
            stream.acceptWaveform(samples, WavFormat.SAMPLE_RATE)
            loaded.decode(stream)
            return loaded.getResult(stream).text
        } finally {
            stream.release()
        }
    }

    private fun recognizerConfig(): OfflineRecognizerConfig {
        val model = OfflineModelConfig().apply {
            transducer = OfflineTransducerModelConfig().apply {
                encoder = File(directory, ModelManifest.encoder.name).absolutePath
                decoder = File(directory, ModelManifest.decoder.name).absolutePath
                joiner = File(directory, ModelManifest.joiner.name).absolutePath
            }
            tokens = File(directory, ModelManifest.tokens.name).absolutePath
            numThreads = THREADS
            provider = "cpu"
            modelType = "nemo_transducer"
        }
        return OfflineRecognizerConfig().apply {
            modelConfig = model
            decodingMethod = "greedy_search"
        }
    }

    private companion object {
        const val THREADS = 6
        const val READ_CHUNK_SAMPLES = 5 * WavFormat.SAMPLE_RATE
    }
}
