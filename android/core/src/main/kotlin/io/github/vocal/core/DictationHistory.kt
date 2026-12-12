package io.github.vocal.core

import java.io.File

class DictationHistory(
    directory: File,
    private val now: () -> Long,
    private val retention: () -> Retention,
) {
    private val lock = Any()
    private val files = DictationFiles(directory)
    private var untypedSlot: DictationFiles.Kept? = null

    init {
        files.sweepPartials()
    }

    fun keep(text: String, app: String?) = store(text, app, untyped = false)

    fun keepUntyped(text: String, app: String?) = store(text, app, untyped = true)

    fun recent(): List<Dictation> = synchronized(lock) {
        expire()
        val kept = files.readAll()
        val held = untypedSlot
        val all = if (held != null && kept.none { it.name == held.name }) kept + held else kept
        return all.sortedByDescending { it.name }.map { it.dictation }
    }

    fun delete(id: String) = synchronized(lock) {
        files.delete(id)
        if (untypedSlot?.name?.id == id) {
            untypedSlot = null
        }
    }

    fun deleteAll() = synchronized(lock) {
        untypedSlot = null
        files.deleteAll()
    }

    fun expire() = synchronized(lock) {
        val current = retention()
        val cutoff = now() - current.millis
        files.names().forEach { name ->
            if (current == Retention.Off || name.at < cutoff) {
                files.delete(name.id)
            }
        }
        val held = untypedSlot
        if (held != null && current != Retention.Off && held.name.at < cutoff) {
            untypedSlot = null
        }
    }

    fun nextExpiryAt(): Long? = synchronized(lock) {
        val oldest = files.names().minOfOrNull { it.at } ?: return null
        return oldest + retention().millis
    }

    private fun store(text: String, app: String?, untyped: Boolean) = synchronized(lock) {
        expire()
        untypedSlot = null
        val name = files.nextName(now())
        if (untyped) {
            untypedSlot = DictationFiles.Kept(name, app, text)
        }
        if (retention() != Retention.Off) {
            files.write(name, app, text)
        }
    }
}
