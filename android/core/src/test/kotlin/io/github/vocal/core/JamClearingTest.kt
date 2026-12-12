package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class JamClearingTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(
        focus: List<FocusTarget?>,
        readiness: FakeReadiness = FakeReadiness(micGranted = true, modelInstalled = true, downloadFailed = false),
    ) = ControllerHarness(this, folder.root, focus, readiness = readiness)

    @Test
    fun clearingTheShownJamRests() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = false, modelInstalled = true, downloadFailed = false))
        h.tapAndSettle()

        h.controller.clear(Jam.MicAccessOff)

        assertEquals(BubbleState.Idle, h.state)
    }

    @Test
    fun progressWithTheMicGrantedClearsMicAccessOff() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = false, modelInstalled = true, downloadFailed = false))
        h.tapAndSettle()
        assertEquals(BubbleState.Jammed(Jam.MicAccessOff), h.state)

        h.controller.progressSeen(SetupProgress(micGranted = true, serviceOn = false, unrestricted = false))

        assertEquals(BubbleState.Idle, h.state)
    }

    @Test
    fun progressWithoutTheMicLeavesTheJam() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = false, modelInstalled = true, downloadFailed = false))
        h.tapAndSettle()

        h.controller.progressSeen(SetupProgress(micGranted = false, serviceOn = true, unrestricted = true))

        assertEquals(BubbleState.Jammed(Jam.MicAccessOff), h.state)
    }

    @Test
    fun clearingAnotherJamLeavesTheShownOneAlone() = runTest {
        val h = harness(emptyList(), FakeReadiness(micGranted = true, modelInstalled = false, downloadFailed = false))
        h.tapAndSettle()

        h.controller.clear(Jam.MicAccessOff)

        assertEquals(BubbleState.Jammed(Jam.ModelMissing), h.state)
    }

    @Test
    fun clearingAJamRestsOnAKeptTake() = runTest {
        val h = harness(emptyList())
        h.startListening(1)
        h.recorder.interrupt(Interruption.StorageFull)
        runCurrent()
        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)

        h.controller.clear(Jam.StorageFull)

        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
    }

    @Test
    fun clearingStorageFullWhileTheStoreIsStillUnreadableJamsAgainUntilItReads() = runTest {
        val h = harness(emptyList())
        h.startListening(1)
        h.recorder.interrupt(Interruption.StorageFull)
        runCurrent()
        val takes = checkNotNull(h.store.failedTake()).parentFile
        assertTrue(takes.deleteRecursively())

        h.controller.clear(Jam.StorageFull)
        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)

        assertTrue(takes.mkdirs())
        h.controller.clear(Jam.StorageFull)
        assertEquals(BubbleState.Idle, h.state)

        h.tapAndSettle()
        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun clearingModelMissingLeavesATakeKeptForTheModelRetryable() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val a = h.recordTake(1)
        h.transcriber.resolve(a, Result.failure(ModelMissingException()))
        runCurrent()
        assertEquals(BubbleState.Jammed(Jam.ModelMissing), h.state)

        h.controller.clear(Jam.ModelMissing)

        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
    }
}
