package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun DoneChip(modifier: Modifier = Modifier) {
    Row(
        modifier
            .height(Space.x3 + Space.half)
            .background(Ink.ink, TapeShape(2.dp))
            .padding(start = Space.x1, end = Space.x1 + Space.half),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Glyphs.Tick(Ink.paper, Space.x2)
        Spacer(Modifier.width(Space.half))
        BasicText("DONE", style = Type.note)
    }
}
