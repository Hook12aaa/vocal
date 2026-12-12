package io.github.vocal.core

import java.io.File
import java.io.IOException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.completeWith

class FakeFailure : Exception()

class FakeTarget(
    private val name: String,
    override val app: String? = "io.example.app",
    override val isSecret: Boolean = false,
) : FocusTarget {
    var focused = true

    override fun isStillFocused(): Boolean = focused

    override fun toString(): String = name
}

class FakeRecorder(private val route: MicRoute) : Recorder {
    val startedTakes = mutableListOf<TakeId>()
    val startedFiles = mutableListOf<File>()
    var stopCount = 0
        private set
    var interruptionWhileStopping: Interruption? = null
    var failStart = false
    var storageFullAtStart = false
    var failStop = false
    private var heldStart: CompletableDeferred<Unit>? = null
    private var heldStop: CompletableDeferred<Unit>? = null
    private var onLevel: ((Float) -> Unit)? = null
    private var onInterruption: ((Interruption) -> Unit)? = null

    fun holdStart() {
        heldStart = CompletableDeferred()
    }

    fun confirmInputRunning() {
        checkNotNull(heldStart).complete(Unit)
    }

    fun holdStop() {
        heldStop = CompletableDeferred()
    }

    fun releaseStop() {
        checkNotNull(heldStop).complete(Unit)
    }

    override suspend fun start(take: TakeId, file: File, onLevel: (Float) -> Unit, onInterruption: (Interruption) -> Unit): MicRoute {
        file.writeBytes(RIFF)
        startedTakes += take
        startedFiles += file
        this.onLevel = onLevel
        this.onInterruption = onInterruption
        heldStart?.await()
        if (failStart) throw FakeFailure()
        if (storageFullAtStart) throw StorageFullException(IOException("write failed: ENOSPC (No space left on device)"))
        return route
    }

    override suspend fun stop() {
        stopCount += 1
        heldStop?.await()
        if (failStop) throw FakeFailure()
        interruptionWhileStopping?.let { checkNotNull(onInterruption).invoke(it) }
    }

    fun emit(level: Float) {
        checkNotNull(onLevel).invoke(level)
    }

    fun interrupt(interruption: Interruption) {
        checkNotNull(onInterruption).invoke(interruption)
    }

    private companion object {
        val RIFF = byteArrayOf(0x52, 0x49, 0x46, 0x46)
    }
}

class FakeTranscriber : Transcriber {
    val calls = mutableListOf<File>()
    private val scripted = mutableMapOf<File, ArrayDeque<Result<String>>>()
    private val waiting = mutableMapOf<File, CompletableDeferred<String>>()

    fun resolve(file: File, outcome: Result<String>) {
        val waiter = waiting.remove(file)
        if (waiter != null) {
            waiter.completeWith(outcome)
        } else {
            scripted.getOrPut(file) { ArrayDeque() }.addLast(outcome)
        }
    }

    override suspend fun transcribe(audio: TakeAudio): String {
        val file = audio.file
        calls += file
        val outcome = scripted[file]?.removeFirstOrNull()
        if (outcome != null) return outcome.getOrThrow()
        val waiter = CompletableDeferred<String>()
        waiting[file] = waiter
        return waiter.await()
    }
}

class FakeFocus(answers: List<FocusTarget?>) : Focus {
    private val answers = ArrayDeque(answers)

    val unconsumed: Int get() = answers.size

    override fun current(): FocusTarget? = answers.removeFirst()
}

sealed interface InsertEvent {
    data class Insert(val text: String, val into: FocusTarget) : InsertEvent
}

class FakeInserter(private val insertLands: Boolean) : Inserter {
    val log = mutableListOf<InsertEvent>()

    override suspend fun insert(text: String, into: FocusTarget): Boolean {
        log += InsertEvent.Insert(text, into)
        return insertLands
    }
}

class FakeReadiness(
    override val micGranted: Boolean,
    override val modelInstalled: Boolean,
    override val downloadFailed: Boolean,
) : Readiness
