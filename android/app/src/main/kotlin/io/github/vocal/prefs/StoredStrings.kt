package io.github.vocal.prefs

interface StoredStrings {
    operator fun get(key: String): String?

    operator fun set(key: String, value: String)

    fun remove(key: String)
}
