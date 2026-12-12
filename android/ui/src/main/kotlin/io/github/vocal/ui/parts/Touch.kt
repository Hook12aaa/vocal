package io.github.vocal.ui.parts

import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role

@Immutable
internal class Touch(val source: MutableInteractionSource, val pressed: Boolean, val focused: Boolean)

@Composable
internal fun rememberTouch(): Touch {
    val source = remember { MutableInteractionSource() }
    val pressed by source.collectIsPressedAsState()
    val focused by source.collectIsFocusedAsState()
    return Touch(source, pressed, focused)
}

internal fun Modifier.tappable(touch: Touch, role: Role, onClick: () -> Unit): Modifier =
    clickable(touch.source, indication = null, role = role, onClick = onClick)
