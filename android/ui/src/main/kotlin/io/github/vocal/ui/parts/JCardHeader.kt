package io.github.vocal.ui.parts

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun JCardHeader(note: String, modifier: Modifier = Modifier) {
    Column(modifier.fillMaxWidth().background(Ink.ink).windowInsetsPadding(WindowInsets.statusBars)) {
        Row(
            Modifier.fillMaxWidth().height(Space.x7).padding(horizontal = Space.gutter).semantics(mergeDescendants = true) { heading() },
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Glyphs.Cassette(Ink.paper, Space.x3)
            Spacer(Modifier.width(Space.x2))
            BasicText("VOCAL", style = Type.wordmark)
            Spacer(Modifier.weight(1f))
            BasicText(note.uppercase(), Modifier.padding(start = Space.x2), style = Type.note, maxLines = 1)
        }
        LeaderHatch()
    }
}

@Composable
private fun LeaderHatch() {
    Canvas(Modifier.fillMaxWidth().height(Space.x1)) {
        val rise = size.height
        val pitch = 6.dp.toPx()
        val stroke = 1.5.dp.toPx()
        var x = -rise
        while (x < size.width) {
            drawLine(Ink.paper.copy(alpha = 0.85f), Offset(x, rise), Offset(x + rise, 0f), stroke)
            x += pitch
        }
    }
}
