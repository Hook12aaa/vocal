package io.github.vocal.setup

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import io.github.vocal.VocalApp
import io.github.vocal.core.SetupProgress
import io.github.vocal.screen.edgeToEdgeOnPaper
import io.github.vocal.settings.SettingsActivity
import io.github.vocal.ui.setup.SetupActions
import io.github.vocal.ui.setup.SetupScreen
import io.github.vocal.ui.setup.SetupScreenState

class SetupActivity : ComponentActivity() {
    private val app: VocalApp
        get() = application as VocalApp
    private val steps = SetupSteps(this, { app.strings }, ::probeAgain)
    private lateinit var probe: SetupProbe
    private lateinit var progress: MutableState<SetupProgress>
    private var readyWhenLeft = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        probe = SetupProbe(this)
        val now = probe.progress()
        if (savedInstanceState == null && now.done && app.downloads.installed.value) {
            openSettings()
            return
        }
        progress = mutableStateOf(now)
        edgeToEdgeOnPaper()
        val downloads = app.downloads
        val actions = SetupActions(
            onStep = steps::open,
            onDownloadNow = downloads::downloadNow,
            onWaitForWifi = downloads::waitForWifi,
            onRetryDownload = app::retryDownload,
        )
        setContent {
            val fraction by downloads.fraction.collectAsState()
            val failed by downloads.failed.collectAsState()
            val asking by downloads.asking.collectAsState()
            val installed by downloads.installed.collectAsState()
            SetupScreen(SetupScreenState(progress.value, fraction, failed, asking, installed), actions)
        }
    }

    override fun onResume() {
        super.onResume()
        probeAgain()
    }

    override fun onStop() {
        super.onStop()
        readyWhenLeft = progress.value.done && app.downloads.installed.value
    }

    override fun onRestart() {
        super.onRestart()
        if (readyWhenLeft) openSettings()
    }

    private fun probeAgain() {
        val now = probe.progress()
        progress.value = now
        app.controller.progressSeen(now)
    }

    private fun openSettings() {
        startActivity(Intent(this, SettingsActivity::class.java))
        finish()
    }
}
