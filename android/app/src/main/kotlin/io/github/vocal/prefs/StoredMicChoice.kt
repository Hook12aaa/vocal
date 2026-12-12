package io.github.vocal.prefs

object StoredMicChoice {
    private const val KEY = "mic_choice"

    fun read(strings: StoredStrings): String? = strings[KEY]

    fun write(strings: StoredStrings, chosenKey: String?) {
        if (chosenKey == null) strings.remove(KEY) else strings[KEY] = chosenKey
    }
}
