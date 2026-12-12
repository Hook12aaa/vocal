package io.github.vocal.ui.sheet

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.parts.ChoiceList
import io.github.vocal.ui.parts.DoneChip
import io.github.vocal.ui.parts.InkOutlineFace
import io.github.vocal.ui.parts.PrimaryButton
import io.github.vocal.ui.parts.ProgressRule
import io.github.vocal.ui.parts.RestrictedSettingsHelp
import io.github.vocal.ui.parts.SecondaryButton
import io.github.vocal.ui.parts.StampText
import io.github.vocal.ui.parts.StepRow
import io.github.vocal.ui.parts.StepState
import io.github.vocal.ui.parts.TapeFace
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space

private val partWidth = 360.dp

@Composable
fun PartsSection(modifier: Modifier = Modifier) {
    SheetSection("Parts", modifier) {
        Row(horizontalArrangement = Arrangement.spacedBy(Space.x6)) {
            Column(Modifier.width(partWidth)) {
                Part("PrimaryButton · rest") { ScreenEdge { PrimaryButton("Download now", onClick = {}) } }
                Part("PrimaryButton · pressed, sunk onto its lip") {
                    ScreenEdge { TapeFace("Download now", pressed = true, focused = false, modifier = Modifier.padding(horizontal = Space.gutter)) }
                }
                Part("PrimaryButton · focused") {
                    ScreenEdge { TapeFace("Download now", pressed = false, focused = true, modifier = Modifier.padding(horizontal = Space.gutter)) }
                }
                Part("SecondaryButton · rest") { ScreenEdge { SecondaryButton("Wait for Wi-Fi", onClick = {}) } }
                Part("SecondaryButton · pressed") {
                    ScreenEdge { InkOutlineFace("Wait for Wi-Fi", pressed = true, focused = false, modifier = Modifier.padding(horizontal = Space.gutter)) }
                }
                Part("SecondaryButton · focused") {
                    ScreenEdge { InkOutlineFace("Wait for Wi-Fi", pressed = false, focused = true, modifier = Modifier.padding(horizontal = Space.gutter)) }
                }
                SheetCaption("Both are 56 dp high, lip included, and span the screen less the 16 dp gutter each side. Dashed lines are the screen edges.")
            }
            Column(Modifier.width(partWidth)) {
                Part("StepRow · Done, Next, Waiting") {
                    StepRow(1, "Allow microphone", StepState.Done)
                    StepRow(2, "Turn on Vocal", StepState.Next)
                    StepRow(3, "Keep Vocal awake", StepState.Waiting)
                }
                Part("DoneChip · StampText") {
                    Row {
                        DoneChip()
                        Spacer(Modifier.width(Space.x3))
                        Box(Modifier.height(Space.x3 + Space.half).padding(top = Space.x1)) { StampText("Microphone", Ink.inkSoft) }
                    }
                }
                Part("ChoiceList · RadioRows in an 8 dp box") {
                    ChoiceList(listOf("Phone mic", "Galaxy Buds3 Pro"), chosen = "Phone mic", label = { it }, onChoose = {})
                }
                Part("ProgressRule · 0, 40, 100") {
                    Column(verticalArrangement = Arrangement.spacedBy(Space.x2)) {
                        ProgressRule(0f)
                        ProgressRule(0.4f)
                        ProgressRule(1f)
                    }
                }
                Part("RestrictedSettingsHelp · each arrow travels with its key") { RestrictedSettingsHelp() }
            }
        }
    }
}

@Composable
private fun Part(name: String, content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxWidth().padding(bottom = Space.x4)) {
        SheetCaption(name)
        Spacer(Modifier.height(Space.x1))
        content()
    }
}

@Composable
private fun ScreenEdge(content: @Composable () -> Unit) {
    Box(
        Modifier.fillMaxWidth().padding(vertical = Space.x1).drawBehind {
            val dashes = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 3.dp.toPx()))
            val stroke = 1.dp.toPx()
            drawLine(Ink.rule, Offset(stroke / 2, 0f), Offset(stroke / 2, size.height), stroke, pathEffect = dashes)
            drawLine(Ink.rule, Offset(size.width - stroke / 2, 0f), Offset(size.width - stroke / 2, size.height), stroke, pathEffect = dashes)
        },
    ) { content() }
}
