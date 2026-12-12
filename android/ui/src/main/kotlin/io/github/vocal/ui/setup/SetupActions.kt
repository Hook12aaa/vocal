package io.github.vocal.ui.setup

import io.github.vocal.core.SetupStep

data class SetupActions(
    val onStep: (SetupStep) -> Unit,
    val onDownloadNow: () -> Unit,
    val onWaitForWifi: () -> Unit,
    val onRetryDownload: () -> Unit,
)
