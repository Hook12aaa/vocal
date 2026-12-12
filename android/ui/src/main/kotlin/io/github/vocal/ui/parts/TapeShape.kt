package io.github.vocal.ui.parts

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection

class TapeShape(private val cut: Dp) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density): Outline {
        val slant = with(density) { cut.toPx() }
        val path = Path().apply {
            moveTo(0f, 0f)
            lineTo(size.width - slant, 0f)
            lineTo(size.width, size.height)
            lineTo(slant, size.height)
            close()
        }
        return Outline.Generic(path)
    }
}

internal fun DrawScope.drawOutlineDropped(outline: Outline, color: Color, dropPx: Float) {
    translate(top = dropPx) { drawOutline(outline, color) }
}
