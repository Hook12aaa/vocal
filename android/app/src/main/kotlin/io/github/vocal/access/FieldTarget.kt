package io.github.vocal.access

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityNodeInfo
import io.github.vocal.core.FocusTarget

class FieldTarget(val field: AccessibilityNodeInfo, private val service: AccessibilityService) : FocusTarget {
    override val app: String? = field.packageName?.toString()
    override val isSecret: Boolean = field.isPassword

    override fun isStillFocused(): Boolean {
        if (!field.refresh() || !field.isFocused) return false
        val focused = service.findFocus(AccessibilityNodeInfo.FOCUS_INPUT) ?: return false
        return focused == field && focused.windowId == field.windowId
    }
}
