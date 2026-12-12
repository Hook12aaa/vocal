package io.github.vocal.core

import java.io.File
import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals
import org.junit.Rule
import org.junit.rules.TemporaryFolder

class OutcomeBoardTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val store by lazy { TakeStore(File(folder.root, "takes")) }

    private val board by lazy { OutcomeBoard(store) }

    @Test
    fun aJamOutranksALaterPlainOutcome() {
        board.remember(BubbleState.Jammed(Jam.MicBusy))
        board.remember(BubbleState.NothingHeard)

        assertEquals(BubbleState.Jammed(Jam.MicBusy), board.summary(queueEmpty = true, BubbleState.NothingHeard))
    }

    @Test
    fun theSummaryWaitsForTheQueueToEmpty() {
        board.remember(BubbleState.Jammed(Jam.MicBusy))

        assertEquals(BubbleState.NothingHeard, board.summary(queueEmpty = false, BubbleState.NothingHeard))
        assertEquals(BubbleState.Jammed(Jam.MicBusy), board.summary(queueEmpty = true, BubbleState.NothingHeard))
        assertEquals(BubbleState.NothingHeard, board.summary(queueEmpty = true, BubbleState.NothingHeard))
    }

    @Test
    fun restingIsTranscriptionFailedWhileATakeIsKept() {
        assertEquals(BubbleState.Idle, board.resting())

        val kept = TakeId(UUID.randomUUID())
        store.takeFile(kept).writeBytes(byteArrayOf(1))
        store.markFailed(kept)

        assertEquals(BubbleState.Jammed(Jam.TranscriptionFailed), board.resting())
    }

    @Test
    fun restingIsStorageFullWhenTheStoreCannotBeRead() {
        assertEquals(BubbleState.Idle, board.resting())
        File(folder.root, "takes").deleteRecursively()

        assertEquals(BubbleState.Jammed(Jam.StorageFull), board.resting())
    }

    @Test
    fun forgettingTheRememberedJamDropsIt() {
        board.remember(BubbleState.Jammed(Jam.MicBusy))

        board.forget(Jam.MicBusy)

        assertEquals(BubbleState.NothingHeard, board.summary(queueEmpty = true, BubbleState.NothingHeard))
    }
}
