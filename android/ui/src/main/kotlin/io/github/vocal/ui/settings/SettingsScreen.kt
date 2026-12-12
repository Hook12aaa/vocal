package io.github.vocal.ui.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import io.github.vocal.core.MicOption
import io.github.vocal.core.SetupStep
import io.github.vocal.ui.parts.ChoiceList
import io.github.vocal.ui.parts.JCardHeader
import io.github.vocal.ui.parts.LinkRow
import io.github.vocal.ui.parts.PinnedFooter
import io.github.vocal.ui.parts.PrimaryButton
import io.github.vocal.ui.parts.SpliceRule
import io.github.vocal.ui.parts.StampText
import io.github.vocal.ui.steps.SetupTracks
import io.github.vocal.ui.steps.title
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Measure
import io.github.vocal.ui.theme.Space

@Composable
fun SettingsScreen(state: SettingsScreenState, onChoose: (MicOption) -> Unit, onStep: (SetupStep) -> Unit, onHistory: () -> Unit) {
    Column(Modifier.fillMaxSize().background(Ink.paper)) {
        JCardHeader("Settings")
        Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
            Column(
                Modifier
                    .widthIn(max = Measure.readable)
                    .fillMaxWidth()
                    .then(if (state.progress.next == null) Modifier.navigationBarsPadding() else Modifier)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = Space.gutter, vertical = Space.x4),
            ) {
                StampText("Microphone", Ink.inkSoft, Modifier.semantics { heading() })
                Spacer(Modifier.height(Space.x2))
                ChoiceList(state.mics, state.chosen, label = ::micLabel, onChoose = onChoose)
                Spacer(Modifier.height(Space.x4))
                SpliceRule()
                Spacer(Modifier.height(Space.x1))
                LinkRow("History", onClick = onHistory)
                Spacer(Modifier.height(Space.x1))
                SpliceRule()
                Spacer(Modifier.height(Space.x3))
                StampText("Setup", Ink.inkSoft, Modifier.semantics { heading() })
                Spacer(Modifier.height(Space.x1))
                SetupTracks(state.progress)
            }
        }
        state.progress.next?.let { next ->
            PinnedFooter(folded = false, surface = Ink.paper, inset = 0.dp) {
                PrimaryButton(next.title, onClick = { onStep(next) })
            }
        }
    }
}

private fun micLabel(option: MicOption): String =
    when (option) {
        MicOption.Phone -> "Phone mic"
        is MicOption.External -> option.mic.name
    }
