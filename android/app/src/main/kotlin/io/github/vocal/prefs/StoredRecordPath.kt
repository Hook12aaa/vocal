package io.github.vocal.prefs

import io.github.vocal.service.RecordPath

object StoredRecordPath {
    private const val KEY = "record_path"

    fun read(strings: StoredStrings): RecordPath = strings[KEY]?.let(RecordPath::valueOf) ?: RecordPath.Tap

    fun write(strings: StoredStrings, path: RecordPath) {
        strings[KEY] = path.name
    }
}
