package io.github.vocal.core

import java.io.File
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class StorageFullTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>) = ControllerHarness(this, folder.root, focus)

    @Test
    fun writeFailedKeepsWrittenAudio() = runTest {
        val h = harness(emptyList())
        val (_, a) = h.startListening(1)

        h.recorder.interrupt(Interruption.StorageFull)
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
        assertEquals(1, h.recorder.stopCount)
        h.assertKeptAsFailed(a)
        assertEquals(0, h.controller.pending.value)
        assertTrue(h.transcriber.calls.isEmpty())
    }

    @Test
    fun storageFullWhileStoppingKeepsWrittenAudio() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.interruptionWhileStopping = Interruption.StorageFull
        val a = h.recordTake(1)
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
        h.assertKeptAsFailed(a)
        assertEquals(0, h.controller.pending.value)
        assertTrue(h.transcriber.calls.isEmpty())
        assertTrue(h.inserter.log.isEmpty())
    }

    @Test
    fun storageFullWhoseAudioCannotBeKeptStillJamsStorageFull() = runTest {
        val h = harness(emptyList())
        val (id, a) = h.startListening(1)
        val blocking = h.store.failedTakeFile(id)
        assertTrue(blocking.mkdir())
        assertTrue(File(blocking, "occupied").createNewFile())

        h.recorder.interrupt(Interruption.StorageFull)
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
        assertTrue(a.exists())
        assertEquals(1, h.recorder.stopCount)
    }

    @Test
    fun fullStorageAtStartJamsStorageFullAndNextTapRecords() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.storageFullAtStart = true

        h.tapAndSettle()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
        assertFalse(h.recorder.startedFiles.single().exists())
        assertNull(h.store.failedTake())
        assertEquals(0, h.recorder.stopCount)

        h.recorder.storageFullAtStart = false
        h.controller.clear(Jam.StorageFull)
        h.tapAndSettle()

        assertTrue(h.state is BubbleState.Listening)
    }

    @Test
    fun fullStorageAtStartAfterStopJamsStorageFullWithoutReading() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.storageFullAtStart = true

        h.controller.tap()
        h.controller.tap()
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
        assertTrue(h.transcriber.calls.isEmpty())
        assertFalse(h.recorder.startedFiles.single().exists())
        assertNull(h.store.failedTake())
        assertEquals(0, h.controller.pending.value)
    }
}
