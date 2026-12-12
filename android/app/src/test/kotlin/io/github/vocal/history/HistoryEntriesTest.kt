package io.github.vocal.history

import io.github.vocal.core.Dictation
import io.github.vocal.ui.history.HistoryEntry
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

class HistoryEntriesTest {
    private val london = ZoneId.of("Europe/London")
    private val times = EntryTime(london, DateTimeFormatter.ofPattern("HH:mm", Locale.UK), DateTimeFormatter.ofPattern("d MMM", Locale.UK))
    private val now = at("2026-12-06T16:30")

    private fun at(text: String): Long = ZonedDateTime.of(LocalDateTime.parse(text), london).toInstant().toEpochMilli()

    @Test
    fun anAppIsShownByItsLabel() {
        val entries = HistoryEntries(times, appLabel = { "Notes" })
        val dictation = Dictation("a", at("2026-12-06T14:05"), "com.example.notes", "buy milk")
        assertEquals(listOf(HistoryEntry("a", "14:05", "Notes", "buy milk")), entries.of(listOf(dictation), now))
    }

    @Test
    fun anEntryWithoutAnAppHasNoLabel() {
        val entries = HistoryEntries(times, appLabel = { error("no app to label") })
        val dictation = Dictation("a", at("2026-12-06T14:05"), null, "buy milk")
        assertEquals(listOf(HistoryEntry("a", "14:05", null, "buy milk")), entries.of(listOf(dictation), now))
    }

    @Test
    fun timesAreFormattedAgainstNow() {
        val entries = HistoryEntries(times, appLabel = { it })
        val dictations = listOf(
            Dictation("today", at("2026-12-06T14:05"), null, "one"),
            Dictation("yesterday", at("2026-12-05T23:50"), null, "two"),
            Dictation("older", at("2026-12-01T09:15"), null, "three"),
        )
        assertEquals(listOf("14:05", "Yesterday 23:50", "1 Dec 09:15"), entries.of(dictations, now).map { it.time })
    }

    @Test
    fun orderIsKept() {
        val entries = HistoryEntries(times, appLabel = { it })
        val dictations = listOf(
            Dictation("first", at("2026-12-01T09:15"), null, "one"),
            Dictation("second", at("2026-12-06T14:05"), null, "two"),
            Dictation("third", at("2026-12-05T23:50"), null, "three"),
        )
        assertEquals(listOf("first", "second", "third"), entries.of(dictations, now).map { it.id })
    }
}
