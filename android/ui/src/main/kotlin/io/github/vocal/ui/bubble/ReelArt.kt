package io.github.vocal.ui.bubble

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.R
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import kotlin.math.roundToInt

private val lift = 3.dp
private const val LAMP_X = 165f / 192f
private const val LAMP_Y = 27f / 192f
private const val HALO_SPREAD = 2.6f
private const val HALO_STRENGTH = 0.7f

@Composable
internal fun ReelArt(size: Dp, layers: ReelLayers, modifier: Modifier = Modifier) {
    val stone = ImageBitmap.imageResource(R.drawable.bubble_stone)
    val pack = ImageBitmap.imageResource(R.drawable.bubble_pack)
    val hub = ImageBitmap.imageResource(R.drawable.bubble_hub)
    val lampOff = ImageBitmap.imageResource(R.drawable.bubble_lamp_off)
    val lampGlow = ImageBitmap.imageResource(R.drawable.bubble_lamp_glow)
    Canvas(
        modifier
            .size(size)
            .drawBehind {
                val corner = CornerRadius(Radius.bubble.toPx())
                drawRoundRect(Ink.ink.copy(alpha = 0.12f), Offset(0f, lift.toPx()), this.size, corner)
            }
            .clip(RoundedCornerShape(Radius.bubble)),
    ) {
        val fill = IntSize(this.size.width.roundToInt(), this.size.height.roundToInt())
        val tint = ColorFilter.tint(layers.glow.copy(alpha = 1f))
        drawImage(stone, dstSize = fill, filterQuality = FilterQuality.High)
        scale(HALO_SPREAD, Offset(this.size.width * LAMP_X, this.size.height * LAMP_Y)) {
            drawImage(lampGlow, dstSize = fill, alpha = layers.glow.alpha * HALO_STRENGTH, colorFilter = tint, filterQuality = FilterQuality.High)
        }
        rotate(layers.angle) {
            drawImage(pack, dstSize = fill, filterQuality = FilterQuality.High)
            drawImage(hub, dstSize = fill, filterQuality = FilterQuality.High)
        }
        layers.ring?.draw(this)
        drawImage(lampOff, dstSize = fill, filterQuality = FilterQuality.High)
        drawImage(lampGlow, dstSize = fill, alpha = layers.glow.alpha, colorFilter = tint, filterQuality = FilterQuality.High)
    }
}
