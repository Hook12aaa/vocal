package io.github.vocal.ui.parts

import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

internal const val RESTRICTED_SETTINGS_SENTENCE = "Android locks this setting for apps installed from a file, so unlock it first:"

@Composable
fun RestrictedSettingsHelp(modifier: Modifier = Modifier) {
    Column(modifier) {
        BasicText(RESTRICTED_SETTINGS_SENTENCE, style = Type.body)
        Spacer(Modifier.height(Space.x2))
        PathChips()
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun PathChips() {
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(Space.x1),
        verticalArrangement = Arrangement.spacedBy(Space.x1),
    ) {
        Key { BasicText("App info", style = keyText) }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Glyphs.Arrow(Ink.inkSoft, Space.x2)
            Spacer(Modifier.width(Space.x1))
            Key { Glyphs.Kebab(Ink.ink, Space.x3) }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Glyphs.Arrow(Ink.inkSoft, Space.x2)
            Spacer(Modifier.width(Space.x1))
            Key { BasicText("Allow restricted settings", style = keyText) }
        }
    }
}

private val keyText = Type.body.copy(color = Ink.ink, fontWeight = FontWeight.Bold)

@Composable
private fun Key(content: @Composable () -> Unit) {
    Box(
        Modifier
            .heightIn(min = Space.x5)
            .border(1.5.dp, Ink.ink, RoundedCornerShape(Radius.tape))
            .padding(horizontal = Space.x2 - Space.half, vertical = Space.x1),
        contentAlignment = Alignment.Center,
    ) { content() }
}
