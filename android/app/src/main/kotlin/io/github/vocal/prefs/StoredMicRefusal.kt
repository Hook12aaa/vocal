package io.github.vocal.prefs

object StoredMicRefusal {
    private const val KEY = "mic_refused_once"

    fun refusedBefore(strings: StoredStrings): Boolean = strings[KEY] != null

    fun remember(strings: StoredStrings) {
        strings[KEY] = true.toString()
    }
}
