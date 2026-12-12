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
class HistoryKeepingTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>) = ControllerHarness(this, folder.root, focus)

    @Test
    fun aTypedDictationIsKeptAsTyped() = runTest {
        val h = harness(listOf(FakeTarget("x", app = "io.example.notes")))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        val kept = h.history.recent().single()
        assertEquals("one two three", kept.text)
        assertEquals("io.example.notes", kept.app)
        assertEquals(BubbleState.Landed(3, true), h.state)
    }

    @Test
    fun aDictationThatDidNotTypeIsKeptAndLandsUntyped() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val a = h.recordTake(1)

        x.focused = false
        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        assertEquals(BubbleState.Landed(3, false), h.state)
        assertEquals("one two three", h.history.recent().first().text)
    }

    @Test
    fun aTakeWithNoFocusedFieldLandsUntypedAndIsKeptWithAppNull() = runTest {
        val h = harness(listOf(null))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("left with no field"))
        runCurrent()

        assertEquals(BubbleState.Landed(4, false), h.state)
        val kept = h.history.recent().single()
        assertEquals("left with no field", kept.text)
        assertNull(kept.app)
    }

    @Test
    fun aDictationIntoASecretFieldIsNeverKeptTypedOrNot() = runTest {
        val typedSecret = FakeTarget("typed", isSecret = true)
        val lostSecret = FakeTarget("lost", isSecret = true)
        val h = harness(listOf(typedSecret, lostSecret))
        val a = h.recordTake(1)
        h.transcriber.resolve(a, Result.success("hunter two"))
        runCurrent()
        assertEquals(BubbleState.Landed(2, true), h.state)

        val b = h.recordTake(2)
        lostSecret.focused = false
        h.transcriber.resolve(b, Result.success("hunter three"))
        runCurrent()

        assertEquals(BubbleState.Landed(2, false), h.state)
        assertTrue(h.history.recent().isEmpty())
    }

    @Test
    fun aTypedTakeIsOnlyInserted() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        assertEquals(listOf<InsertEvent>(InsertEvent.Insert("one two three", x)), h.inserter.log)
    }

    @Test
    fun aHistoryThatCannotWriteJamsStorageFullAndTheNextTakeIsStillProcessed() = runTest {
        val x = FakeTarget("x")
        val y = FakeTarget("y")
        val h = harness(listOf(x, y))
        val historyDirectory = File(folder.root, "history")
        assertTrue(historyDirectory.setWritable(false))
        try {
            val a = h.recordTake(1)
            h.transcriber.resolve(a, Result.success("one two three"))
            runCurrent()
            assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
            assertEquals(0, h.controller.pending.value)
            assertFalse(a.exists())

            val b = h.recordTake(2)
            h.transcriber.resolve(b, Result.success("four five"))
            runCurrent()
            assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
            assertEquals(0, h.controller.pending.value)
            assertEquals(
                listOf<InsertEvent>(InsertEvent.Insert("one two three", x), InsertEvent.Insert("four five", y)),
                h.inserter.log,
            )
        } finally {
            historyDirectory.setWritable(true)
        }
    }

    @Test
    fun anUntypedDictationOnceSeenLetsTheNextTapRecord() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val a = h.recordTake(1)
        x.focused = false
        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        h.controller.untypedSeen()

        assertEquals(BubbleState.Idle, h.state)
        assertEquals("one two three", h.history.recent().first().text)
        h.controller.tap()
        assertTrue(h.state is BubbleState.Starting)
    }

    @Test
    fun seeingTheUntypedDictationLeavesATypedLandingAlone() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val a = h.recordTake(1)
        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        h.controller.untypedSeen()

        assertEquals(BubbleState.Landed(3, true), h.state)
    }

    @Test
    fun theDictationIsWrittenOnTheStorageContextAndLandsOnlyAfter() = runTest {
        val storage = HeldDispatcher()
        val h = ControllerHarness(this, folder.root, listOf(FakeTarget("x")), storage = storage)
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("one two"))
        runCurrent()

        assertEquals(1, storage.waiting)
        assertTrue(h.history.recent().isEmpty())
        assertFalse(h.state is BubbleState.Landed)
        storage.release()
        runCurrent()
        assertEquals("one two", h.history.recent().single().text)
        assertEquals(BubbleState.Landed(2, true), h.state)
    }

    @Test
    fun withRetentionOffOnlyTheUntypedLandingStaysRecent() = runTest {
        val x = FakeTarget("x")
        val h = ControllerHarness(this, folder.root, listOf(x, x), retention = Retention.Off)
        val a = h.recordTake(1)
        h.transcriber.resolve(a, Result.success("typed words"))
        runCurrent()
        assertEquals(BubbleState.Landed(2, true), h.state)
        assertTrue(h.history.recent().isEmpty())

        val b = h.recordTake(2)
        x.focused = false
        h.transcriber.resolve(b, Result.success("lost words"))
        runCurrent()

        assertEquals(BubbleState.Landed(2, false), h.state)
        assertEquals(listOf("lost words"), h.history.recent().map { it.text })
    }
}
