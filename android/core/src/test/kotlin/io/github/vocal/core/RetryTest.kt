package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class RetryTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>, failedTakeKept: Boolean = false) =
        ControllerHarness(this, folder.root, focus, failedTakeKept = failedTakeKept)

    @Test
    fun transcriptionRetriesOnceThenKeepsTake() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val a = h.recordTake(1)

        h.failBothAttempts(a)
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
        assertEquals(listOf(a, a), h.transcriber.calls)
        h.assertKeptAsFailed(a)
        assertTrue(h.inserter.log.isEmpty())
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun automaticRetrySucceedsWithoutShowingAJam() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val seen = mutableListOf<BubbleState>()
        backgroundScope.launch(UnconfinedTestDispatcher(testScheduler)) { h.controller.state.toList(seen) }
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.failure(FakeFailure()))
        h.transcriber.resolve(a, Result.success("second pass"))
        runCurrent()

        assertEquals(listOf(a, a), h.transcriber.calls)
        assertEquals(BubbleState.Landed(2, true), h.state)
        assertFalse(seen.any { it is BubbleState.Jammed })
        assertNull(h.store.failedTake())
        assertFalse(a.exists())
    }

    @Test
    fun tapOnFailedRetriesKeptTake() = runTest {
        val x = FakeTarget("x")
        val y = FakeTarget("y")
        val h = harness(listOf(x, y))
        val a = h.recordTake(1)
        h.failBothAttempts(a)
        runCurrent()
        val failed = assertNotNull(h.store.failedTake())

        h.tapAndSettle()
        assertEquals(BubbleState.Reading(null), h.state)
        assertEquals(1, h.controller.pending.value)
        assertEquals(1, h.recorder.startedFiles.size)

        h.transcriber.resolve(failed, Result.success("second time lucky"))
        runCurrent()

        assertEquals(listOf(a, a, failed), h.transcriber.calls)
        assertEquals(
            listOf<InsertEvent>(InsertEvent.Insert("second time lucky", y)),
            h.inserter.log,
        )
        assertEquals(BubbleState.Landed(3, true), h.state)
        assertNull(h.store.failedTake())
        assertFalse(failed.exists())
        assertEquals(0, h.focus.unconsumed)
    }

    @Test
    fun aFailedTakeKeptFromBeforeIsRetriedOnTap() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x), failedTakeKept = true)
        val failed = assertNotNull(h.store.failedTake())

        h.tapAndSettle()
        h.transcriber.resolve(failed, Result.success("words kept"))
        runCurrent()

        assertEquals(BubbleState.Landed(2, true), h.state)
        assertNull(h.store.failedTake())
        assertTrue(h.recorder.startedFiles.isEmpty())
    }

    @Test
    fun failedManualRetryDiscardsTakeSoNextTapRecords() = runTest {
        val h = harness(listOf(FakeTarget("x"), FakeTarget("y")))
        val a = h.recordTake(1)
        h.failBothAttempts(a)
        runCurrent()
        val failed = assertNotNull(h.store.failedTake())

        h.tapAndSettle()
        h.failBothAttempts(failed)
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
        assertEquals(listOf(a, a, failed, failed), h.transcriber.calls)
        assertNull(h.store.failedTake())
        assertFalse(failed.exists())

        h.tapAndSettle()

        assertEquals(2, h.recorder.startedFiles.size)
        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun storageFullTakeWhoseRetryFailsLetsTheNextTapRecord() = runTest {
        val h = harness(listOf(null))
        h.startListening(1)
        h.recorder.interrupt(Interruption.StorageFull)
        runCurrent()
        val kept = assertNotNull(h.store.failedTake())
        h.controller.clear(Jam.StorageFull)
        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)

        h.tapAndSettle()
        h.failBothAttempts(kept)
        runCurrent()
        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
        assertNull(h.store.failedTake())

        h.tapAndSettle()

        assertEquals(2, h.recorder.startedFiles.size)
        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun retryWhenTheKeptTakeCannotBeListedJamsStorageFull() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val a = h.recordTake(1)
        h.failBothAttempts(a)
        runCurrent()
        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
        assertTrue(a.parentFile.deleteRecursively())

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun modelMissingIsNotRetried() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.failure(ModelMissingException()))
        runCurrent()

        assertEquals(listOf(a), h.transcriber.calls)
        assertEquals(BubbleState.Jammed(Jam.ModelMissing), h.state)
        h.assertKeptAsFailed(a)
    }

    @Test
    fun retryWhoseFileIsGoneRestsWithNothingToRetry() = runTest {
        val h = harness(listOf(FakeTarget("x"), FakeTarget("y")))
        val a = h.recordTake(1)
        h.failBothAttempts(a)
        runCurrent()
        val failed = assertNotNull(h.store.failedTake())

        h.controller.tap()
        assertTrue(failed.delete())
        runCurrent()

        assertEquals(BubbleState.Idle, h.state)
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun aRecordingStartedWhileTheRetryIsReadDoesNotRetryAgain() = runTest {
        val h = harness(listOf(FakeTarget("x"), FakeTarget("y"), FakeTarget("z")))
        val a = h.recordTake(1)
        h.failBothAttempts(a)
        runCurrent()
        val failed = assertNotNull(h.store.failedTake())

        h.tapAndSettle()
        h.tapAndSettle()

        assertEquals(2, h.recorder.startedFiles.size)
        assertTrue(h.state is BubbleState.Listening)
        assertEquals(listOf(a, a, failed), h.transcriber.calls)
    }
}
