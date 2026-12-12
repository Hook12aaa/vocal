package io.github.vocal.ui.setup

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import io.github.vocal.core.BubbleCopy
import io.github.vocal.ui.parts.ProgressRule
import io.github.vocal.ui.parts.focusRing
import io.github.vocal.ui.parts.rememberTouch
import io.github.vocal.ui.parts.tappable
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Numerals
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

private val lineText = Type.body.copy(color = Ink.ink)

@Composable
internal fun DownloadLine(content: DownloadLineContent, onRetryDownload: () -> Unit, modifier: Modifier = Modifier) {
    when (content) {
        DownloadLineContent.None -> Unit
        DownloadLineContent.Failed -> FailedLine(onRetryDownload, modifier)
        DownloadLineContent.Waiting, is DownloadLineContent.Progress ->
            ProgressLine(if (content is DownloadLineContent.Progress) content.fraction else 0f, modifier)
    }
}

@Composable
private fun ProgressLine(fraction: Float, modifier: Modifier) {
    Column(modifier.fillMaxWidth()) {
        BasicText(Numerals.inMono(BubbleCopy.gettingReady(fraction)), style = lineText)
        Spacer(Modifier.height(Space.x1))
        ProgressRule(fraction)
    }
}

@Composable
private fun FailedLine(onRetryDownload: () -> Unit, modifier: Modifier) {
    val touch = rememberTouch()
    Box(
        modifier
            .fillMaxWidth()
            .heightIn(min = Space.x6)
            .focusRing(touch.focused, Space.half, Radius.tape)
            .tappable(touch, Role.Button, onRetryDownload),
        contentAlignment = Alignment.CenterStart,
    ) {
        BasicText(
            BubbleCopy.couldntDownload,
            style = lineText.copy(
                fontWeight = FontWeight.Bold,
                color = if (touch.pressed) Ink.inkSoft else Ink.ink,
                textDecoration = TextDecoration.Underline,
            ),
        )
    }
}
