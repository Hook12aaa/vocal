package io.github.vocal.core

import java.io.File
import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import org.junit.Rule
import org.junit.rules.TemporaryFolder

class TakeFilingTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val store by lazy { TakeStore(File(folder.root, "takes")) }

    private val filing by lazy { TakeFiling(store) }

    private fun unwrittenTake(): TakeAudio.Recorded {
        val id = TakeId(UUID.randomUUID())
        return TakeAudio.Recorded(id, store.takeFile(id))
    }

    private fun writtenTake(): TakeAudio.Recorded =
        unwrittenTake().also { it.file.writeBytes(byteArrayOf(1)) }

    @Test
    fun concludingAfterStorageFullMarksAWrittenTakeFailed() {
        val conclusion = filing.concludeAfter(writtenTake(), RecorderOutcome.StorageFull)

        assertEquals(TakeConclusion.Showing(BubbleState.Jammed(Jam.StorageFull)), conclusion)
        assertNotNull(store.failedTake())
    }

    @Test
    fun concludingAfterStorageFullWithNoFileStillShowsStorageFull() {
        val conclusion = filing.concludeAfter(unwrittenTake(), RecorderOutcome.StorageFull)

        assertEquals(TakeConclusion.Showing(BubbleState.Jammed(Jam.StorageFull)), conclusion)
    }

    @Test
    fun concludingAfterStartFailedRemovesAWrittenTake() {
        val take = writtenTake()

        val conclusion = filing.concludeAfter(take, RecorderOutcome.StartFailed(Jam.MicBusy))

        assertEquals(TakeConclusion.Showing(BubbleState.Jammed(Jam.MicBusy)), conclusion)
        assertFalse(take.file.exists())
    }

    @Test
    fun aKeptTakeIsDiscardedWhenReadingFails() {
        val kept = TakeAudio.Kept(File(folder.root, "kept.wav"))

        assertEquals(AudioDisposal.Discard, filing.afterReadingFailed(kept))
    }

    @Test
    fun aRecordedTakeIsKeptWhenReadingFails() {
        assertEquals(AudioDisposal.Keep, filing.afterReadingFailed(writtenTake()))
    }

    @Test
    fun unwrittenAudioIsLeftUntouched() {
        assertEquals(AudioDisposal.Untouched, filing.disposalAfter(RecorderOutcome.StorageFull, unwrittenTake()))
    }
}
