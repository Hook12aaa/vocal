package io.github.vocal.ui.setup

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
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
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private val spineWidth = 360.dp
private val spineHero = 128.dp
private val trackInset = Space.x5

@Composable
internal fun WideSetupLayout(state: SetupScreenState, actions: SetupActions) {
    Column(Modifier.fillMaxSize()) {
        JCardHeader("Setup")
        Row(Modifier.weight(1f).fillMaxWidth()) {
            Spine(state, actions.onRetryDownload)
            Box(Modifier.width(1.5.dp).fillMaxHeight().background(Ink.ink))
            Column(Modifier.weight(1f).fillMaxHeight()) {
                SetupTracks(
                    state.progress,
                    Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = trackInset, vertical = Space.x3),
                ) { step, stepState -> RestrictedSettingsDetail(step, stepState) }
                SetupFooter(state, DownloadLineContent.None, inset = trackInset - Space.gutter, foldSurface = Ink.paper, actions)
            }
        }
    }
}

@Composable
private fun Spine(state: SetupScreenState, onRetryDownload: () -> Unit) {
    Column(
        Modifier
            .width(spineWidth)
            .fillMaxHeight()
            .background(Ink.paperDeep)
            .navigationBarsPadding()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = Space.x5, vertical = Space.x5),
        verticalArrangement = Arrangement.Center,
    ) {
        ReelArt(spineHero, ReelLayers.still)
        Spacer(Modifier.height(Space.x4))
        BasicText(SETUP_TITLE, Modifier.semantics { heading() }, style = Type.display)
        if (state.downloadLine != DownloadLineContent.None) {
            Spacer(Modifier.height(Space.x5))
            DownloadLine(state.downloadLine, onRetryDownload)
        }
    }
}
