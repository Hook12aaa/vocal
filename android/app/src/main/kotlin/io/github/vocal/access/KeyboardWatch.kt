package io.github.vocal.access

import android.accessibilityservice.AccessibilityService
import android.graphics.Rect
import android.hardware.display.DisplayManager
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityWindowInfo

class KeyboardWatch(private val service: AccessibilityService, private val changed: (Keyboard?) -> Unit) {
    private val displays = service.getSystemService(DisplayManager::class.java)

    private var reported: Keyboard? = null

    private val displayEvents = object : DisplayManager.DisplayListener {
        override fun onDisplayAdded(displayId: Int) = report(open())

        override fun onDisplayRemoved(displayId: Int) = report(open())

        override fun onDisplayChanged(displayId: Int) = report(open())
    }

    fun start() {
        displays.registerDisplayListener(displayEvents, Handler(Looper.getMainLooper()))
        report(open())
    }

    fun stop() {
        displays.unregisterDisplayListener(displayEvents)
    }

    fun check() {
        val keyboard = open()
        if (keyboard != reported) report(keyboard)
    }

    private fun report(keyboard: Keyboard?) {
        reported = keyboard
        changed(keyboard)
    }

    private fun open(): Keyboard? {
        val windows = service.windowsOnAllDisplays
        for (index in 0 until windows.size()) {
            val keyboard = windows.valueAt(index).firstOrNull { it.type == AccessibilityWindowInfo.TYPE_INPUT_METHOD }
            if (keyboard != null) {
                val bounds = Rect().also(keyboard::getBoundsInScreen)
                return Keyboard(keyboard.displayId, bounds.top)
            }
        }
        return null
    }
}
