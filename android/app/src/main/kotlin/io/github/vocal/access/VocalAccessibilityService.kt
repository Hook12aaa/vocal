package io.github.vocal.access

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.InputMethod
import android.content.Intent
import android.hardware.display.DisplayManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.github.vocal.VocalApp
import io.github.vocal.clipboard.SensitiveClip
import io.github.vocal.core.BubblePresence
import io.github.vocal.core.BubbleState
import io.github.vocal.core.Jam
import io.github.vocal.core.ReelTap
import io.github.vocal.core.ReelTapAction
import io.github.vocal.overlay.BubbleWindow
import io.github.vocal.overlay.RecentWindow
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

class VocalAccessibilityService : AccessibilityService() {
    private val main = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val refresher = Runnable { refresh() }

    private val app: VocalApp
        get() = application as VocalApp
    private lateinit var presence: BubblePresence
    private lateinit var window: BubbleWindow
    private lateinit var recent: RecentWindow
    private lateinit var keyboards: KeyboardWatch
    private var state: BubbleState = BubbleState.Idle
    private var keyboard: Keyboard? = null
    private var keepingReady: Job? = null
    private val destinations = Destinations(this)

    override fun onCreateInputMethod(): InputMethod = InputMethod(this)

    override fun onServiceConnected() {
        super.onServiceConnected()
        app.serviceBinds.bound()
        app.focus.attach(this)
        presence = BubblePresence(SystemClock::uptimeMillis)
        window = BubbleWindow(this, app.placement, app.downloads.fraction, ::tapped, ::openRecent)
        recent = RecentWindow(this, ::reinsert, { text -> SensitiveClip.copy(this, text) }, destinations::openHistory)
        keyboards = KeyboardWatch(this, ::keyboardChanged)
        keepingReady = app.scope.launch { app.gate.keepReadyIfAllowed() }
        scope.launch { app.transcriber.warmIfInstalled() }
        scope.launch {
            app.controller.state.collect {
                state = it
                presence.stateChanged(it)
                refresh()
            }
        }
        keyboards.start()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        val secret = findFocus(AccessibilityNodeInfo.FOCUS_INPUT)?.isPassword == true
        presence.secretFieldFocused(secret)
        if (secret) recent.leave()
        keyboards.check()
        refresh()
    }

    override fun onInterrupt() = Unit

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= TRIM_MEMORY_BACKGROUND) scope.launch { app.transcriber.release() }
    }

    override fun onUnbind(intent: Intent?): Boolean {
        keyboards.stop()
        main.removeCallbacks(refresher)
        recent.remove()
        window.remove()
        app.controller.stopIfRecording()
        app.focus.detach()
        scope.cancel()
        app.serviceBinds.unbound(keepingReady)
        return super.onUnbind(intent)
    }

    private fun keyboardChanged(keyboard: Keyboard?) {
        if (keyboard != null && this.keyboard == null) app.historyKeeper.expireNow()
        this.keyboard = keyboard
        presence.keyboardOpened(keyboard != null)
        window.show(keyboard?.displayId ?: displayStillThere(window.displayId), keyboard?.top)
        recent.follow(window.displayId, keyboard?.top)
        refresh()
    }

    private fun displayStillThere(displayId: Int): Int =
        if (getSystemService(DisplayManager::class.java).getDisplay(displayId) != null) displayId else Display.DEFAULT_DISPLAY

    private fun refresh() {
        main.removeCallbacks(refresher)
        window.render(state, presence.presence(), presence.labelVisible(), reduceMotion())
        presence.nextChangeAt()?.let { main.postAtTime(refresher, it) }
    }

    private fun reduceMotion(): Boolean =
        Settings.Global.getFloat(contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

    private fun tapped(gestureDownAt: Long) {
        if (recent.takesReelTap(gestureDownAt)) return
        when (ReelTap.route(state)) {
            ReelTapAction.OpenRecent -> {
                openRecent()
                app.controller.untypedSeen()
            }
            ReelTapAction.OpenSetup -> destinations.openSetup()
            ReelTapAction.OpenStorage -> {
                app.controller.clear(Jam.StorageFull)
                destinations.openStorageSettings()
            }
            ReelTapAction.Toggle -> {
                app.controller.tap()
                refresh()
            }
        }
    }

    private fun openRecent() {
        scope.launch {
            val entries = app.historyKeeper.recent()
            recent.open(entries, window.displayId, keyboard?.top, reduceMotion())
        }
    }

    private fun reinsert(text: String) {
        scope.launch { app.reinserter.reinsert(text) }
    }
}
