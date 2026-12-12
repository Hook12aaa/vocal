package io.github.vocal.overlay

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.hardware.display.DisplayManager
import android.view.Gravity
import android.view.WindowManager
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.ComposeView
import io.github.vocal.core.Dictation
import io.github.vocal.ui.motion.Entrance
import io.github.vocal.ui.motion.EntranceMotion
import io.github.vocal.ui.recent.RecentList

class RecentWindow(
    service: AccessibilityService,
    private val insert: (String) -> Unit,
    private val copy: (String) -> Unit,
    private val allHistory: () -> Unit,
) {
    private val displays = service.getSystemService(DisplayManager::class.java)
    private val window = OverlayWindow<RecentFrame>(
        service,
        overlayParams(WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH).apply {
            gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
        },
        ::position,
    )

    private var entries by mutableStateOf<List<Dictation>>(emptyList())
    private var reduceMotion by mutableStateOf(false)

    private var anchor = RecentAnchor(0, null)
    private var closedByTouchDownAt: Long? = null

    fun open(entries: List<Dictation>, displayId: Int, keyboardTop: Int?, reduceMotion: Boolean) {
        this.entries = entries
        this.reduceMotion = reduceMotion
        closedByTouchDownAt = null
        if (window.shown != null && displayId != anchor.displayId) remove()
        anchor = RecentAnchor(displayId, keyboardTop)
        if (window.shown == null) {
            add()
            return
        }
        window.enter()
        window.place()
    }

    fun follow(displayId: Int, keyboardTop: Int?) {
        if (!window.present) return
        val next = RecentAnchor(displayId, keyboardTop)
        if (anchor.lostTo(next)) {
            leave()
            return
        }
        anchor = next
        window.place()
    }

    fun takesReelTap(gestureDownAt: Long): Boolean {
        val closingForThisTap = gestureDownAt == closedByTouchDownAt
        closedByTouchDownAt = null
        if (!window.present) return closingForThisTap
        leave()
        return true
    }

    fun leave() = window.leave()

    fun remove() = window.remove()

    private fun add() {
        val displayId = anchor.displayId
        val display = checkNotNull(displays.getDisplay(displayId)) { "the recent list opened on display $displayId, which is gone" }
        window.add(display, ::list)
    }

    private fun list(context: Context): RecentFrame {
        lateinit var frame: RecentFrame
        val content = ComposeView(context).apply {
            setContent {
                Entrance(window.present, reduceMotion, EntranceMotion.sheet, { size.width / 2 }, window::entered, { window.left(frame) }) {
                    RecentList(
                        entries,
                        onInsert = { chosen -> close(frame) { insert(chosen.text) } },
                        onCopy = { chosen -> close(frame) { copy(chosen.text) } },
                        onAllHistory = { close(frame, allHistory) },
                        onDismiss = { close(frame) {} },
                    )
                }
            }
        }
        frame = RecentFrame(context) { downAt ->
            if (window.takesTaps) {
                closedByTouchDownAt = downAt
                close(frame) {}
            }
        }.apply { addView(content) }
        return frame
    }

    private fun close(frame: RecentFrame, then: () -> Unit) {
        window.post(frame) {
            if (window.shown !== frame || !window.takesTaps) return@post
            leave()
            then()
        }
    }

    private fun position(frame: RecentFrame, manager: WindowManager): Boolean {
        val metrics = manager.currentWindowMetrics
        val screen = metrics.bounds
        val bars = metrics.bars()
        val floor = anchor.keyboardTop ?: (screen.height() - bars.bottom)
        frame.tallestPx = floor - bars.top
        val y = screen.height() - floor
        val params = window.params
        if (params.y == y) return false
        params.y = y
        return true
    }
}
