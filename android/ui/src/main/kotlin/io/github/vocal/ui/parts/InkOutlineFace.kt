package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
internal fun InkOutlineFace(text: String, pressed: Boolean, focused: Boolean, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(Radius.tape)
    Box(
        modifier
            .fillMaxWidth()
            .heightIn(min = Space.x7)
            .focusRing(focused, Space.half, Radius.tape)
            .background(if (pressed) Ink.paperDeep else Ink.paper, shape)
            .border(2.dp, Ink.ink, shape)
            .padding(horizontal = Space.x3, vertical = Space.x2),
        contentAlignment = Alignment.Center,
    ) {
        BasicText(text, style = Type.button.copy(textAlign = TextAlign.Center))
    }
}
