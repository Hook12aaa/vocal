package io.github.vocal.ui.setup

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.bubble.ReelArt
import io.github.vocal.ui.bubble.ReelLayers
import io.github.vocal.ui.parts.JCardHeader
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private val sketchWidth = 240.dp
private val sketchHeight = 144.dp
private val reelOnSketch = 72.dp
private val messageWidth = 296.dp
private val keyRows = listOf(10, 9, 7)

@Composable
internal fun DoneScreen() {
    Column(Modifier.fillMaxSize()) {
        JCardHeader("Setup")
        Column(
            Modifier
                .weight(1f)
                .fillMaxWidth()
                .navigationBarsPadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = Space.gutter, vertical = Space.x5),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center,
        ) {
            KeyboardWithReel()
            Spacer(Modifier.height(Space.x5))
            Column(
                Modifier.widthIn(max = messageWidth).semantics(mergeDescendants = true) {},
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                BasicText("You're ready.", style = Type.display.copy(textAlign = TextAlign.Center))
                Spacer(Modifier.height(Space.x1))
                BasicText(
                    "Open any app and tap the reel above your keyboard.",
                    style = Type.bodyLarge.copy(color = Ink.inkSoft, textAlign = TextAlign.Center),
                )
            }
            Spacer(Modifier.height(Space.x8))
        }
    }
}

@Composable
private fun KeyboardWithReel() {
    Box(Modifier.size(sketchWidth, sketchHeight)) {
        Canvas(Modifier.fillMaxSize()) {
            val stroke = 2.dp.toPx()
            val keyStroke = 1.5.dp.toPx()
            val keyInk = Ink.ink.copy(alpha = 0.55f)
            val top = size.height * 0.44f
            drawRoundRect(
                Ink.ink,
                Offset(stroke / 2f, top),
                Size(size.width - stroke, size.height - top - stroke / 2f),
                CornerRadius(Radius.box.toPx()),
                style = Stroke(stroke),
            )
            val pad = Space.x1.toPx() + 2.dp.toPx()
            val gap = 5.dp.toPx()
            val inner = size.width - pad * 2f
            val keyWidth = (inner - gap * 9f) / 10f
            val keyHeight = (size.height - top - pad * 2f - gap * 3f) / 4f
            val keyCorner = CornerRadius(Radius.tape.toPx())
            keyRows.forEachIndexed { row, count ->
                val rowWidth = count * keyWidth + (count - 1) * gap
                val left = pad + (inner - rowWidth) / 2f
                repeat(count) { key ->
                    drawRoundRect(
                        keyInk,
                        Offset(left + key * (keyWidth + gap), top + pad + row * (keyHeight + gap)),
                        Size(keyWidth, keyHeight),
                        keyCorner,
                        style = Stroke(keyStroke),
                    )
                }
            }
            val spaceBar = keyWidth * 5f + gap * 4f
            drawRoundRect(
                keyInk,
                Offset((size.width - spaceBar) / 2f, top + pad + 3 * (keyHeight + gap)),
                Size(spaceBar, keyHeight),
                keyCorner,
                style = Stroke(keyStroke),
            )
        }
        ReelArt(reelOnSketch, ReelLayers.still, Modifier.align(Alignment.TopEnd).offset(x = -Space.x1, y = -Space.x1))
    }
}
