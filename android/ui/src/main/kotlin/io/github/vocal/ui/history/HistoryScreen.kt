package io.github.vocal.ui.history

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import io.github.vocal.core.Retention
import io.github.vocal.ui.parts.ChoiceList
import io.github.vocal.ui.parts.CrossButton
import io.github.vocal.ui.parts.JCardHeader
import io.github.vocal.ui.parts.PinnedFooter
import io.github.vocal.ui.parts.SecondaryButton
import io.github.vocal.ui.parts.SmallButton
import io.github.vocal.ui.parts.SpliceRule
import io.github.vocal.ui.parts.StampText
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Measure
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun HistoryScreen(
    state: HistoryScreenState,
    onKeepFor: (Retention) -> Unit,
    onCopy: (String) -> Unit,
    onDelete: (String) -> Unit,
    onDeleteAll: () -> Unit,
) {
    val kept = state.entries.isNotEmpty()
    Column(Modifier.fillMaxSize().background(Ink.paper)) {
        JCardHeader("History")
        Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
            LazyColumn(
                Modifier
                    .widthIn(max = Measure.readable)
                    .fillMaxWidth()
                    .then(if (kept) Modifier else Modifier.navigationBarsPadding()),
                contentPadding = PaddingValues(horizontal = Space.gutter, vertical = Space.x4),
            ) {
                item {
                    Column {
                        StampText("Keep dictations for", Ink.inkSoft, Modifier.semantics { heading() })
                        Spacer(Modifier.height(Space.x2))
                        ChoiceList(Retention.entries, state.retention, label = { it.label }, onChoose = onKeepFor)
                        Spacer(Modifier.height(Space.x4))
                        SpliceRule()
                    }
                }
                if (!kept) {
                    item {
                        BasicText(
                            if (state.retention == Retention.Off) {
                                "History is off. Choose how long to keep dictations above."
                            } else {
                                "Nothing yet. What you dictate shows up here."
                            },
                            Modifier.padding(top = Space.x3),
                            style = Type.bodyLarge.copy(color = Ink.inkSoft),
                        )
                    }
                }
                itemsIndexed(state.entries, key = { _, entry -> entry.id }) { index, entry ->
                    Column {
                        if (index > 0) SpliceRule()
                        EntryRow(entry, onCopy, onDelete)
                    }
                }
            }
        }
        if (kept) {
            PinnedFooter(folded = false, surface = Ink.paper, inset = 0.dp) {
                Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
                    SecondaryButton("Delete all", onClick = onDeleteAll, Modifier.widthIn(max = Measure.readable))
                }
            }
        }
    }
}

@Composable
private fun EntryRow(entry: HistoryEntry, onCopy: (String) -> Unit, onDelete: (String) -> Unit) {
    Row(Modifier.fillMaxWidth().padding(vertical = Space.x2)) {
        Column(Modifier.weight(1f)) {
            Row {
                BasicText(entry.time, Modifier.alignByBaseline(), style = Type.counter)
                entry.app?.let { app ->
                    Spacer(Modifier.width(Space.x2))
                    BasicText(app, Modifier.alignByBaseline(), style = Type.body)
                }
            }
            Spacer(Modifier.height(Space.x1))
            BasicText(entry.text, style = Type.bodyLarge)
            Spacer(Modifier.height(Space.x1))
            SmallButton("Copy", onClick = { onCopy(entry.text) })
        }
        Spacer(Modifier.width(Space.x1))
        CrossButton("Delete", onClick = { onDelete(entry.id) })
    }
}
