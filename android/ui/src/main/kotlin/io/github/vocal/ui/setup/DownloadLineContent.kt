package io.github.vocal.ui.setup

sealed interface DownloadLineContent {
    data object None : DownloadLineContent
    data object Waiting : DownloadLineContent
    data object Failed : DownloadLineContent
    data class Progress(val fraction: Float) : DownloadLineContent
}
