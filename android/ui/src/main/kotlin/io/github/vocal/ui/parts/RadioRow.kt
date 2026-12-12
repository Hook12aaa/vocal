package io.github.vocal.ui.parts

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun RadioRow(text: String, selected: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val touch = rememberTouch()
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = Space.x7)
            .selectable(selected = selected, interactionSource = touch.source, indication = null, role = Role.RadioButton, onClick = onClick)
            .background(if (touch.pressed) Ink.paperDeep else Color.Transparent)
            .focusRing(touch.focused, -Space.half, Radius.tape)
            .padding(horizontal = Space.x2),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        RadioMark(selected)
        Spacer(Modifier.width(Space.x2))
        BasicText(text, style = Type.bodyLarge.copy(fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal))
    }
}

@Composable
private fun RadioMark(selected: Boolean) {
    Canvas(Modifier.size(Space.x3)) {
        val stroke = 2.dp.toPx()
        drawCircle(Ink.ink, size.width / 2f - stroke / 2f, style = Stroke(stroke))
        if (selected) drawCircle(Ink.ink, 6.dp.toPx())
    }
}
