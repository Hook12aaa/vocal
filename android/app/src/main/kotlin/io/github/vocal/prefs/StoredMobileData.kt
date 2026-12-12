package io.github.vocal.prefs

import io.github.vocal.core.MobileData

object StoredMobileData {
    private const val KEY = "mobile_data_allowed"

    fun read(strings: StoredStrings): MobileData = when (val stored = strings[KEY]) {
        null -> MobileData.Unanswered
        "true" -> MobileData.Allowed
        "false" -> MobileData.Refused
        else -> throw IllegalArgumentException("stored mobile-data answer is damaged: $stored")
    }

    fun write(strings: StoredStrings, answer: MobileData) {
        strings[KEY] = when (answer) {
            MobileData.Allowed -> "true"
            MobileData.Refused -> "false"
            MobileData.Unanswered -> throw IllegalArgumentException("only an answer to the mobile-data question is stored")
        }
    }
}
