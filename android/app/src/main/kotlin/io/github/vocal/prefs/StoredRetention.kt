package io.github.vocal.prefs

import io.github.vocal.core.Retention

object StoredRetention {
    private const val KEY = "history_retention"

    fun read(strings: StoredStrings): Retention = strings[KEY]?.let(::parse) ?: Retention.OneDay

    fun write(strings: StoredStrings, retention: Retention) {
        strings[KEY] = retention.name
    }

    private fun parse(stored: String): Retention {
        val match = Retention.entries.firstOrNull { it.name == stored }
        require(match != null) { "stored history retention is damaged: $stored" }
        return match
    }
}
