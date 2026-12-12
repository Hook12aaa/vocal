package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space

@Composable
internal fun PinnedFooter(folded: Boolean, surface: Color, inset: Dp, content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxWidth().background(surface)) {
        if (folded) {
            Box(Modifier.fillMaxWidth().height(1.5.dp).background(Ink.ink))
        } else {
            Box(Modifier.fillMaxWidth().height(1.dp).background(Ink.hairline))
        }
        Column(Modifier.navigationBarsPadding().padding(horizontal = inset)) {
            Spacer(Modifier.height(if (folded) Space.x3 else Space.x2))
            content()
            Spacer(Modifier.height(Space.x2))
        }
    }
}
