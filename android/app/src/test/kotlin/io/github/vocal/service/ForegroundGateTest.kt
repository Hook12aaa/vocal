package io.github.vocal.service

import io.github.vocal.prefs.MapStrings
import io.github.vocal.prefs.StoredRecordPath
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Test

class ForegroundGateTest {
    private val strings = MapStrings()
    private val entries = mutableListOf<RecordPath>()
    private val outcomes = ArrayDeque<RuntimeException?>()
    private var micGranted = true

    private val gate = ForegroundGate(
        strings,
        micGranted = { micGranted },
        enterForeground = {
            entries += StoredRecordPath.read(strings)
            outcomes.removeFirst()?.let { throw it }
        },
        leaveForeground = {},
    )

    private fun enterExpectingFailure(): RuntimeException =
        assertThrows(RuntimeException::class.java) { runBlocking { gate.enter() } }

    @Test
    fun refusalOnTapStoresPersistentAndRetriesOnce() {
        outcomes += listOf(SecurityException("background start refused"), null)

        runBlocking { gate.enter() }

        assertEquals(listOf(RecordPath.Tap, RecordPath.Persistent), entries)
        assertEquals(RecordPath.Persistent, StoredRecordPath.read(strings))
    }

    @Test
    fun refusedRetryIsNotRetriedAgain() {
        val retryRefusal = SecurityException("still refused")
        outcomes += listOf(SecurityException("background start refused"), retryRefusal)

        assertSame(retryRefusal, enterExpectingFailure())
        assertEquals(listOf(RecordPath.Tap, RecordPath.Persistent), entries)
    }

    @Test
    fun refusalOnPersistentRethrows() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        val refusal = SecurityException("refused")
        outcomes += refusal

        assertSame(refusal, enterExpectingFailure())
        assertEquals(listOf(RecordPath.Persistent), entries)
    }

    @Test
    fun otherFailureRethrowsWithoutStoring() {
        val failure = IllegalStateException("not a refusal")
        outcomes += failure

        assertSame(failure, enterExpectingFailure())
        assertEquals(listOf(RecordPath.Tap), entries)
        assertEquals(RecordPath.Tap, StoredRecordPath.read(strings))
    }

    @Test
    fun keepReadyEntersOnPersistentWithMicPermission() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        outcomes += null

        runBlocking { gate.keepReadyIfAllowed() }

        assertEquals(listOf(RecordPath.Persistent), entries)
    }

    @Test
    fun keepReadyIsSkippedWithoutMicPermission() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        micGranted = false

        runBlocking { gate.keepReadyIfAllowed() }

        assertEquals(emptyList<RecordPath>(), entries)
    }

    @Test
    fun keepReadyIfAllowedAbsorbsARefusal() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        outcomes += SecurityException("background start refused")

        runBlocking { gate.keepReadyIfAllowed() }

        assertEquals(listOf(RecordPath.Persistent), entries)
    }

    @Test
    fun keepReadyIfAllowedRethrowsOtherFailures() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        val failure = IllegalStateException("not a refusal")
        outcomes += failure

        val thrown = assertThrows(IllegalStateException::class.java) { runBlocking { gate.keepReadyIfAllowed() } }

        assertSame(failure, thrown)
    }
}
