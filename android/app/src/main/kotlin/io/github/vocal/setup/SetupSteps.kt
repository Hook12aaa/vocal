package io.github.vocal.setup

import android.Manifest
import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import io.github.vocal.core.SetupStep
import io.github.vocal.prefs.StoredMicRefusal
import io.github.vocal.prefs.StoredStrings

class SetupSteps(
    private val activity: ComponentActivity,
    private val strings: () -> StoredStrings,
    private val answered: () -> Unit,
) {
    private val microphone = activity.registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (!granted) refused()
        answered()
    }

    @SuppressLint("BatteryLife")
    fun open(step: SetupStep) {
        when (step) {
            SetupStep.Microphone -> microphone.launch(Manifest.permission.RECORD_AUDIO)
            SetupStep.TurnOn -> openEither(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS), appInfo())
            SetupStep.KeepAwake -> openEither(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, packageUri()),
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            )
        }
    }

    private fun refused() {
        val stored = strings()
        when {
            activity.shouldShowRequestPermissionRationale(Manifest.permission.RECORD_AUDIO) -> StoredMicRefusal.remember(stored)
            StoredMicRefusal.refusedBefore(stored) -> activity.startActivity(appInfo())
        }
    }

    private fun openEither(wanted: Intent, fallback: Intent) {
        try {
            activity.startActivity(wanted)
        } catch (missing: ActivityNotFoundException) {
            activity.startActivity(fallback)
        }
    }

    private fun appInfo(): Intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri())

    private fun packageUri(): Uri = Uri.fromParts("package", activity.packageName, null)
}
