package io.github.vocal.core

enum class Jam(val asksForTap: Boolean) {
    MicAccessOff(true),
    ModelMissing(true),
    DownloadFailed(true),
    TranscriptionFailed(true),
    StorageFull(false),
    MicBusy(true),
}
