package io.github.vocal.ui.sheet

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import io.github.vocal.core.BubbleCopy
import io.github.vocal.ui.parts.RESTRICTED_SETTINGS_SENTENCE
import io.github.vocal.ui.setup.SETUP_TITLE
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Numerals
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
fun TypeSection(modifier: Modifier = Modifier) {
    SheetSection("Type", modifier) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.x3)) {
            Specimen(AnnotatedString(SETUP_TITLE), Type.display, "display", "Atkinson Hyperlegible Bold")
            Specimen(AnnotatedString("Allow microphone"), Type.title, "title", "Atkinson Hyperlegible Bold")
            Specimen(AnnotatedString("Download now"), Type.button, "button", "Atkinson Hyperlegible Bold")
            Specimen(AnnotatedString("Microphone"), Type.bodyLarge, "bodyLarge", "Atkinson Hyperlegible Regular")
            Specimen(AnnotatedString(RESTRICTED_SETTINGS_SENTENCE), Type.body, "body", "Atkinson Hyperlegible Regular, inkSoft")
            Specimen(AnnotatedString("MICROPHONE"), Type.stamp, "stamp", "Archivo Expanded Heavy, caps +0.16 em")
            Column {
                Box(Modifier.background(Ink.ink).padding(horizontal = Space.x1, vertical = Space.half)) { BasicText("SETUP", style = Type.note) }
                Spacer(Modifier.height(Space.half))
                SheetCaption("note  ·  Archivo Expanded Bold, caps +0.16 em, on ink  ·  12/16 sp")
            }
            Specimen(Numerals.inMono(BubbleCopy.gettingReady(0.4f)), Type.tape, "tape", "Archivo Expanded Heavy, numbers in mono")
            Specimen(AnnotatedString("01  40%  600 MB"), Type.counter, "counter", "IBM Plex Mono SemiBold")
            Specimen(AnnotatedString("#ECEBE6  15.4:1"), Type.caption, "caption", "IBM Plex Mono Medium")
        }
    }
}

@Composable
private fun Specimen(sample: AnnotatedString, style: TextStyle, name: String, face: String) {
    Column {
        BasicText(sample, style = style)
        Spacer(Modifier.height(Space.half))
        SheetCaption("$name  ·  $face  ·  ${style.fontSize.value.toInt()}/${style.lineHeight.value.toInt()} sp")
    }
}
