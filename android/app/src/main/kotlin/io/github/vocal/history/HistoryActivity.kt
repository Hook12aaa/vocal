package io.github.vocal.history

import android.content.pm.PackageManager
import android.os.Bundle
import android.text.format.DateFormat
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.mutableStateOf
import androidx.lifecycle.lifecycleScope
import io.github.vocal.VocalApp
import io.github.vocal.clipboard.SensitiveClip
import io.github.vocal.core.Retention
import io.github.vocal.screen.edgeToEdgeOnPaper
import io.github.vocal.ui.history.HistoryScreen
import io.github.vocal.ui.history.HistoryScreenState
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import kotlinx.coroutines.launch

class HistoryActivity : ComponentActivity() {
    private val app: VocalApp
        get() = application as VocalApp
    private val screen = mutableStateOf<HistoryScreenState?>(null)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        edgeToEdgeOnPaper()
        setContent {
            screen.value?.let { shown ->
                HistoryScreen(shown, onKeepFor = ::keepFor, onCopy = ::copy, onDelete = ::delete, onDeleteAll = ::deleteAll)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        lifecycleScope.launch { show() }
    }

    private fun keepFor(retention: Retention) {
        lifecycleScope.launch {
            app.historyKeeper.keepFor(retention)
            show()
        }
    }

    private fun copy(text: String) {
        SensitiveClip.copy(this, text)
    }

    private fun delete(id: String) {
        lifecycleScope.launch {
            app.historyKeeper.delete(id)
            show()
        }
    }

    private fun deleteAll() {
        lifecycleScope.launch {
            app.historyKeeper.deleteAll()
            show()
        }
    }

    private suspend fun show() {
        val kept = app.historyKeeper.current()
        val entries = HistoryEntries(entryTime(), ::appLabel).of(kept.dictations, System.currentTimeMillis())
        screen.value = HistoryScreenState(kept.retention, entries)
    }

    private fun entryTime(): EntryTime {
        val locale = resources.configuration.locales[0]
        val clock = DateFormat.getBestDateTimePattern(locale, if (DateFormat.is24HourFormat(this)) "Hm" else "hm")
        val date = DateFormat.getBestDateTimePattern(locale, "dMMM")
        return EntryTime(ZoneId.systemDefault(), DateTimeFormatter.ofPattern(clock, locale), DateTimeFormatter.ofPattern(date, locale))
    }

    private fun appLabel(packageName: String): String =
        try {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))).toString()
        } catch (uninstalled: PackageManager.NameNotFoundException) {
            packageName
        }
}
