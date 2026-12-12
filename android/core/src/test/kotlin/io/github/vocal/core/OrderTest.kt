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
class OrderTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>) = ControllerHarness(this, folder.root, focus)

    @Test
    fun takesLandInRecordingOrder() = runTest {
        val x = FakeTarget("x")
        val y = FakeTarget("y")
        val h = harness(listOf(x, y))
        val a = h.recordTake(1)
        val b = h.recordTake(2)
        assertEquals(2, h.controller.pending.value)

        h.transcriber.resolve(b, Result.success("bee two"))
        runCurrent()
        assertEquals(emptyList(), h.inserter.log)

        h.transcriber.resolve(a, Result.success("alpha"))
        runCurrent()

        assertEquals(
            listOf<InsertEvent>(
                InsertEvent.Insert("alpha", x),
                InsertEvent.Insert("bee two", y),
            ),
            h.inserter.log,
        )
        assertEquals(listOf(a, b), h.transcriber.calls)
        assertEquals(BubbleState.Landed(2, true), h.state)
        assertEquals(0, h.controller.pending.value)
    }

    @Test
    fun jamOutranksLandedWhenBothSettle() = runTest {
        val h = harness(listOf(FakeTarget("x"), FakeTarget("y")))
        val a = h.recordTake(1)
        val b = h.recordTake(2)

        h.failBothAttempts(a)
        runCurrent()
        assertTrue(h.state is BubbleState.Reading)
        assertEquals(listOf(a, a, b), h.transcriber.calls)

        h.transcriber.resolve(b, Result.success("bee lands"))
        runCurrent()

        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
        h.assertKeptAsFailed(a)
    }

    @Test
    fun failureDuringALaterRecordingSurfacesAfterTheQueueDrains() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(FakeTarget("w"), x))
        val a = h.recordTake(1)
        val (b, bFile) = h.startListening(2)

        h.failBothAttempts(a)
        runCurrent()
        assertEquals(BubbleState.Listening(0f, b), h.state)

        h.tapAndSettle()
        h.transcriber.resolve(bFile, Result.success("bee lands"))
        runCurrent()

        assertEquals(listOf<InsertEvent>(InsertEvent.Insert("bee lands", x)), h.inserter.log)
        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), h.state)
        h.assertKeptAsFailed(a)
    }

    @Test
    fun pipelineKeepsWorkingAfterAStopFailure() = runTest {
        val y = FakeTarget("y")
        val h = harness(listOf(FakeTarget("x"), y))
        h.recorder.failStop = true
        h.recordTake(1)
        assertEquals(BubbleState.Jammed(Jam.MicBusy), h.state)

        h.recorder.failStop = false
        val b = h.recordTake(2)
        h.transcriber.resolve(b, Result.success("still lands"))
        runCurrent()

        assertEquals(listOf<InsertEvent>(InsertEvent.Insert("still lands", y)), h.inserter.log)
        assertEquals(BubbleState.Landed(2, true), h.state)
    }
}
