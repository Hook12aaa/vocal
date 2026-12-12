package io.github.vocal.ui.sheet

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import io.github.vocal.core.BubbleCopy
import io.github.vocal.ui.SetupFixtures.micGranted
import io.github.vocal.ui.parts.JCardHeader
import io.github.vocal.ui.parts.PrimaryButton
import io.github.vocal.ui.parts.ProgressRule
import io.github.vocal.ui.setup.RestrictedSettingsDetail
import io.github.vocal.ui.setup.SETUP_TITLE
import io.github.vocal.ui.steps.SetupTracks
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Numerals
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private val phoneWidth = 412.dp
private val phoneHeight = 840.dp

@Composable
fun AnatomySection(modifier: Modifier = Modifier) {
    SheetSection("One screen · Flip main, 412 dp", modifier) {
        Box(Modifier.size(phoneWidth, phoneHeight).background(Ink.paper).border(1.dp, Ink.hairline)) {
            Column(Modifier.fillMaxWidth()) {
                JCardHeader("Setup")
                Column(Modifier.padding(horizontal = Space.gutter)) {
                    Spacer(Modifier.height(Space.x4))
                    BasicText(SETUP_TITLE, style = Type.display)
                    Spacer(Modifier.height(Space.x2))
                    SetupTracks(micGranted, detail = { step, stepState -> RestrictedSettingsDetail(step, stepState) })
                }
            }
            Column(Modifier.align(Alignment.BottomCenter).fillMaxWidth()) {
                Column(Modifier.padding(horizontal = Space.gutter)) {
                    BasicText(Numerals.inMono(BubbleCopy.gettingReady(0.4f)), style = Type.body.copy(color = Ink.ink))
                    Spacer(Modifier.height(Space.x1))
                    ProgressRule(0.4f)
                }
                Spacer(Modifier.height(Space.x3))
                PrimaryButton("Turn on Vocal", onClick = {})
                Spacer(Modifier.height(Space.x2))
                NavigationBarStandIn()
            }
        }
        Spacer(Modifier.height(Space.x2))
        SheetNote("One 16 dp gutter for text and tape alike. Step rows carry state only. The one action on a screen is the yellow tape, pinned above the navigation bar inset.")
    }
}

@Composable
private fun NavigationBarStandIn() {
    Box(Modifier.fillMaxWidth().height(Space.x3), contentAlignment = Alignment.Center) {
        Box(Modifier.width(108.dp).height(Space.half).background(Ink.ink.copy(alpha = 0.4f)))
    }
}
