package io.github.vocal.core

import java.io.File
import java.nio.file.Files
import java.nio.file.StandardCopyOption

class TakeStore(private val directory: File) {
    init {
        Files.createDirectories(directory.toPath())
    }

    fun takeFile(id: TakeId): File = File(directory, "${id.value}.$TAKE_EXTENSION")

    internal fun failedTakeFile(id: TakeId): File = File(directory, "$FAILED_PREFIX${id.value}.$TAKE_EXTENSION")

    fun markFailed(id: TakeId) {
        val previous = failedTake()
        val failed = failedTakeFile(id)
        Files.move(takeFile(id).toPath(), failed.toPath(), StandardCopyOption.ATOMIC_MOVE)
        if (previous != null && previous.name != failed.name) {
            Files.delete(previous.toPath())
        }
    }

    fun failedTake(): File? =
        Files.newDirectoryStream(directory.toPath()).use { entries ->
            entries.map { it.toFile() }.firstOrNull { isFailed(it) }
        }

    fun discard(id: TakeId) {
        Files.delete(takeFile(id).toPath())
    }

    fun discardFailed(file: File) {
        require(isFailed(file)) { "not a failed take: ${file.name}" }
        require(file.parentFile == directory) { "not in the take store: $file" }
        Files.deleteIfExists(file.toPath())
    }

    private fun isFailed(file: File): Boolean =
        file.extension == TAKE_EXTENSION && file.name.startsWith(FAILED_PREFIX)

    private companion object {
        const val FAILED_PREFIX = "failed-"
        const val TAKE_EXTENSION = "wav"
    }
}
