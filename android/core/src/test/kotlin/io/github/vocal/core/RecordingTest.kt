package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertNull
import kotlin.test.assertFalse
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class RecordingTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(
        focus: List<FocusTarget?>,
        readiness: FakeReadiness = FakeReadiness(micGranted = true, modelInstalled = true, downloadFailed = false),
        failedTakeKept: Boolean = false,
    ) = ControllerHarness(this, folder.root, focus, readiness = readiness, failedTakeKept = failedTakeKept)

    @Test
    fun firstTapStartsOnlyAfterRecorderRuns() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.holdStart()

        h.controller.tap()
        val starting = h.state as BubbleState.Starting
        runCurrent()
        assertEquals(1, h.recorder.startedFiles.size)
        assertEquals(starting, h.state)

        h.recorder.confirmInputRunning()
        runCurrent()
        assertEquals(BubbleState.Listening(0f, starting.take), h.state)
    }

    @Test
    fun levelsBeforeTheMicIsLiveDoNotTurnOnListening() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.holdStart()
        h.tapAndSettle()
        val starting = h.state as BubbleState.Starting

        h.recorder.emit(0.8f)
        runCurrent()
        assertEquals(starting, h.state)

        h.recorder.confirmInputRunning()
        runCurrent()
        assertEquals(BubbleState.Listening(0f, starting.take), h.state)
        h.recorder.emit(0.3f)
        runCurrent()
        assertEquals(BubbleState.Listening(0.3f, starting.take), h.state)
    }

    @Test
    fun recordingWritesToTheStoreFileForItsTake() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val (id, file) = h.startListening(1)
        assertEquals(h.store.takeFile(id), file)
        assertEquals(listOf(id), h.recorder.startedTakes)

        h.tapAndSettle()
        assertEquals(BubbleState.Reading(id), h.state)
        assertEquals(1, h.controller.pending.value)
        assertEquals(1, h.recorder.stopCount)
    }

    @Test
    fun secondStartWaitsForTheFirstStopToFinish() = runTest {
        val h = harness(listOf(FakeTarget("x"), FakeTarget("y")))
        h.recorder.holdStop()
        h.recordTake(1)

        h.tapAndSettle()
        assertEquals(1, h.recorder.startedFiles.size)
        assertTrue(h.state is BubbleState.Starting)

        h.recorder.releaseStop()
        runCurrent()
        assertEquals(2, h.recorder.startedFiles.size)
        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun startsAtOnceWhileAnEarlierTakeIsRead() = runTest {
        val h = harness(listOf(FakeTarget("x"), FakeTarget("y")))
        val a = h.recordTake(1)
        assertEquals(listOf(a), h.transcriber.calls)

        h.startListening(2)
        assertEquals(1, h.controller.pending.value)

        h.transcriber.resolve(a, Result.success(""))
        runCurrent()
        assertEquals(0, h.controller.pending.value)
        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun micAccessOffJamsWithoutRecording() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = false, modelInstalled = true, downloadFailed = false))

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.MicAccessOff), h.state)
        assertTrue(h.recorder.startedFiles.isEmpty())
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun modelNotInstalledJams() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = true, modelInstalled = false, downloadFailed = false))

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.ModelMissing), h.state)
        assertTrue(h.recorder.startedFiles.isEmpty())
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun modelNotInstalledAfterAFailedDownloadJamsDownloadFailed() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = true, modelInstalled = false, downloadFailed = true))

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.DownloadFailed), h.state)
        assertTrue(h.recorder.startedFiles.isEmpty())
    }

    @Test
    fun tapWhileShowingASetupJamTriesToRecordAgain() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = false, modelInstalled = true, downloadFailed = false))
        h.tapAndSettle()
        assertEquals(BubbleState.Jammed(Jam.MicAccessOff), h.state)

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.MicAccessOff), h.state)
        assertTrue(h.recorder.startedFiles.isEmpty())
    }

    @Test
    fun aFailedTakeKeptFromBeforeRestsOnTryAgain() = runTest {
        val h = harness(emptyList(), failedTakeKept = true)
        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
    }

    @Test
    fun startFailureJamsMicBusyAndNextTapRecords() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.failStart = true

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.MicBusy), h.state)
        val written = h.recorder.startedFiles.single()
        assertFalse(written.exists())
        assertNull(h.store.failedTake())
        assertEquals(0, h.recorder.stopCount)
        assertEquals(0, h.controller.pending.value)

        h.recorder.failStart = false
        h.tapAndSettle()

        assertEquals(2, h.recorder.startedFiles.size)
        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun startFailureAfterStopJamsMicBusyWithoutReading() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.failStart = true

        h.controller.tap()
        h.controller.tap()
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.MicBusy), h.state)
        assertTrue(h.transcriber.calls.isEmpty())
        assertEquals(0, h.recorder.stopCount)
        assertFalse(h.recorder.startedFiles.single().exists())
        assertNull(h.store.failedTake())
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun stopFailureKeepsAudioAndJamsMicBusy() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.failStop = true

        val a = h.recordTake(1)

        assertEquals(BubbleState.Jammed(Jam.MicBusy), h.state)
        h.assertKeptAsFailed(a)
        assertTrue(h.transcriber.calls.isEmpty())
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun settledWaitsForAStartStillPending() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.holdStart()
        h.tapAndSettle()
        val settling = launch { h.controller.settled() }
        runCurrent()
        assertFalse(settling.isCompleted)

        h.recorder.confirmInputRunning()
        runCurrent()

        assertTrue(settling.isCompleted)
    }

    @Test
    fun stopIfRecordingStopsOnlyARecordingTake() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.controller.stopIfRecording()
        runCurrent()
        assertEquals(BubbleState.Idle, h.state)
        assertTrue(h.recorder.startedFiles.isEmpty())

        h.startListening(1)
        h.recorder.holdStop()
        h.recorder.interrupt(Interruption.StorageFull)
        runCurrent()
        h.controller.stopIfRecording()
        runCurrent()
        assertEquals(1, h.recorder.startedFiles.size)
        assertEquals(1, h.recorder.stopCount)

        h.recorder.releaseStop()
        runCurrent()
        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)

        h.startListening(2)
        h.controller.stopIfRecording()
        runCurrent()
        assertEquals(2, h.recorder.stopCount)
        assertTrue(h.state is BubbleState.Reading)
    }
}
