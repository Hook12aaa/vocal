package io.github.vocal.ui.parts

import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import io.github.vocal.ui.theme.Space

@Composable
internal fun FaceButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier,
    face: @Composable (text: String, pressed: Boolean, focused: Boolean, modifier: Modifier) -> Unit,
) {
    val touch = rememberTouch()
    face(
        text,
        touch.pressed,
        touch.focused,
        modifier
            .padding(horizontal = Space.gutter)
            .tappable(touch, Role.Button, onClick),
    )
}
