package io.github.vocal.ui.parts

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private val lip = 3.dp
private val cut = 3.dp

@Composable
internal fun TapeFace(text: String, pressed: Boolean, focused: Boolean, modifier: Modifier = Modifier) {
    val sink = if (pressed) lip else 0.dp
    Box(
        modifier
            .fillMaxWidth()
            .heightIn(min = Space.x7)
            .focusRing(focused, Space.half, Radius.tape)
            .drawBehind {
                val drop = lip.toPx()
                val face = TapeShape(cut).createOutline(Size(size.width, size.height - drop), layoutDirection, this)
                drawOutlineDropped(face, Ink.labelLip, drop)
                drawOutlineDropped(face, Ink.label, sink.toPx())
            }
            .padding(bottom = lip)
            .padding(horizontal = Space.x3, vertical = Space.x1),
        contentAlignment = Alignment.Center,
    ) {
        BasicText(text, Modifier.offset(y = sink), style = Type.button.copy(textAlign = TextAlign.Center))
    }
}
