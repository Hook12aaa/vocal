package io.github.vocal.ui.sheet

import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.sp
import io.github.vocal.ui.theme.Type

@Composable
fun SheetNote(text: String, modifier: Modifier = Modifier) {
    BasicText(text, modifier, style = Type.body.copy(fontSize = 15.sp, lineHeight = 20.sp))
}
