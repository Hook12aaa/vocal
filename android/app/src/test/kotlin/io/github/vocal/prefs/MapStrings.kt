package io.github.vocal.prefs

class MapStrings : StoredStrings {
    private val map = mutableMapOf<String, String>()

    val size: Int get() = map.size

    override fun get(key: String): String? = map[key]

    override fun set(key: String, value: String) {
        map[key] = value
    }

    override fun remove(key: String) {
        map.remove(key)
    }
}
