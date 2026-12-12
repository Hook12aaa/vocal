package io.github.vocal.audio

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioRouting
import android.media.MediaRecorder
import io.github.vocal.core.InputMic
import io.github.vocal.core.Interruption
import io.github.vocal.core.MicChoice
import io.github.vocal.core.MicRoute
import io.github.vocal.core.ReadAhead
import io.github.vocal.core.ReadAheadFeed
import io.github.vocal.core.Recorder
import io.github.vocal.core.TakeId
import io.github.vocal.core.WavFormat
import io.github.vocal.core.WavTakeWriter
import io.github.vocal.service.ForegroundGate
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.withContext

class MicRecorder(
    private val context: Context,
    private val inputMics: InputMics,
    private val micPreference: MicPreference,
    private val gate: ForegroundGate,
    private val readAhead: ReadAhead,
    private val feedScope: CoroutineScope,
) : Recorder {
    private companion object {
        const val CHANNEL = AudioFormat.CHANNEL_IN_MONO
        const val ENCODING = AudioFormat.ENCODING_PCM_16BIT
    }

    @Volatile private var capture: MicCapture? = null

    override suspend fun start(take: TakeId, file: File, onLevel: (Float) -> Unit, onInterruption: (Interruption) -> Unit): MicRoute =
        withContext(Dispatchers.IO) {
            check(capture == null) { "a take is already recording" }
            check(context.micGranted()) { "microphone permission is off" }
            val connected = inputMics.connected()
            val chosenKey = micPreference.chosenKey
            val chosen = MicChoice.resolve(chosenKey, connected.keys.toList())
            val writer = WavTakeWriter(file)
            val feed = ReadAheadFeed(take, readAhead, feedScope)
            val started = openCapture(chosen, connected, writer, feed, onLevel, onInterruption)
            beginOrUnwind(started)
            capture = started
            MicChoice.route(chosenKey, chosen)
        }

    override suspend fun stop() {
        val running = checkNotNull(capture) { "no take is recording" }
        capture = null
        try {
            running.end()
        } finally {
            gate.leave()
        }
    }

    private suspend fun openCapture(
        chosen: InputMic?,
        connected: Map<InputMic, AudioDeviceInfo>,
        writer: WavTakeWriter,
        feed: ReadAheadFeed,
        onLevel: (Float) -> Unit,
        onInterruption: (Interruption) -> Unit,
    ): MicCapture =
        try {
            gate.enter()
            MicCapture(
                openRecord(chosen?.let(connected::getValue)),
                writer,
                feed,
                chosen?.let { chosenMicWatch(it, onInterruption) },
                onLevel,
                onInterruption,
            )
        } catch (failure: Exception) {
            gate.leave()
            withContext(NonCancellable) { feed.abandon() }
            try {
                writer.close()
            } catch (closeFailure: Exception) {
                failure.addSuppressed(closeFailure)
            }
            throw failure
        }

    private suspend fun beginOrUnwind(started: MicCapture) {
        try {
            started.begin()
        } catch (failure: Exception) {
            withContext(NonCancellable) {
                try {
                    started.end()
                } catch (endFailure: Exception) {
                    if (endFailure !== failure) failure.addSuppressed(endFailure)
                }
            }
            gate.leave()
            throw failure
        }
    }

    private fun openRecord(device: AudioDeviceInfo?): AudioRecord {
        check(context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            "microphone permission is off"
        }
        val minBuffer = AudioRecord.getMinBufferSize(WavFormat.SAMPLE_RATE, CHANNEL, ENCODING)
        check(minBuffer > 0) { "no AudioRecord buffer size for 16 kHz mono PCM16: $minBuffer" }
        val record = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, WavFormat.SAMPLE_RATE, CHANNEL, ENCODING, minBuffer * 2)
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            error("AudioRecord did not initialise")
        }
        if (device != null && !record.setPreferredDevice(device)) {
            record.release()
            error("AudioRecord refused ${device.productName}")
        }
        return record
    }

    private fun chosenMicWatch(chosen: InputMic, onInterruption: (Interruption) -> Unit): AudioRouting.OnRoutingChangedListener {
        var switched = false
        return AudioRouting.OnRoutingChangedListener {
            if (!switched && chosen !in inputMics.connected()) {
                switched = true
                onInterruption(Interruption.SwitchedToPhoneMic)
            }
        }
    }
}
