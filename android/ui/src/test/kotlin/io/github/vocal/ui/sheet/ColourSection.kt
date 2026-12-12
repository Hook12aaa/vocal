package io.github.vocal.ui.sheet

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type
import io.github.vocal.ui.theme.WcagContrast

private class Swatch(val name: String, val color: Color, val role: String, val against: String, val ground: Color)

private val swatches = listOf(
    Swatch("paper", Ink.paper, "surface", "ink", Ink.ink),
    Swatch("paperDeep", Ink.paperDeep, "footer, side panel, pressed", "ink", Ink.ink),
    Swatch("ink", Ink.ink, "text, header, done", "paper", Ink.paper),
    Swatch("inkSoft", Ink.inkSoft, "secondary text, waiting", "paper", Ink.paper),
    Swatch("rule", Ink.rule, "splice rule, pending ring", "paper", Ink.paper),
    Swatch("label", Ink.label, "primary action, bubble messages", "ink", Ink.ink),
    Swatch("labelLip", Ink.labelLip, "the 3 dp lip under tape", "paper", Ink.paper),
    Swatch("oxide", Ink.oxide, "progress fill", "paper", Ink.paper),
    Swatch("stone", BitmapInks.stone, "bubble tile", "ink", Ink.ink),
    Swatch("shell", BitmapInks.shell, "lamp bezel", "paper", Ink.paper),
    Swatch("rec", Ink.rec, "lamp: recording", "shell", BitmapInks.shell),
    Swatch("read", Ink.read, "lamp and ring: reading", "shell", BitmapInks.shell),
    Swatch("jam", Ink.jam, "lamp: needs fixing", "shell", BitmapInks.shell),
)

@Composable
fun ColourSection(modifier: Modifier = Modifier) {
    SheetSection("Colour", modifier) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.x2)) {
            swatches.forEach { SwatchRow(it) }
        }
        Spacer(Modifier.size(Space.x3))
        SheetNote("Yellow tape is the only emphasis. Signal colours light only the lamp and the reading ring. Ratios are WCAG, computed from these tokens.")
    }
}

@Composable
private fun SwatchRow(swatch: Swatch) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        val shape = RoundedCornerShape(Radius.tape)
        Box(Modifier.size(Space.x6).background(swatch.color, shape).border(1.dp, Ink.hairline, shape))
        Spacer(Modifier.width(Space.x2))
        Column(Modifier.weight(1f)) {
            BasicText(swatch.name, style = Type.counter.copy(fontSize = 15.sp, lineHeight = 20.sp))
            SheetNote(swatch.role)
        }
        Column(horizontalAlignment = Alignment.End) {
            SheetCaption("#%06X".format(swatch.color.toArgb() and 0xFFFFFF))
            SheetCaption("%.1f:1 on %s".format(WcagContrast.ratio(swatch.color, swatch.ground), swatch.against))
        }
    }
}
