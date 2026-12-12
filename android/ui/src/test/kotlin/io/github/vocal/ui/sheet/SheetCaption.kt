package io.github.vocal.ui.sheet

import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import io.github.vocal.ui.theme.Type

@Composable
fun SheetCaption(text: String, modifier: Modifier = Modifier) {
    BasicText(text, modifier, style = Type.caption)
}
