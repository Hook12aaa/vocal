package io.github.vocal.audio

import io.github.vocal.core.MicOption
import io.github.vocal.prefs.StoredMicChoice
import io.github.vocal.prefs.StoredStrings

class MicPreference(private val strings: StoredStrings) {
    @Volatile var chosenKey: String? = StoredMicChoice.read(strings)
        private set

    fun choose(option: MicOption) {
        val key = when (option) {
            MicOption.Phone -> null
            is MicOption.External -> option.mic.key
        }
        StoredMicChoice.write(strings, key)
        chosenKey = key
    }
}
