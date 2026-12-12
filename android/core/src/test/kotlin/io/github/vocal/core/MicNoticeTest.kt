package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class MicNoticeTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>, route: MicRoute = MicRoute.Chosen) =
        ControllerHarness(this, folder.root, focus, route = route)

    @Test
    fun usingPhoneMicNoticeShowsThenFadesToListening() = runTest {
        val h = harness(listOf(FakeTarget("x")), route = MicRoute.PhoneBecauseChosenAbsent)
        h.controller.tap()
        val id = (h.state as BubbleState.Starting).take
        runCurrent()
        assertEquals(BubbleState.Noticed(Notice.UsingPhoneMic, null, id), h.state)

        advanceTimeBy(LabelTiming.PLAIN_MILLIS - 1)
        assertEquals(BubbleState.Noticed(Notice.UsingPhoneMic, null, id), h.state)

        advanceTimeBy(1)
        runCurrent()
        assertEquals(BubbleState.Listening(0f, id), h.state)
    }

    @Test
    fun levelsKeepComingWhileTheNoticeShows() = runTest {
        val h = harness(listOf(FakeTarget("x")), route = MicRoute.PhoneBecauseChosenAbsent)
        h.controller.tap()
        val id = (h.state as BubbleState.Starting).take
        runCurrent()

        h.recorder.emit(0.8f)
        runCurrent()
        assertEquals(BubbleState.Noticed(Notice.UsingPhoneMic, 0.8f, id), h.state)
        h.recorder.emit(0.2f)
        runCurrent()
        assertEquals(BubbleState.Noticed(Notice.UsingPhoneMic, 0.2f, id), h.state)

        advanceTimeBy(LabelTiming.PLAIN_MILLIS)
        runCurrent()
        assertEquals(BubbleState.Listening(0.2f, id), h.state)
    }

    @Test
    fun chosenMicShowsNoNotice() = runTest {
        val h = harness(listOf(FakeTarget("x")), route = MicRoute.Chosen)
        val (id, _) = h.startListening(1)
        assertEquals(BubbleState.Listening(0f, id), h.state)
    }

    @Test
    fun switchedNoticeMidTake() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))
        val (id, a) = h.startListening(1)

        h.recorder.interrupt(Interruption.SwitchedToPhoneMic)
        runCurrent()
        assertEquals(BubbleState.Noticed(Notice.SwitchedToPhoneMic, null, id), h.state)

        advanceTimeBy(LabelTiming.PLAIN_MILLIS)
        runCurrent()
        assertEquals(BubbleState.Listening(0f, id), h.state)

        h.tapAndSettle()
        h.transcriber.resolve(a, Result.success("one take kept"))
        runCurrent()

        assertEquals(listOf(a), h.recorder.startedFiles)
        assertEquals(1, h.recorder.stopCount)
        assertEquals(listOf(a), h.transcriber.calls)
        assertEquals(BubbleState.Landed(3, true), h.state)
    }

    @Test
    fun switchWhileStartingFadesBackToStarting() = runTest {
        val h = harness(listOf(FakeTarget("x")))
        h.recorder.holdStart()
        h.tapAndSettle()
        val id = (h.state as BubbleState.Starting).take

        h.recorder.interrupt(Interruption.SwitchedToPhoneMic)
        runCurrent()
        assertEquals(BubbleState.Noticed(Notice.SwitchedToPhoneMic, null, id), h.state)
        advanceTimeBy(LabelTiming.PLAIN_MILLIS)
        runCurrent()
        assertEquals(BubbleState.Starting(id), h.state)

        h.recorder.confirmInputRunning()
        runCurrent()
        assertEquals(BubbleState.Listening(0f, id), h.state)
    }

    @Test
    fun stoppingDuringANoticeShowsReading() = runTest {
        val h = harness(listOf(FakeTarget("x")), route = MicRoute.PhoneBecauseChosenAbsent)
        h.controller.tap()
        val id = (h.state as BubbleState.Starting).take
        runCurrent()

        h.tapAndSettle()
        advanceTimeBy(LabelTiming.PLAIN_MILLIS)
        runCurrent()

        assertEquals(BubbleState.Reading(id), h.state)
    }
}
