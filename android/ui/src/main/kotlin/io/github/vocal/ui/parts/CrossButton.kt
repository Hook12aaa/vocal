package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space

@Composable
fun CrossButton(description: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val touch = rememberTouch()
    Box(
        modifier
            .size(Space.x6)
            .focusRing(touch.focused, -Space.half, Radius.tape)
            .tappable(touch, Role.Button, onClick)
            .semantics { contentDescription = description }
            .background(if (touch.pressed) Ink.paperDeep else Color.Transparent, RoundedCornerShape(Radius.tape)),
        contentAlignment = Alignment.Center,
    ) {
        Glyphs.Cross(Ink.ink, Space.x3)
    }
}
