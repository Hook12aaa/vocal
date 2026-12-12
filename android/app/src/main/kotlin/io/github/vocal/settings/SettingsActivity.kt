package io.github.vocal.settings

import android.content.Intent
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import io.github.vocal.VocalApp
import io.github.vocal.core.MicChoice
import io.github.vocal.core.MicOption
import io.github.vocal.history.HistoryActivity
import io.github.vocal.screen.edgeToEdgeOnPaper
import io.github.vocal.setup.SetupProbe
import io.github.vocal.setup.SetupSteps
import io.github.vocal.ui.settings.SettingsScreen
import io.github.vocal.ui.settings.SettingsScreenState

class SettingsActivity : ComponentActivity() {
    private val app: VocalApp
        get() = application as VocalApp
    private val steps = SetupSteps(this, { app.strings }, ::show)
    private lateinit var probe: SetupProbe
    private lateinit var screen: MutableState<SettingsScreenState>
    private val micChanges = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) = show()

        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) = show()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        probe = SetupProbe(this)
        screen = mutableStateOf(current())
        edgeToEdgeOnPaper()
        setContent {
            SettingsScreen(screen.value, onChoose = ::choose, onStep = steps::open, onHistory = ::openHistory)
        }
    }

    override fun onStart() {
        super.onStart()
        getSystemService(AudioManager::class.java).registerAudioDeviceCallback(micChanges, Handler(Looper.getMainLooper()))
    }

    override fun onResume() {
        super.onResume()
        show()
    }

    override fun onStop() {
        getSystemService(AudioManager::class.java).unregisterAudioDeviceCallback(micChanges)
        super.onStop()
    }

    private fun choose(option: MicOption) {
        app.micPreference.choose(option)
        show()
    }

    private fun openHistory() {
        startActivity(Intent(this, HistoryActivity::class.java))
    }

    private fun show() {
        val now = current()
        screen.value = now
        app.controller.progressSeen(now.progress)
    }

    private fun current(): SettingsScreenState {
        val connected = app.mics.connected().keys.toList()
        return SettingsScreenState(probe.progress(), MicChoice.options(connected), MicChoice.chosen(app.micPreference.chosenKey, connected))
    }
}
