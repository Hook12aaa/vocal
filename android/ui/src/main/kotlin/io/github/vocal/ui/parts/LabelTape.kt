package io.github.vocal.ui.parts

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Numerals
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private val widest = 248.dp
private val cut = 3.dp
private val lift = 2.dp

@Composable
fun LabelTape(text: String, modifier: Modifier = Modifier) {
    Box(
        modifier
            .widthIn(max = widest)
            .heightIn(min = Space.x5)
            .drawBehind {
                val outline = TapeShape(cut).createOutline(size, layoutDirection, this)
                drawOutlineDropped(outline, Ink.ink.copy(alpha = 0.16f), lift.toPx())
                drawOutline(outline, Ink.label)
            }
            .padding(horizontal = Space.x2, vertical = Space.x1),
        contentAlignment = Alignment.Center,
    ) {
        BasicText(Numerals.inMono(text.replace(" — ", " —\n")), style = Type.tape.copy(textAlign = TextAlign.Center))
    }
}
