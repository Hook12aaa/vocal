package io.github.vocal.setup

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ComponentName
import android.content.Context
import android.os.PowerManager
import android.view.accessibility.AccessibilityManager
import io.github.vocal.access.VocalAccessibilityService
import io.github.vocal.audio.micGranted
import io.github.vocal.core.SetupProgress

class SetupProbe(private val context: Context) {
    fun progress(): SetupProgress =
        SetupProgress(micGranted = context.micGranted(), serviceOn = serviceOn(), unrestricted = unrestricted())

    private fun serviceOn(): Boolean {
        val ours = ComponentName(context, VocalAccessibilityService::class.java)
        return context.getSystemService(AccessibilityManager::class.java)
            .getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            .any { enabled -> enabled.resolveInfo.serviceInfo.let { ComponentName(it.packageName, it.name) } == ours }
    }

    private fun unrestricted(): Boolean =
        context.getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(context.packageName)
}
