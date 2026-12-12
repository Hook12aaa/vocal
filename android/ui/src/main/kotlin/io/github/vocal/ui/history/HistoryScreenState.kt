package io.github.vocal.ui.history

import io.github.vocal.core.Retention

data class HistoryScreenState(val retention: Retention, val entries: List<HistoryEntry>)
