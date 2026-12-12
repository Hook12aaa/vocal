package io.github.vocal.ui.sheet

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import io.github.vocal.core.BubbleCopy
import io.github.vocal.core.BubbleState
import io.github.vocal.core.Jam
import io.github.vocal.core.Notice
import io.github.vocal.core.TakeId
import io.github.vocal.ui.parts.LabelTape
import io.github.vocal.ui.theme.Space
import java.util.UUID

private class Line(val state: String, val text: String)

private val take = TakeId(UUID(0L, 0L))

private val lines: List<Line> = buildList {
    add(BubbleState.Landed(24, typed = true), null, "Landed 24 typed")
    add(BubbleState.Landed(1, typed = true), null, "Landed 1 typed")
    add(BubbleState.Landed(24, typed = false), null, "Landed not typed")
    add(BubbleState.NothingHeard, null, "NothingHeard")
    Jam.entries.forEach { jam -> add(BubbleState.Jammed(jam), null, "Jammed $jam") }
    add(BubbleState.Jammed(Jam.ModelMissing), 0.4f, "Jammed ModelMissing at 0.4")
    Notice.entries.forEach { notice -> add(BubbleState.Noticed(notice, null, take), null, "Noticed $notice") }
}

private fun MutableList<Line>.add(state: BubbleState, fraction: Float?, name: String) {
    add(Line(name, checkNotNull(BubbleCopy.label(state, fraction)) { "$name has no label" }))
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun LabelTapeSection(modifier: Modifier = Modifier) {
    SheetSection("Label tape · every line from BubbleCopy", modifier) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(Space.x4), verticalArrangement = Arrangement.spacedBy(Space.x4)) {
            lines.forEach { line ->
                Column(Modifier.width(264.dp)) {
                    LabelTape(line.text)
                    Spacer(Modifier.height(Space.x1 + Space.half))
                    SheetCaption(line.state)
                }
            }
        }
        Spacer(Modifier.height(Space.x3))
        SheetNote("Archivo Expanded Heavy 15/20 on label tape, numbers in mono, at most 248 dp wide. A line breaks after its dash. Plain lines fade after 2.4 s; “tap to …” lines hold.")
    }
}
