package io.github.vocal.core

import java.io.IOException
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue
import kotlinx.coroutines.CancellationException

class FailuresTest {
    @Test
    fun cancellationIsRethrown() {
        assertFailsWith<CancellationException> { catchingFailure { throw CancellationException() } }
    }

    @Test
    fun errorsAreNotCaught() {
        assertFailsWith<AssertionError> { catchingFailure { throw AssertionError() } }
    }

    @Test
    fun otherFailuresAreCaught() {
        assertTrue(catchingFailure { throw FakeFailure() }.exceptionOrNull() is FakeFailure)
    }

    @Test
    fun successIsReturned() {
        assertEquals(3, catchingFailure { 3 }.getOrThrow())
    }

    @Test
    fun anyIoFailureJamsStorageFull() {
        assertEquals(Jam.StorageFull, IOException("gone").jam())
    }
}
