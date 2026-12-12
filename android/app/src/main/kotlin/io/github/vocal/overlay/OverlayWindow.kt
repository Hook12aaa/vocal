package io.github.vocal.overlay

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.view.Display
import android.view.ViewGroup
import android.view.WindowManager
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.github.vocal.core.OverlayPassage

internal class OverlayWindow<F : ViewGroup>(
    private val service: AccessibilityService,
    val params: WindowManager.LayoutParams,
    private val position: (F, WindowManager) -> Boolean,
) {
    private val main = Handler(Looper.getMainLooper())
    private val passage = OverlayPassage()

    var present by mutableStateOf(false)
        private set

    val takesTaps: Boolean
        get() = passage.takesTaps

    var shown: F? = null
        private set

    var manager: WindowManager? = null
        private set

    private var owner: OverlayOwner? = null

    fun add(display: Display, build: (Context) -> F) {
        val context = service.createWindowContext(display, WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY, null)
        val manager = context.getSystemService(WindowManager::class.java)
        val built = build(context)
        val frameOwner = OverlayOwner().apply { attach(built) }
        passage.enter()
        present = passage.present
        params.flags = params.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
        position(built, manager)
        manager.addView(built, params)
        shown = built
        owner = frameOwner
        this.manager = manager
    }

    fun enter() {
        if (passage.present) return
        passage.enter()
        present = passage.present
        touchable(true)
    }

    fun leave() {
        if (!passage.present) return
        passage.leave()
        present = passage.present
        touchable(false)
    }

    fun remove() {
        val frame = shown ?: return
        main.removeCallbacksAndMessages(frame)
        checkNotNull(manager).removeViewImmediate(frame)
        checkNotNull(owner).detach()
        passage.removed()
        present = passage.present
        shown = null
        owner = null
        manager = null
    }

    fun entered() = passage.entered()

    fun left(frame: F) {
        post(frame) {
            if (shown === frame && passage.left()) remove()
        }
    }

    fun place() {
        val frame = shown ?: return
        val manager = checkNotNull(this.manager)
        if (position(frame, manager)) manager.updateViewLayout(frame, params)
    }

    fun post(frame: F, action: () -> Unit) {
        main.postDelayed(action, frame, 0)
    }

    private fun touchable(takesTouches: Boolean) {
        val frame = checkNotNull(shown)
        params.flags = if (takesTouches) {
            params.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
        } else {
            params.flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        }
        checkNotNull(manager).updateViewLayout(frame, params)
    }
}
