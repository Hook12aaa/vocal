package io.github.vocal.ui.recent

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.semantics.dismiss
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import io.github.vocal.core.Dictation
import io.github.vocal.ui.parts.JCardHeader
import io.github.vocal.ui.parts.LinkRow
import io.github.vocal.ui.parts.SecondaryButton
import io.github.vocal.ui.parts.SpliceRule
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Measure
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private const val MOST_SHOWN = 5
private const val TEXT_LINES = 2

@Composable
fun RecentList(
    entries: List<Dictation>,
    onInsert: (Dictation) -> Unit,
    onCopy: (Dictation) -> Unit,
    onAllHistory: () -> Unit,
    onDismiss: () -> Unit,
) {
    Column(
        Modifier
            .widthIn(max = Measure.readable)
            .fillMaxWidth()
            .clipToBounds()
            .background(Ink.paper)
            .border(2.dp, Ink.ink)
            .semantics {
                dismiss {
                    onDismiss()
                    true
                }
            },
    ) {
        JCardHeader("Recent")
        Column(Modifier.weight(1f, fill = false).verticalScroll(rememberScrollState())) {
            entries.take(MOST_SHOWN).forEachIndexed { index, entry ->
                if (index > 0) SpliceRule()
                EntryRow(entry, onInsert, onCopy)
            }
        }
        SpliceRule()
        LinkRow("All history", onClick = onAllHistory, Modifier.padding(horizontal = Space.gutter))
    }
}

@Composable
private fun EntryRow(entry: Dictation, onInsert: (Dictation) -> Unit, onCopy: (Dictation) -> Unit) {
    Column(Modifier.fillMaxWidth().padding(vertical = Space.x2)) {
        BasicText(
            entry.text,
            Modifier.padding(horizontal = Space.gutter),
            style = Type.bodyLarge,
            maxLines = TEXT_LINES,
            overflow = TextOverflow.Ellipsis,
        )
        Spacer(Modifier.height(Space.x2))
        Row(Modifier.fillMaxWidth()) {
            SecondaryButton("Insert", onClick = { onInsert(entry) }, Modifier.weight(1f))
            SecondaryButton("Copy", onClick = { onCopy(entry) }, Modifier.weight(1f))
        }
    }
}
