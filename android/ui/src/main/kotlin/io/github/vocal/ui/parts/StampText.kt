package io.github.vocal.ui.parts

import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import io.github.vocal.ui.theme.Type

@Composable
fun StampText(text: String, color: Color, modifier: Modifier = Modifier) {
    BasicText(text.uppercase(), modifier, style = Type.stamp.copy(color = color))
}
