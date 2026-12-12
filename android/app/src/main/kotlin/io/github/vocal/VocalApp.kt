package io.github.vocal

import android.app.Application
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import io.github.vocal.access.FieldInserter
import io.github.vocal.access.InputFocus
import io.github.vocal.audio.InputMics
import io.github.vocal.audio.MicPreference
import io.github.vocal.audio.MicRecorder
import io.github.vocal.audio.micGranted
import io.github.vocal.core.BubblePlacement
import io.github.vocal.core.DictationController
import io.github.vocal.core.DictationHistory
import io.github.vocal.core.Jam
import io.github.vocal.core.ModelDownload
import io.github.vocal.core.Reinserter
import io.github.vocal.core.TakeStore
import io.github.vocal.history.HistoryKeeper
import io.github.vocal.prefs.PreferenceStrings
import io.github.vocal.prefs.StoredRetention
import io.github.vocal.prefs.StoredSpot
import io.github.vocal.service.ForegroundGate
import io.github.vocal.service.RecordService
import io.github.vocal.service.ServiceBinds
import io.github.vocal.setup.ModelDownloader
import io.github.vocal.setup.NetworkWatch
import io.github.vocal.speech.ModelHome
import io.github.vocal.speech.SherpaTranscriber
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob

class VocalApp : Application() {
    private companion object {
        const val PREFERENCES = "vocal"
        const val TAKES_DIRECTORY = "takes"
        const val HISTORY_DIRECTORY = "history"
    }

    lateinit var gate: ForegroundGate
        private set
    lateinit var transcriber: SherpaTranscriber
        private set
    lateinit var readiness: VocalReadiness
        private set
    lateinit var focus: InputFocus
        private set
    lateinit var placement: BubblePlacement
        private set
    lateinit var controller: DictationController
        private set
    lateinit var reinserter: Reinserter
        private set
    lateinit var downloads: ModelDownloader
        private set
    lateinit var micPreference: MicPreference
        private set
    lateinit var mics: InputMics
        private set
    lateinit var strings: PreferenceStrings
        private set
    lateinit var historyKeeper: HistoryKeeper
        private set
    lateinit var serviceBinds: ServiceBinds
        private set

    val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val storage = Dispatchers.IO.limitedParallelism(1)
    private val readingScope = CoroutineScope(SupervisorJob() + Dispatchers.Default)

    private val screenOn = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = historyKeeper.expireNow()
    }

    override fun onCreate() {
        super.onCreate()
        strings = PreferenceStrings(getSharedPreferences(PREFERENCES, MODE_PRIVATE))
        val modelDirectory = ModelHome.directory(this)
        val model = ModelDownload(modelDirectory)
        gate = ForegroundGate(
            strings,
            micGranted = { micGranted() },
            enterForeground = { RecordService.enterForeground(this) },
            leaveForeground = { RecordService.stop(this) },
        )
        transcriber = SherpaTranscriber(modelDirectory, model::installed, readingScope)
        downloads = ModelDownloader(model::run, model::installed, strings, scope, onInstalled = ::modelArrived)
        readiness = VocalReadiness(this, downloads)
        micPreference = MicPreference(strings)
        mics = InputMics(getSystemService(AudioManager::class.java))
        focus = InputFocus()
        val inserter = FieldInserter(focus::connection)
        val history = DictationHistory(File(filesDir, HISTORY_DIRECTORY), System::currentTimeMillis) { StoredRetention.read(strings) }
        placement = BubblePlacement(
            load = { shape -> StoredSpot.read(strings, shape) },
            save = { shape, spot -> StoredSpot.write(strings, shape, spot) },
        )
        controller = DictationController(
            recorder = MicRecorder(this, mics, micPreference, gate, transcriber.readAhead, readingScope),
            transcriber = transcriber,
            focus = focus,
            inserter = inserter,
            store = TakeStore(File(filesDir, TAKES_DIRECTORY)),
            history = history,
            readiness = readiness,
            scope = scope,
            storage = storage,
        )
        historyKeeper = HistoryKeeper(history, strings, storage, scope, System::currentTimeMillis)
        reinserter = Reinserter(focus, inserter)
        serviceBinds = ServiceBinds(scope, controller::settled) { RecordService.stop(this) }
        NetworkWatch(this, downloads::networkChanged).start()
        registerReceiver(screenOn, IntentFilter(Intent.ACTION_SCREEN_ON), RECEIVER_NOT_EXPORTED)
        historyKeeper.expireNow()
    }

    fun retryDownload() {
        downloads.retry()
        controller.clear(Jam.DownloadFailed)
    }

    private suspend fun modelArrived() {
        controller.clear(Jam.ModelMissing)
        controller.clear(Jam.DownloadFailed)
        transcriber.warmIfInstalled()
    }
}
