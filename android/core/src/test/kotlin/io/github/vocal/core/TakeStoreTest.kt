package io.github.vocal.core

import java.io.File
import java.io.IOException
import java.util.UUID
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import org.junit.Rule
import org.junit.rules.TemporaryFolder

class TakeStoreTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun takesDirectory() = File(folder.root, "takes")

    private fun store() = TakeStore(takesDirectory())

    private fun newId() = TakeId(UUID.randomUUID())

    private fun TakeStore.recordTake(id: TakeId): File = takeFile(id).also { it.writeBytes(byteArrayOf(1)) }

    @Test
    fun creatingTheStoreCreatesTheTakesDirectory() {
        store()
        assertTrue(takesDirectory().isDirectory)
    }

    @Test
    fun takeFileIsInsideTakesDirectory() {
        val id = newId()
        val file = store().takeFile(id)
        assertEquals(takesDirectory(), file.parentFile)
        assertEquals("${id.value}.wav", file.name)
    }

    @Test
    fun markFailedKeepsOnlyLatest() {
        val store = store()
        val first = newId()
        val second = newId()
        store.recordTake(first)
        store.recordTake(second)

        store.markFailed(first)
        val failedFirst = store.failedTake()!!
        store.markFailed(second)

        val failedSecond = store.failedTake()!!
        assertEquals("failed-${second.value}.wav", failedSecond.name)
        assertFalse(failedFirst.exists())
        assertFalse(store.takeFile(second).exists())
    }

    @Test
    fun discardDeletesLiveTake() {
        val store = store()
        val id = newId()
        val file = store.recordTake(id)
        store.discard(id)
        assertFalse(file.exists())
    }

    @Test
    fun failedTakeIsNullWhenNone() {
        assertNull(store().failedTake())
    }

    @Test
    fun discardFailedRemovesIt() {
        val store = store()
        val id = newId()
        store.recordTake(id)
        store.markFailed(id)
        store.discardFailed(store.failedTake()!!)
        assertNull(store.failedTake())
    }

    @Test
    fun discardFailedOfSupersededFileLeavesNewerFailedTake() {
        val store = store()
        val first = newId()
        val second = newId()
        store.recordTake(first)
        store.recordTake(second)
        store.markFailed(first)
        val failedFirst = store.failedTake()!!
        store.markFailed(second)
        val failedSecond = store.failedTake()!!

        store.discardFailed(failedFirst)

        assertEquals(failedSecond, store.failedTake())
        assertTrue(failedSecond.exists())
    }

    @Test
    fun discardFailedRefusesAFileThatIsNotAFailedTake() {
        val store = store()
        val live = store.recordTake(newId())
        assertFailsWith<IllegalArgumentException> { store.discardFailed(live) }
        assertTrue(live.exists())
    }

    @Test
    fun markFailedOnMissingTakeThrowsAndKeepsExistingFailedTake() {
        val store = store()
        val first = newId()
        store.recordTake(first)
        store.markFailed(first)
        val failedFirst = store.failedTake()!!

        assertFailsWith<IOException> { store.markFailed(newId()) }
        assertFailsWith<IOException> { store.markFailed(first) }

        assertEquals(failedFirst, store.failedTake())
        assertTrue(failedFirst.exists())
    }

    @Test
    fun discardOfMissingTakeThrows() {
        assertFailsWith<IOException> { store().discard(newId()) }
    }

    @Test
    fun failedTakeThrowsWhenDirectoryCannotBeListed() {
        val store = store()
        takesDirectory().delete()
        assertFailsWith<IOException> { store.failedTake() }
    }

    @Test
    fun discardFailedRefusesAFailedFileOutsideTheStoreDirectory() {
        val store = store()
        val outside = folder.newFile("failed-${newId().value}.wav")
        assertFailsWith<IllegalArgumentException> { store.discardFailed(outside) }
        assertTrue(outside.exists())
    }
}
