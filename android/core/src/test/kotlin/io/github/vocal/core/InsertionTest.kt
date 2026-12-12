package io.github.vocal.core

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
class InsertionTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>, insertLands: Boolean = true) =
        ControllerHarness(this, folder.root, focus, insertLands = insertLands)

    @Test
    fun stopTypesIntoCapturedTarget() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        assertEquals(BubbleState.Landed(3, true), h.state)
        assertEquals(
            listOf<InsertEvent>(InsertEvent.Insert("one two three", x)),
            h.inserter.log,
        )
        assertFalse(a.exists())
        assertNull(h.store.failedTake())
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun targetLostWhileReadingLandsUntyped() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val a = h.recordTake(1)

        x.focused = false
        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        assertEquals(BubbleState.Landed(3, false), h.state)
        assertTrue(h.inserter.log.isEmpty())
        assertFalse(a.exists())
    }

    @Test
    fun insertThatDoesNotStickLandsUntyped() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x), insertLands = false)
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("one two three"))
        runCurrent()

        assertEquals(BubbleState.Landed(3, false), h.state)
        assertEquals(
            listOf<InsertEvent>(InsertEvent.Insert("one two three", x)),
            h.inserter.log,
        )
        assertFalse(a.exists())
    }

    @Test
    fun noTargetAtStopLandsUntyped() = runTest {
        val h = harness(listOf(null))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("left on the clipboard"))
        runCurrent()

        assertEquals(BubbleState.Landed(4, false), h.state)
        assertTrue(h.inserter.log.isEmpty())
        assertEquals(0, h.focus.unconsumed)
    }

    @Test
    fun emptyTranscriptIsNothingHeard() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        val a = h.recordTake(1)

        h.transcriber.resolve(a, Result.success("  "))
        runCurrent()

        assertEquals(BubbleState.NothingHeard, h.state)
        assertTrue(h.inserter.log.isEmpty())
        assertFalse(a.exists())
        assertNull(h.store.failedTake())
    }

    @Test
    fun takeFileGoneBeforeItLandsJamsStorageFullAfterTyping() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val a = h.recordTake(1)
        assertTrue(a.delete())

        h.transcriber.resolve(a, Result.success("typed fine"))
        runCurrent()

        assertEquals(
            listOf<InsertEvent>(InsertEvent.Insert("typed fine", x)),
            h.inserter.log,
        )
        assertEquals(BubbleState.Jammed(Jam.StorageFull), h.state)
    }
}
