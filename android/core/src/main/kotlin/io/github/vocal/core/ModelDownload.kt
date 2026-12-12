package io.github.vocal.core

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.security.MessageDigest
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.withContext

class ModelDownload internal constructor(
    private val directory: File,
    private val baseUrl: String,
    private val files: List<ModelFile>,
    private val connectTimeoutMillis: Int,
    private val readTimeoutMillis: Int,
) {
    constructor(directory: File, baseUrl: String = ModelManifest.BASE_URL) : this(
        directory,
        baseUrl,
        ModelManifest.files,
        CONNECT_TIMEOUT_MILLIS,
        READ_TIMEOUT_MILLIS,
    )

    private val totalBytes = files.sumOf { it.bytes }

    val installed: Boolean
        get() = files.all(::isInstalled)

    suspend fun run(onFraction: (Float) -> Unit): DownloadResult = withContext(Dispatchers.IO) {
        val progress = Progress(onFraction)
        try {
            directory.mkdirs()
            for (file in files) {
                when (fetch(file, progress)) {
                    Fetch.Installed -> continue
                    Fetch.Incomplete, Fetch.Corrupt -> return@withContext DownloadResult.Failed
                }
            }
            DownloadResult.Done
        } catch (failure: IOException) {
            if (failure.isOutOfSpace()) DownloadResult.StorageFull else DownloadResult.Failed
        }
    }

    private fun isInstalled(file: ModelFile): Boolean =
        File(directory, file.name).let { target -> target.isFile && target.length() == file.bytes }

    private suspend fun fetch(file: ModelFile, progress: Progress): Fetch {
        if (isInstalled(file)) {
            progress.finished(file)
            return Fetch.Installed
        }
        val part = File(directory, file.name + ".part")
        if (part.length() > file.bytes) part.delete()
        if (part.length() < file.bytes) download(file, part, progress)
        if (part.length() < file.bytes) return Fetch.Incomplete
        if (sha256Of(part) != file.sha256) {
            part.delete()
            return Fetch.Corrupt
        }
        Files.move(part.toPath(), File(directory, file.name).toPath(), StandardCopyOption.ATOMIC_MOVE)
        progress.finished(file)
        return Fetch.Installed
    }

    private suspend fun download(file: ModelFile, part: File, progress: Progress) {
        val connection = URI(baseUrl + file.name).toURL().openConnection() as HttpURLConnection
        try {
            connection.instanceFollowRedirects = true
            connection.connectTimeout = connectTimeoutMillis
            connection.readTimeout = readTimeoutMillis
            val resumeFrom = part.length()
            if (resumeFrom > 0) connection.setRequestProperty("Range", "bytes=$resumeFrom-")
            val append = when (connection.responseCode) {
                HttpURLConnection.HTTP_PARTIAL -> true
                HttpURLConnection.HTTP_OK -> false
                else -> throw IOException("HTTP ${connection.responseCode} for ${file.name}")
            }
            var written = if (append) resumeFrom else 0L
            val buffer = ByteArray(CHUNK_BYTES)
            FileOutputStream(part, append).use { output ->
                connection.inputStream.use { input ->
                    while (true) {
                        currentCoroutineContext().ensureActive()
                        val read = input.read(buffer)
                        if (read < 0) break
                        output.write(buffer, 0, read)
                        written += read
                        progress.report(written)
                    }
                }
            }
        } finally {
            connection.disconnect()
        }
    }

    private fun sha256Of(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(CHUNK_BYTES)
        file.inputStream().use { input ->
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private enum class Fetch { Installed, Incomplete, Corrupt }

    private inner class Progress(private val onFraction: (Float) -> Unit) {
        private var completed = 0L
        private var highest = 0f

        fun finished(file: ModelFile) {
            completed += file.bytes
            report(0)
        }

        fun report(inCurrentFile: Long) {
            val fraction = (completed + inCurrentFile).toFloat() / totalBytes
            if (fraction > highest) {
                highest = fraction
                onFraction(fraction)
            }
        }
    }

    private companion object {
        const val CHUNK_BYTES = 64 * 1024
        const val CONNECT_TIMEOUT_MILLIS = 15_000
        const val READ_TIMEOUT_MILLIS = 30_000
    }
}
