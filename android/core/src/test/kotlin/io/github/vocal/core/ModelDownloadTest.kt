package io.github.vocal.core

import java.io.File
import java.nio.file.Files
import java.security.MessageDigest
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertContentEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import okhttp3.mockwebserver.Dispatcher
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import okhttp3.mockwebserver.RecordedRequest
import okio.Buffer

class ModelDownloadTest {
    private val server = MockWebServer()
    private val directory: File = Files.createTempDirectory("model").toFile()
    private val contents = mapOf(
        "a.bin" to ByteArray(5000) { (it * 7).toByte() },
        "b.bin" to ByteArray(3000) { (it * 11).toByte() },
        "c.txt" to ByteArray(100) { (it * 3).toByte() },
    )
    private val files = contents.map { (name, bytes) -> ModelFile(name, bytes.size.toLong(), sha256(bytes)) }
    private val requests = mutableListOf<RecordedRequest>()

    @AfterTest
    fun tearDown() {
        server.shutdown()
        directory.deleteRecursively()
    }

    private fun sha256(bytes: ByteArray) =
        MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it) }

    private fun serve(body: (String) -> ByteArray? = { contents[it] }) {
        server.dispatcher = object : Dispatcher() {
            override fun dispatch(request: RecordedRequest): MockResponse {
                requests += request
                val name = request.path!!.substringAfterLast('/')
                val bytes = body(name) ?: return MockResponse().setResponseCode(404)
                val range = request.getHeader("Range")
                if (range == null) return MockResponse().setBody(Buffer().write(bytes))
                val from = range.removePrefix("bytes=").removeSuffix("-").toInt()
                return MockResponse().setResponseCode(206).setBody(Buffer().write(bytes.copyOfRange(from, bytes.size)))
            }
        }
        server.start()
    }

    private fun download(readTimeoutMillis: Int = 5_000) =
        ModelDownload(directory, server.url("/models/").toString(), files, 5_000, readTimeoutMillis)

    @Test
    fun downloadsAndVerifiesAll() {
        serve()
        val result = runBlocking { download().run { } }
        assertEquals(DownloadResult.Done, result)
        contents.forEach { (name, bytes) -> assertContentEquals(bytes, File(directory, name).readBytes()) }
        assertTrue(directory.listFiles()!!.none { it.name.endsWith(".part") })
        assertTrue(download().installed)
    }

    @Test
    fun resumesFromPartialFile() {
        serve()
        File(directory, "a.bin.part").writeBytes(contents.getValue("a.bin").copyOf(2000))
        val result = runBlocking { download().run { } }
        assertEquals(DownloadResult.Done, result)
        assertEquals("bytes=2000-", requests.first { it.path!!.endsWith("a.bin") }.getHeader("Range"))
        assertContentEquals(contents.getValue("a.bin"), File(directory, "a.bin").readBytes())
    }

    @Test
    fun serverIgnoringRangeRestartsTheFile() {
        server.dispatcher = object : Dispatcher() {
            override fun dispatch(request: RecordedRequest): MockResponse {
                val bytes = contents.getValue(request.path!!.substringAfterLast('/'))
                return MockResponse().setBody(Buffer().write(bytes))
            }
        }
        server.start()
        File(directory, "a.bin.part").writeBytes(ByteArray(2000) { 9 })
        val result = runBlocking { download().run { } }
        assertEquals(DownloadResult.Done, result)
        assertContentEquals(contents.getValue("a.bin"), File(directory, "a.bin").readBytes())
    }

    @Test
    fun wrongHashIsDeletedAndFails() {
        serve { name -> if (name == "b.bin") ByteArray(3000) { 1 } else contents[name] }
        val result = runBlocking { download().run { } }
        assertEquals(DownloadResult.Failed, result)
        assertFalse(File(directory, "b.bin.part").exists())
        assertFalse(File(directory, "b.bin").exists())
        assertFalse(download().installed)
    }

    @Test
    fun cleanlyShortBodyFailsAndKeepsThePartForResume() {
        serve { name -> if (name == "b.bin") contents.getValue("b.bin").copyOf(1000) else contents[name] }
        val result = runBlocking { download().run { } }
        assertEquals(DownloadResult.Failed, result)
        assertContentEquals(contents.getValue("b.bin").copyOf(1000), File(directory, "b.bin.part").readBytes())
        assertFalse(File(directory, "b.bin").exists())
    }

    @Test
    fun serverErrorFails() {
        serve { null }
        assertEquals(DownloadResult.Failed, runBlocking { download().run { } })
    }

    @Test
    fun fractionIsMonotonicAndEndsAtOne() {
        serve()
        val fractions = mutableListOf<Float>()
        runBlocking { download().run { fractions += it } }
        assertTrue(fractions.isNotEmpty())
        assertEquals(fractions.sorted(), fractions)
        assertEquals(1f, fractions.last())
    }

    @Test
    fun installedFalseWhenAnyFileMissing() {
        serve()
        runBlocking { download().run { } }
        assertTrue(download().installed)
        File(directory, "c.txt").delete()
        assertFalse(download().installed)
    }

    @Test
    fun installedFalseWhenSizeDiffers() {
        serve()
        runBlocking { download().run { } }
        File(directory, "c.txt").appendBytes(byteArrayOf(1))
        assertFalse(download().installed)
    }

    @Test
    fun stalledBodyTimesOutAndKeepsPartial() {
        val throttleBytes = 1000L
        val pauseSeconds = 5L
        server.enqueue(
            MockResponse().setBody(Buffer().write(contents.getValue("a.bin")))
                .throttleBody(throttleBytes, pauseSeconds, java.util.concurrent.TimeUnit.SECONDS),
        )
        server.start()
        val result = runBlocking { download(readTimeoutMillis = 300).run { } }
        assertEquals(DownloadResult.Failed, result)
        val part = File(directory, "a.bin.part")
        assertTrue(part.exists())
        assertTrue(part.length() < contents.getValue("a.bin").size)
        assertFalse(File(directory, "a.bin").exists())
    }

    @Test
    fun resumesAroundAnAlreadyInstalledFile() {
        serve()
        File(directory, "a.bin").writeBytes(contents.getValue("a.bin"))
        File(directory, "b.bin.part").writeBytes(contents.getValue("b.bin").copyOf(1000))
        val fractions = mutableListOf<Float>()
        val result = runBlocking { download().run { fractions += it } }
        val total = contents.values.sumOf { it.size }.toFloat()
        assertEquals(DownloadResult.Done, result)
        assertEquals(fractions.sorted(), fractions)
        assertTrue(fractions.first() >= 5000 / total)
        assertEquals(1f, fractions.last())
        assertTrue(requests.none { it.path!!.endsWith("a.bin") })
    }

    @Test
    fun manifestMatchesPinnedValues() {
        assertEquals(
            "https://huggingface.co/csukuangfj/sherpa-onnx-nemo-parakeet-tdt-0.6b-v2-int8/resolve/84b478d541cdbf0c296a7ab5f1e20a6f8f998114/",
            ModelManifest.BASE_URL,
        )
        assertEquals(
            listOf(
                ModelFile("encoder.int8.onnx", 652282309, "92a10bd9c23936ea0566c29f963bc57c2a5df4261b6a8921c39abea66557ca8b"),
                ModelFile("decoder.int8.onnx", 7257753, "4d097bae3bac5c96018d5293ba39f1b657296102b142affda40378f38b020f41"),
                ModelFile("joiner.int8.onnx", 1739080, "77a29f3e5ac7d37074e0af465391b80f314015d5b97f0f90c6c7767f1d56f428"),
                ModelFile("tokens.txt", 9384, "ec182b70dd42113aff6c5372c75cac58c952443eb22322f57bbd7f53977d497d"),
            ),
            ModelManifest.files,
        )
    }
}
