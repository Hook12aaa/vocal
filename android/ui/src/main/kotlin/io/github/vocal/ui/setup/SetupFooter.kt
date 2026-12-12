package io.github.vocal.ui.setup

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import io.github.vocal.ui.parts.PinnedFooter
import io.github.vocal.ui.parts.PrimaryButton
import io.github.vocal.ui.steps.title
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Space

@Composable
internal fun SetupFooter(
    state: SetupScreenState,
    line: DownloadLineContent,
    inset: Dp,
    foldSurface: Color,
    actions: SetupActions,
) {
    val next = state.progress.next
    val onStep = actions.onStep
    if (line == DownloadLineContent.None && !state.askMobileData && next == null) return
    PinnedFooter(folded = state.askMobileData, surface = if (state.askMobileData) foldSurface else Ink.paper, inset = inset) {
        if (line != DownloadLineContent.None) {
            DownloadLine(line, actions.onRetryDownload, Modifier.padding(horizontal = Space.gutter))
            Spacer(Modifier.height(Space.x2))
        }
        when {
            state.askMobileData -> MobileDataFold(actions.onDownloadNow, actions.onWaitForWifi)
            next != null -> PrimaryButton(next.title, onClick = { onStep(next) })
        }
    }
}
