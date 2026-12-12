package io.github.vocal.prefs

import android.content.SharedPreferences

class PreferenceStrings(private val preferences: SharedPreferences) : StoredStrings {
    override fun get(key: String): String? = preferences.getString(key, null)

    override fun set(key: String, value: String) {
        check(preferences.edit().putString(key, value).commit()) { "could not save $key" }
    }

    override fun remove(key: String) {
        check(preferences.edit().remove(key).commit()) { "could not forget $key" }
    }
}
