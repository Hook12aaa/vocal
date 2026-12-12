package io.github.vocal.ui.sheet

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.parts.SpliceRule
import io.github.vocal.ui.parts.StampText
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun SystemSheet() {
    Column(Modifier.fillMaxSize().background(Ink.paper).padding(Space.x8)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
            Column(Modifier.weight(1f)) {
                StampText("Vocal for Android", Ink.inkSoft)
                Spacer(Modifier.height(Space.x1))
                BasicText("Label design system", style = Type.display)
            }
            SheetCaption("io.github.vocal.ui · theme and parts")
        }
        Spacer(Modifier.height(Space.x6))
        Row(horizontalArrangement = Arrangement.spacedBy(Space.x8)) {
            ColourSection(Modifier.width(400.dp))
            TypeSection(Modifier.width(520.dp))
            SpacingSection(Modifier.weight(1f))
        }
        Spacer(Modifier.height(Space.x6))
        SpliceRule()
        Spacer(Modifier.height(Space.x6))
        Row(horizontalArrangement = Arrangement.spacedBy(Space.x8)) {
            AnatomySection(Modifier.width(412.dp))
            PartsSection(Modifier.weight(1f))
        }
        Spacer(Modifier.height(Space.x6))
        SpliceRule()
        Spacer(Modifier.height(Space.x6))
        LabelTapeSection()
    }
}
