package io.github.vocal.access

import android.content.Context
import android.content.Intent
import android.provider.Settings
import io.github.vocal.history.HistoryActivity

class Destinations(private val context: Context) {
    fun openHistory() {
        context.startActivity(Intent(context, HistoryActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    fun openSetup() {
        val setup = checkNotNull(context.packageManager.getLaunchIntentForPackage(context.packageName)) { "Vocal has no launcher activity to open setup" }
        context.startActivity(setup.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    fun openStorageSettings() {
        val storage = Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS)
        val destination = if (storage.resolveActivity(context.packageManager) != null) storage else Intent(Settings.ACTION_SETTINGS)
        context.startActivity(destination.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}
