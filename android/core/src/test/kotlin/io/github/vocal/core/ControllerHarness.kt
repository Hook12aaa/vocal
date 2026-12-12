package io.github.vocal.core

import java.io.File
import java.util.UUID
import kotlin.coroutines.CoroutineContext
import kotlin.coroutines.EmptyCoroutineContext
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent

@OptIn(ExperimentalCoroutinesApi::class)
class ControllerHarness(
    private val test: TestScope,
    root: File,
    focus: List<FocusTarget?>,
    readiness: FakeReadiness = FakeReadiness(micGranted = true, modelInstalled = true, downloadFailed = false),
    route: MicRoute = MicRoute.Phone,
    insertLands: Boolean = true,
    failedTakeKept: Boolean = false,
    storage: CoroutineContext = EmptyCoroutineContext,
    retention: Retention = Retention.OneDay,
) {
    val recorder = FakeRecorder(route)
    val transcriber = FakeTranscriber()
    val inserter = FakeInserter(insertLands)
    val focus = FakeFocus(focus)
    val store = TakeStore(File(root, "takes"))
    val history = DictationHistory(File(root, "history"), { 1_000L }, { retention })
    val controller: DictationController

    init {
        if (failedTakeKept) {
            val earlier = TakeId(UUID.randomUUID())
            store.takeFile(earlier).writeBytes(byteArrayOf(1))
            store.markFailed(earlier)
        }
        controller = DictationController(
            recorder, transcriber, this.focus, inserter, store, history, readiness, test.backgroundScope, storage,
        )
    }

    val state: BubbleState get() = controller.state.value

    fun tapAndSettle() {
        controller.tap()
        test.runCurrent()
    }

    fun recordTake(number: Int): File {
        tapAndSettle()
        val file = recorder.startedFiles[number - 1]
        tapAndSettle()
        return file
    }

    fun startListening(number: Int): Pair<TakeId, File> {
        controller.tap()
        val starting = state as BubbleState.Starting
        test.runCurrent()
        assertEquals(BubbleState.Listening(0f, starting.take), state)
        return starting.take to recorder.startedFiles[number - 1]
    }

    fun assertKeptAsFailed(take: File) {
        val index = recorder.startedFiles.indexOf(take)
        assertTrue(index >= 0, "$take was never started by the recorder")
        val id = recorder.startedTakes[index]
        assertEquals(store.failedTakeFile(id), store.failedTake())
    }

    fun failBothAttempts(file: File) {
        transcriber.resolve(file, Result.failure(FakeFailure()))
        transcriber.resolve(file, Result.failure(FakeFailure()))
    }
}
