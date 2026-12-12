package io.github.vocal.audio

import android.media.AudioDeviceInfo
import android.media.AudioManager
import io.github.vocal.core.InputMic

class InputMics(private val audio: AudioManager) {
    private companion object {
        val EXTERNAL_TYPES = setOf(
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
            AudioDeviceInfo.TYPE_BLE_HEADSET,
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
        )
    }

    fun connected(): Map<InputMic, AudioDeviceInfo> =
        audio.getDevices(AudioManager.GET_DEVICES_INPUTS)
            .filter { it.type in EXTERNAL_TYPES }
            .associateBy { InputMic("${it.type}:${it.address}", it.productName.toString()) }
}
