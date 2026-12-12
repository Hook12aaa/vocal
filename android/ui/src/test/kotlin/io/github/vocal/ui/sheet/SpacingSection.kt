package io.github.vocal.ui.sheet

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.parts.Glyphs
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SpacingSection(modifier: Modifier = Modifier) {
    Column(modifier) {
        SheetSection("Spacing") {
            Row(horizontalArrangement = Arrangement.spacedBy(Space.x3), verticalAlignment = Alignment.Bottom) {
                listOf("half" to Space.half, "x1" to Space.x1, "x2" to Space.x2, "x3" to Space.x3, "x4" to Space.x4, "x5" to Space.x5, "x6" to Space.x6, "x7" to Space.x7, "x8" to Space.x8)
                    .forEach { (name, step) -> Step(name, step) }
            }
            Spacer(Modifier.height(Space.x2))
            SheetNote("8 dp grid. 4 dp only inside glyphs, chips and type. Touch targets are at least 48 dp; buttons are 56 dp.")
        }
        Spacer(Modifier.height(Space.x6))
        SheetSection("Radii") {
            Row(horizontalArrangement = Arrangement.spacedBy(Space.x5)) {
                Corner(Radius.tape, "tape  2", "tape, buttons, keys")
                Corner(Radius.box, "box  8", "choice list")
                Corner(Radius.bubble, "bubble  16", "reel tile")
            }
        }
        Spacer(Modifier.height(Space.x6))
        SheetSection("Glyphs") {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(Space.x2), verticalArrangement = Arrangement.spacedBy(Space.x2)) {
                GlyphCell("Cassette") { Glyphs.Cassette(Ink.ink, Space.x3) }
                GlyphCell("Tick") { Glyphs.Tick(Ink.ink, Space.x2) }
                GlyphCell("OpenRing") { Glyphs.OpenRing(Ink.ink, Space.x3) }
                GlyphCell("PendingRing") { Glyphs.PendingRing(Ink.rule, Space.x3) }
                GlyphCell("Arrow") { Glyphs.Arrow(Ink.ink, Space.x2) }
                GlyphCell("Kebab") { Glyphs.Kebab(Ink.ink, Space.x3) }
            }
            Spacer(Modifier.height(Space.x2))
            SheetNote("Drawn on a 24 or 16 unit grid with square ends and mitred joins, in ink.")
        }
    }
}

@Composable
private fun Step(name: String, step: Dp) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(step).background(Ink.oxide))
        Spacer(Modifier.height(Space.x1))
        SheetCaption("${step.value.toInt()}")
        SheetCaption(name)
    }
}

@Composable
private fun Corner(radius: Dp, name: String, use: String) {
    Column {
        Box(Modifier.size(Space.x8).border(2.dp, Ink.ink, RoundedCornerShape(radius)))
        Spacer(Modifier.height(Space.x1))
        SheetCaption(name)
        SheetCaption(use)
    }
}

@Composable
private fun GlyphCell(name: String, glyph: @Composable () -> Unit) {
    Column(Modifier.width(Space.x8 + Space.x3), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(Space.x6).border(1.dp, Ink.hairline), contentAlignment = Alignment.Center) { glyph() }
        Spacer(Modifier.height(Space.x1))
        SheetCaption(name)
    }
}

