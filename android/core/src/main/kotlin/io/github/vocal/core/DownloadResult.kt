package io.github.vocal.core

sealed interface DownloadResult {
    data object Done : DownloadResult
    data object Failed : DownloadResult
    data object StorageFull : DownloadResult
}
