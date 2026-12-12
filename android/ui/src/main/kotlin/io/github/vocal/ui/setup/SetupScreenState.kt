package io.github.vocal.ui.setup

import io.github.vocal.core.SetupProgress

data class SetupScreenState(
    val progress: SetupProgress,
    val downloadFraction: Float?,
    val downloadFailed: Boolean,
    val askMobileData: Boolean,
    val modelInstalled: Boolean,
) {
    val ready: Boolean = progress.done && modelInstalled

    val downloadLine: DownloadLineContent = when {
        modelInstalled -> DownloadLineContent.None
        downloadFailed -> DownloadLineContent.Failed
        downloadFraction == null -> DownloadLineContent.Waiting
        else -> DownloadLineContent.Progress(downloadFraction)
    }
}
