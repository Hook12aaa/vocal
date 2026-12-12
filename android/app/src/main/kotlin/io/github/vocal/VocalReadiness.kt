package io.github.vocal

import android.content.Context
import io.github.vocal.audio.micGranted
import io.github.vocal.core.Readiness
import io.github.vocal.setup.ModelDownloader

class VocalReadiness(private val context: Context, private val downloads: ModelDownloader) : Readiness {
    override val micGranted: Boolean
        get() = context.micGranted()

    override val modelInstalled: Boolean
        get() = downloads.installed.value

    override val downloadFailed: Boolean
        get() = downloads.failed.value
}
