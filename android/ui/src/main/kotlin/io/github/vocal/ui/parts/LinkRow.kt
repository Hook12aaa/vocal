package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun LinkRow(text: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val touch = rememberTouch()
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = Space.x7)
            .focusRing(touch.focused, Space.half, Radius.tape)
            .tappable(touch, Role.Button, onClick)
            .background(if (touch.pressed) Ink.paperDeep else Color.Transparent),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        BasicText(text, Modifier.weight(1f), style = Type.title)
        Spacer(Modifier.width(Space.x2))
        Glyphs.Arrow(Ink.ink, Space.x3)
    }
}
