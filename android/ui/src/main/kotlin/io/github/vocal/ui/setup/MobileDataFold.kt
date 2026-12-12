package io.github.vocal.ui.setup

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import io.github.vocal.ui.parts.PrimaryButton
import io.github.vocal.ui.parts.SecondaryButton
import io.github.vocal.ui.theme.Numerals
import io.github.vocal.ui.theme.Space
import io.github.vocal.ui.theme.Type

@Composable
internal fun MobileDataFold(onDownloadNow: () -> Unit, onWaitForWifi: () -> Unit, modifier: Modifier = Modifier) {
    Column(modifier) {
        BasicText(
            Numerals.inMono("Download 600 MB using mobile data?"),
            Modifier.padding(horizontal = Space.gutter),
            style = Type.title,
        )
        Spacer(Modifier.height(Space.x3))
        SecondaryButton("Wait for Wi-Fi", onClick = onWaitForWifi)
        Spacer(Modifier.height(Space.x2))
        PrimaryButton("Download now", onClick = onDownloadNow)
    }
}
