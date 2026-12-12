package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun SmallButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val touch = rememberTouch()
    val shape = RoundedCornerShape(Radius.tape)
    Box(
        modifier
            .heightIn(min = Space.x6)
            .tappable(touch, Role.Button, onClick),
        contentAlignment = Alignment.CenterStart,
    ) {
        Box(
            Modifier
                .heightIn(min = Space.x5)
                .focusRing(touch.focused, Space.half, Radius.tape)
                .background(if (touch.pressed) Ink.paperDeep else Ink.paper, shape)
                .border(2.dp, Ink.ink, shape)
                .padding(horizontal = Space.x2),
            contentAlignment = Alignment.Center,
        ) {
            BasicText(text, style = Type.button)
        }
    }
}
