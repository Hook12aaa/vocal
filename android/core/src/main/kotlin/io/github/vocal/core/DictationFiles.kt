package io.github.vocal.core

import java.io.File
import java.io.IOException
import java.nio.file.Files

internal class DictationFiles(private val directory: File) {
    private var sequence = 0L

    init {
        Files.createDirectories(directory.toPath())
    }

    internal class Kept(val name: EntryName, app: String?, text: String) {
        val dictation = Dictation(name.id, name.at, app, text)
    }

    fun sweepPartials() {
        entries().filter { it.name.endsWith(".$PARTIAL_SUFFIX") }.forEach { Files.deleteIfExists(it.toPath()) }
    }

    fun nextName(at: Long): EntryName {
        var name: EntryName
        do {
            name = EntryName(at, sequence++)
        } while (fileFor(name.id).exists())
        return name
    }

    fun write(name: EntryName, app: String?, text: String) {
        val target = fileFor(name.id)
        val partial = File(directory, "${target.name}.$PARTIAL_SUFFIX")
        partial.writeText("${app.orEmpty()}\n$text", Charsets.UTF_8)
        if (!partial.renameTo(target)) {
            Files.deleteIfExists(partial.toPath())
            throw IOException("could not store ${target.name}")
        }
    }

    fun delete(id: String) {
        Files.deleteIfExists(fileFor(id).toPath())
    }

    fun deleteAll() {
        entries().forEach { Files.deleteIfExists(it.toPath()) }
    }

    fun names(): List<EntryName> = named().map { it.second }

    fun readAll(): List<Kept> =
        named().mapNotNull { (file, name) ->
            val kept = read(file, name)
            if (kept == null) {
                Files.deleteIfExists(file.toPath())
            }
            kept
        }

    private fun named(): List<Pair<File, EntryName>> =
        entries().filter { it.extension == EntryName.EXTENSION }.mapNotNull { file ->
            val name = EntryName.parse(file.name)
            if (name == null) {
                Files.deleteIfExists(file.toPath())
            }
            name?.let { file to it }
        }

    private fun read(file: File, name: EntryName): Kept? {
        val content = file.readText(Charsets.UTF_8)
        val newline = content.indexOf('\n')
        if (newline < 0) {
            return null
        }
        val app = content.substring(0, newline).ifEmpty { null }
        return Kept(name, app, content.substring(newline + 1))
    }

    private fun fileFor(id: String): File = File(directory, "$id.${EntryName.EXTENSION}")

    private fun entries(): List<File> =
        Files.newDirectoryStream(directory.toPath()).use { stream -> stream.map { it.toFile() } }

    private companion object {
        const val PARTIAL_SUFFIX = "tmp"
    }
}
