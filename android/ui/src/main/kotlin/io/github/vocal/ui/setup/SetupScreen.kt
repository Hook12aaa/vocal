package io.github.vocal.ui.setup

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.bubble.ReelArt
import io.github.vocal.ui.bubble.ReelLayers
import io.github.vocal.ui.parts.JCardHeader
import io.github.vocal.ui.steps.SetupTracks
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Measure
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

internal const val SETUP_TITLE = "Let's set up Vocal"
private val hero = 72.dp

@Composable
fun SetupScreen(state: SetupScreenState, actions: SetupActions) {
    BoxWithConstraints(Modifier.fillMaxSize().background(Ink.paper)) {
        when {
            state.ready -> DoneScreen()
            maxWidth >= Measure.wideFrom -> WideSetupLayout(state, actions)
            else -> NarrowSetupLayout(state, actions)
        }
    }
}

@Composable
private fun NarrowSetupLayout(state: SetupScreenState, actions: SetupActions) {
    Column(Modifier.fillMaxSize()) {
        JCardHeader("Setup")
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = Space.gutter)) {
            Spacer(Modifier.height(Space.x4))
            ReelArt(hero, ReelLayers.still)
            Spacer(Modifier.height(Space.x3))
            BasicText(SETUP_TITLE, Modifier.semantics { heading() }, style = Type.display)
            Spacer(Modifier.height(Space.x2))
            SetupTracks(state.progress) { step, stepState -> RestrictedSettingsDetail(step, stepState) }
            Spacer(Modifier.height(Space.x3))
        }
        SetupFooter(state, state.downloadLine, inset = 0.dp, foldSurface = Ink.paperDeep, actions)
    }
}
