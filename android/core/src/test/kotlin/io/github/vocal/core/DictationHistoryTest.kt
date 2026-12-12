package io.github.vocal.core

import java.io.File
import java.io.IOException
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.test.assertTrue
import org.junit.Rule
import org.junit.rules.TemporaryFolder

class DictationHistoryTest {
    @get:Rule
    val folder = TemporaryFolder()

    private var clock = 0L
    private var retention = Retention.OneDay

    private fun directory() = File(folder.root, "history")

    private fun history() = DictationHistory(directory(), { clock }, { retention })

    private fun files() = directory().listFiles().orEmpty().filter { it.extension == "dictation" }

    @Test
    fun aFailedWriteThrowsIOExceptionAndStillHoldsTheUntypedDictation() {
        val history = history()
        assertTrue(directory().setWritable(false))
        try {
            assertFailsWith<IOException> { history.keepUntyped("held", "com.a") }
        } finally {
            directory().setWritable(true)
        }
        assertEquals(listOf("held"), history.recent().map { it.text })
    }

    @Test
    fun keepsADictationAndListsItNewestFirst() {
        val history = history()
        clock = 10
        history.keep("one", "com.a")
        clock = 20
        history.keep("two", null)
        val recent = history.recent()
        assertEquals(listOf("two", "one"), recent.map { it.text })
        assertEquals(listOf(null, "com.a"), recent.map { it.app })
        assertEquals(listOf(20L, 10L), recent.map { it.at })
    }

    @Test
    fun sameInstantDictationsStayInOrder() {
        val history = history()
        history.keep("one", "a")
        history.keep("two", "a")
        assertEquals(listOf("two", "one"), history.recent().map { it.text })
    }

    @Test
    fun roundTripsNewlinesEmojiAndLeadingSpacesExactly() {
        val text = " first line\nsecond 🎙️ line"
        val history = history()
        history.keep(text, "com.a")
        assertEquals(text, DictationHistory(directory(), { clock }, { retention }).recent().single().text)
    }

    @Test
    fun withRetentionOffNothingIsWrittenButAnUntypedDictationIsStillRecent() {
        retention = Retention.Off
        val history = history()
        history.keep("typed", "a")
        history.keepUntyped("lost", "a")
        assertEquals(0, files().size)
        assertEquals(listOf("lost"), history.recent().map { it.text })
    }

    @Test
    fun anUntypedDictationIsReplacedByTheNextDictation() {
        retention = Retention.Off
        val history = history()
        history.keepUntyped("lost", "a")
        history.keep("typed", "a")
        assertTrue(history.recent().isEmpty())
    }

    @Test
    fun anUntypedDictationOnDiskIsListedOnce() {
        val history = history()
        history.keepUntyped("lost", "a")
        val recent = history.recent()
        assertEquals(1, recent.size)
        assertEquals(files().single().nameWithoutExtension, recent.single().id)
    }

    @Test
    fun expireDeletesEntriesOlderThanTheRetention() {
        retention = Retention.OneHour
        val history = history()
        history.keep("old", "a")
        clock = 3_600_001
        history.expire()
        assertEquals(0, files().size)
        assertTrue(history.recent().isEmpty())
    }

    @Test
    fun shorteningRetentionTakesEffectOnTheNextRecent() {
        val history = history()
        history.keep("old", "a")
        clock = 3_600_001
        assertEquals(1, history.recent().size)
        retention = Retention.OneHour
        assertTrue(history.recent().isEmpty())
        assertEquals(0, files().size)
    }

    @Test
    fun switchingToOffDeletesEverythingKept() {
        val history = history()
        history.keep("a", "a")
        history.keep("b", "a")
        retention = Retention.Off
        assertTrue(history.recent().isEmpty())
        assertEquals(0, files().size)
    }

    @Test
    fun aHalfWrittenOrUnreadableFileIsSkippedAndDeleted() {
        val history = history()
        history.keep("good", "a")
        val broken = File(directory(), "6-0.dictation").also { it.writeText("no newline") }
        assertEquals(listOf("good"), history.recent().map { it.text })
        assertTrue(!broken.exists())
    }

    @Test
    fun aPartialFileLeftFromAPreviousRunIsRemovedWhenTheHistoryIsConstructed() {
        directory().mkdirs()
        val stray = File(directory(), "5-0.dictation.tmp").also { it.writeText("a\npartial") }
        history()
        assertTrue(!stray.exists())
    }

    @Test
    fun deleteRemovesOneEntryAndDeleteAllRemovesAllAndTheUntypedSlot() {
        retention = Retention.Off
        val history = history()
        history.keepUntyped("lost", "a")
        history.delete(history.recent().single().id)
        assertTrue(history.recent().isEmpty())
        retention = Retention.OneDay
        history.keep("a", "a")
        history.keep("b", "a")
        history.delete(history.recent().first().id)
        assertEquals(listOf("a"), history.recent().map { it.text })
        history.keepUntyped("c", "a")
        history.deleteAll()
        assertTrue(history.recent().isEmpty())
        assertEquals(0, files().size)
    }

    @Test
    fun nextExpiryAtIsTheOldestEntrysAtPlusRetentionNullWhenEmpty() {
        retention = Retention.OneHour
        val history = history()
        assertNull(history.nextExpiryAt())
        clock = 100
        history.keep("a", "a")
        clock = 200
        history.keep("b", "a")
        assertEquals(100 + 3_600_000L, history.nextExpiryAt())
    }

    @Test
    fun expireJudgesAgeByTheFileNameWithoutReadingTheContents() {
        retention = Retention.OneHour
        val history = history()
        history.keep("old", "a")
        val sealed = files().single()
        assertTrue(sealed.setReadable(false))
        clock = 3_600_001
        history.expire()
        assertTrue(!sealed.exists())
    }

    @Test
    fun nextExpiryAtComesFromTheFileNameWithoutReadingTheContents() {
        retention = Retention.OneHour
        val history = history()
        clock = 100
        history.keep("a", "a")
        val sealed = files().single()
        assertTrue(sealed.setReadable(false))
        try {
            assertEquals(100 + 3_600_000L, history.nextExpiryAt())
        } finally {
            sealed.setReadable(true)
        }
    }

    @Test
    fun aFileWhoseNameIsNotATimeIsDeletedByExpireAndNextExpiryAt() {
        val history = history()
        val misnamed = File(directory(), "soon-0.dictation").also { it.writeText("a\ntext") }
        history.expire()
        assertTrue(!misnamed.exists())
        val overflowing = File(directory(), "1-99999999999999999999.dictation").also { it.writeText("a\ntext") }
        assertNull(history.nextExpiryAt())
        assertTrue(!overflowing.exists())
    }

    @Test
    fun keepExpiresOlderEntriesBeforeItWrites() {
        retention = Retention.OneHour
        val history = history()
        history.keep("old", "a")
        clock = 3_600_001
        history.keep("new", "a")
        assertEquals(listOf("3600001-1"), files().map { it.nameWithoutExtension })
    }
}
