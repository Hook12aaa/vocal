package io.github.vocal.history

import io.github.vocal.core.DictationHistory
import io.github.vocal.core.Retention
import io.github.vocal.prefs.MapStrings
import io.github.vocal.prefs.StoredRetention
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class HistoryKeeperTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val strings = MapStrings()

    private fun TestScope.history() =
        DictationHistory(folder.root, { testScheduler.currentTime }) { StoredRetention.read(strings) }

    private fun TestScope.keeper(history: DictationHistory) =
        HistoryKeeper(history, strings, StandardTestDispatcher(testScheduler), backgroundScope) { testScheduler.currentTime }

    @Test
    fun keepForStoresTheRetentionAndExpiresAtOnce() = runTest {
        val history = history()
        val keeper = keeper(history)
        history.keep("first words", "notes")

        keeper.keepFor(Retention.Off)

        assertEquals(Retention.Off, StoredRetention.read(strings))
        assertNull(history.nextExpiryAt())
        assertTrue(keeper.current().dictations.isEmpty())
    }

    @Test
    fun expiryWakesWhenTheOldestEntryLapses() = runTest {
        StoredRetention.write(strings, Retention.OneDay)
        val history = history()
        val keeper = keeper(history)
        history.keep("first words", "notes")

        keeper.expireNow()
        advanceTimeBy(Retention.OneDay.millis)
        assertNotNull(history.nextExpiryAt())

        advanceTimeBy(1_000)
        runCurrent()
        assertNull(history.nextExpiryAt())
    }

    @Test
    fun anEmptyHistoryWakesAfterAQuietHour() = runTest {
        StoredRetention.write(strings, Retention.OneDay)
        val history = history()
        val keeper = keeper(history)

        keeper.expireNow()
        runCurrent()
        history.keep("first words", "notes")
        StoredRetention.write(strings, Retention.Off)
        advanceTimeBy(3_600_000)
        assertNotNull(history.nextExpiryAt())

        advanceTimeBy(1)
        runCurrent()
        assertNull(history.nextExpiryAt())
    }

    @Test
    fun anExpiryDueWithinASecondWaitsASecond() = runTest {
        StoredRetention.write(strings, Retention.OneDay)
        val history = history()
        val keeper = keeper(history)
        history.keep("first words", "notes")
        advanceTimeBy(Retention.OneDay.millis - 100)

        keeper.expireNow()
        runCurrent()
        advanceTimeBy(999)
        assertNotNull(history.nextExpiryAt())

        advanceTimeBy(1)
        runCurrent()
        assertNull(history.nextExpiryAt())
    }

    @Test
    fun deleteRemovesTheEntry() = runTest {
        val history = history()
        val keeper = keeper(history)
        history.keep("first words", "notes")
        history.keep("second words", "mail")
        val (second, first) = keeper.recent()

        keeper.delete(second.id)

        assertEquals(listOf(first), keeper.recent())
    }

    @Test
    fun deleteAllRemovesEveryEntry() = runTest {
        val history = history()
        val keeper = keeper(history)
        history.keep("first words", "notes")
        history.keep("second words", "mail")

        keeper.deleteAll()

        assertNull(history.nextExpiryAt())
        assertTrue(keeper.recent().isEmpty())
    }

    @Test
    fun currentReadsRetentionAndEntriesTogether() = runTest {
        StoredRetention.write(strings, Retention.OneWeek)
        val history = history()
        val keeper = keeper(history)
        history.keep("first words", "notes")

        val kept = keeper.current()

        assertEquals(KeptHistory(Retention.OneWeek, history.recent()), kept)
        assertEquals(listOf("first words"), kept.dictations.map { it.text })
    }
}
