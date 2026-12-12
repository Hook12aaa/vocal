package io.github.vocal.history

import io.github.vocal.core.Dictation
import io.github.vocal.ui.history.HistoryEntry

class HistoryEntries(private val entryTime: EntryTime, private val appLabel: (String) -> String) {
    fun of(dictations: List<Dictation>, now: Long): List<HistoryEntry> =
        dictations.map { HistoryEntry(it.id, entryTime.format(it.at, now), it.app?.let(appLabel), it.text) }
}
