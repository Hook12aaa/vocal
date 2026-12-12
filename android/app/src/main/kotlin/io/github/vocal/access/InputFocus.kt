package io.github.vocal.access

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.InputMethod
import android.view.accessibility.AccessibilityNodeInfo
import io.github.vocal.core.Focus
import io.github.vocal.core.FocusTarget

class InputFocus : Focus {
    private var service: AccessibilityService? = null

    fun attach(service: AccessibilityService) {
        this.service = service
    }

    fun detach() {
        service = null
    }

    fun connection(): InputMethod.AccessibilityInputConnection? = service?.inputMethod?.currentInputConnection

    override fun current(): FocusTarget? {
        val connected = checkNotNull(service) { "a take stopped while the accessibility service is off" }
        return connected.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)?.takeIf { it.isEditable }?.let { FieldTarget(it, connected) }
    }
}
