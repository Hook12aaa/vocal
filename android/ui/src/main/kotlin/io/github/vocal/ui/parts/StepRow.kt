package io.github.vocal.ui.parts

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type
import java.util.Locale

@Composable
fun StepRow(
    number: Int,
    title: String,
    state: StepState,
    modifier: Modifier = Modifier,
    detail: @Composable ColumnScope.() -> Unit = {},
) {
    val tone = if (state == StepState.Next) Ink.ink else Ink.inkSoft
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = Space.x8)
            .semantics(mergeDescendants = true) {}
            .padding(vertical = Space.x2),
        verticalAlignment = Alignment.Top,
    ) {
        Column(Modifier.weight(1f)) {
            Box(Modifier.heightIn(min = Space.x4), contentAlignment = Alignment.CenterStart) {
                Row {
                    BasicText(String.format(Locale.ROOT, "%02d", number), Modifier.width(Space.x6).alignByBaseline(), style = Type.counter.copy(color = tone))
                    BasicText(title, Modifier.alignByBaseline(), style = Type.title.copy(color = tone))
                }
            }
            Column(Modifier.padding(start = Space.x6)) { detail() }
        }
        Spacer(Modifier.width(Space.x2))
        Box(Modifier.height(Space.x4), contentAlignment = Alignment.CenterEnd) {
            when (state) {
                StepState.Done -> DoneChip()
                StepState.Next -> Glyphs.OpenRing(Ink.ink, Space.x3)
                StepState.Waiting -> Glyphs.PendingRing(Ink.rule, Space.x3)
            }
        }
    }
}
