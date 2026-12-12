package io.github.vocal.ui.sheet

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.parts.StampText
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space

@Composable
fun SheetSection(title: String, modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) {
    Column(modifier) {
        StampText(title, Ink.ink)
        Spacer(Modifier.height(Space.x1))
        Box(Modifier.fillMaxWidth().height(1.5.dp).background(Ink.ink))
        Spacer(Modifier.height(Space.x3))
        content()
    }
}
