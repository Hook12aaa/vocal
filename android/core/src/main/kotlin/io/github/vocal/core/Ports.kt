package io.github.vocal.core

import java.io.File

interface Recorder {
    suspend fun start(take: TakeId, file: File, onLevel: (Float) -> Unit, onInterruption: (Interruption) -> Unit): MicRoute

    suspend fun stop()
}

enum class MicRoute { Chosen, PhoneBecauseChosenAbsent, Phone }

enum class Interruption { SwitchedToPhoneMic, StorageFull }

interface Transcriber {
    suspend fun transcribe(audio: TakeAudio): String
}

interface Focus {
    fun current(): FocusTarget?
}

interface Inserter {
    suspend fun insert(text: String, into: FocusTarget): Boolean
}

interface Readiness {
    val micGranted: Boolean
    val modelInstalled: Boolean
    val downloadFailed: Boolean
}
