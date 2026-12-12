package io.github.vocal.core

import java.io.IOException
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class DictationController(
    recorder: Recorder,
    transcriber: Transcriber,
    private val focus: Focus,
    inserter: Inserter,
    private val store: TakeStore,
    history: DictationHistory,
    private val readiness: Readiness,
    private val scope: CoroutineScope,
    storage: CoroutineContext,
) {
    private class Recording(val audio: TakeAudio.Recorded) {
        val id: TakeId get() = audio.id
        lateinit var started: Deferred<StartResult>
        var inputRunning = false
        var level = 0f
        val storageFull = AtomicBoolean(false)

        val liveState: BubbleState
            get() = if (inputRunning) BubbleState.Listening(level, id) else BubbleState.Starting(id)
    }

    private val board = OutcomeBoard(store)

    private val _state = MutableStateFlow(board.resting())
    val state: StateFlow<BubbleState> = _state.asStateFlow()

    private val _pending = MutableStateFlow(0)
    internal val pending: StateFlow<Int> = _pending.asStateFlow()

    private var recording: Recording? = null

    private val pipelineDelegate = object : TakePipelineDelegate {
        override fun takeQueued(showing: BubbleState) {
            _pending.value += 1
            present(showing)
        }

        override fun takeLeftQueue() {
            _pending.value -= 1
        }

        override fun present(state: BubbleState) {
            if (recording == null) _state.value = state
        }

        override fun concluded(conclusion: TakeConclusion) {
            conclude(conclusion)
        }
    }

    private val sequence = RecorderSequence(recorder, scope)
    private val filing = TakeFiling(store)
    private val pipeline = TakePipeline(transcriber, inserter, filing, history, storage, pipelineDelegate, scope)
    private val notices = NoticeHold(scope)

    fun tap() {
        val current = recording
        when {
            current != null -> stop(current)
            _state.value == BubbleState.Jammed(Jam.TranscriptionFailed) -> retryFailedTake()
            else -> startRecording()
        }
    }

    fun stopIfRecording() {
        recording?.let(::stop)
    }

    suspend fun settled() {
        sequence.settled()
    }

    fun untypedSeen() {
        val landed = _state.value as? BubbleState.Landed ?: return
        if (recording != null || landed.typed) return
        rest()
    }

    fun progressSeen(progress: SetupProgress) {
        if (progress.micGranted) clear(Jam.MicAccessOff)
    }

    fun clear(jam: Jam) {
        board.forget(jam)
        if (recording != null || _state.value != BubbleState.Jammed(jam)) return
        rest()
    }

    private fun retryFailedTake() {
        if (pipeline.retryQueued) return
        val failed = try {
            store.failedTake()
        } catch (failure: IOException) {
            settle(BubbleState.Jammed(failure.jam()))
            return
        }
        if (failed == null) {
            startRecording()
            return
        }
        pipeline.enqueueRetry(TakeAudio.Kept(failed), focus.current())
    }

    private fun startRecording() {
        if (!readiness.micGranted) {
            settle(BubbleState.Jammed(Jam.MicAccessOff))
            return
        }
        if (!readiness.modelInstalled) {
            settle(BubbleState.Jammed(if (readiness.downloadFailed) Jam.DownloadFailed else Jam.ModelMissing))
            return
        }
        val id = TakeId(UUID.randomUUID())
        val take = Recording(TakeAudio.Recorded(id, store.takeFile(id)))
        recording = take
        _state.value = BubbleState.Starting(id)
        take.started = sequence.start(
            take.audio,
            onLevel = { level -> scope.launch { receive(level, take) } },
            onInterruption = { interruption ->
                if (interruption == Interruption.StorageFull) take.storageFull.set(true)
                scope.launch { interrupted(interruption, take) }
            },
        )
        scope.launch {
            when (val started = take.started.await()) {
                is StartResult.Running -> inputRunning(take, started.route)
                is StartResult.Failed -> startFailed(take, started.jam)
            }
        }
    }

    private fun startFailed(take: Recording, jam: Jam) {
        if (recording !== take) return
        recording = null
        conclude(filing.concludeAfter(take.audio, RecorderOutcome.StartFailed(jam)))
    }

    private fun inputRunning(take: Recording, route: MicRoute) {
        if (recording !== take) return
        take.inputRunning = true
        if (route == MicRoute.PhoneBecauseChosenAbsent) {
            show(Notice.UsingPhoneMic, take)
        } else {
            showLive()
        }
    }

    private fun showLive() {
        val take = recording ?: return
        if (notices.notice(over = take.id) != null) return
        _state.value = take.liveState
    }

    private fun receive(level: Float, take: Recording) {
        if (recording !== take || !take.inputRunning) return
        take.level = level
        val notice = notices.notice(over = take.id)
        if (notice != null) {
            _state.value = BubbleState.Noticed(notice, level, take.id)
        } else {
            showLive()
        }
    }

    private fun interrupted(interruption: Interruption, take: Recording) {
        if (recording !== take) return
        when (interruption) {
            Interruption.SwitchedToPhoneMic -> show(Notice.SwitchedToPhoneMic, take)
            Interruption.StorageFull -> end(take)
        }
    }

    private fun show(notice: Notice, take: Recording) {
        notices.show(notice, over = take.id) { if (recording === take) showLive() }
        _state.value = BubbleState.Noticed(notice, null, take.id)
    }

    private fun stop(take: Recording) {
        recording = null
        pipeline.enqueueRecorded(take.audio, focus.current(), finalise(take))
    }

    private fun end(take: Recording) {
        recording = null
        val finalised = finalise(take)
        scope.launch {
            finalised.await()
            conclude(filing.concludeAfter(take.audio, RecorderOutcome.StorageFull))
        }
    }

    private fun finalise(take: Recording): Deferred<RecorderOutcome> =
        sequence.finalise(take.started) { take.storageFull.get() }

    private fun settle(outcome: BubbleState) {
        board.remember(outcome)
        if (recording != null) return
        _state.value = board.summary(_pending.value == 0, outcome)
    }

    private fun conclude(conclusion: TakeConclusion) {
        settle(
            when (conclusion) {
                is TakeConclusion.Showing -> conclusion.state
                TakeConclusion.Resting -> board.resting()
            },
        )
    }

    private fun rest() {
        _state.value = board.resting()
    }
}
