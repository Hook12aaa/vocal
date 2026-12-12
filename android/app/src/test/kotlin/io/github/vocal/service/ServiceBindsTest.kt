package io.github.vocal.service

import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CompletableJob
import kotlinx.coroutines.Job
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Test

class ServiceBindsTest {
    private var stopped = 0

    private fun TestScope.binds(settled: suspend () -> Unit) =
        ServiceBinds(this, settled, stopForeground = { stopped += 1 })

    @Test
    fun anUnbindStopsTheForegroundOnceSettled() = runTest {
        val settling = CompletableDeferred<Unit>()
        val binds = binds(settled = { settling.await() })

        binds.bound()
        binds.unbound(null)
        advanceUntilIdle()
        assertEquals(0, stopped)

        settling.complete(Unit)
        advanceUntilIdle()
        assertEquals(1, stopped)
    }

    @Test
    fun aRebindBeforeSettlingKeepsTheForeground() = runTest {
        val binds = binds(settled = {})

        binds.bound()
        binds.unbound(null)
        binds.bound()
        advanceUntilIdle()

        assertEquals(0, stopped)
    }

    @Test
    fun aRebindThenUnbindStopsOnce() = runTest {
        val binds = binds(settled = {})

        binds.bound()
        binds.unbound(null)
        binds.bound()
        binds.unbound(null)
        advanceUntilIdle()

        assertEquals(1, stopped)
    }

    @Test
    fun stoppingWaitsForKeepReady() = runTest {
        val binds = binds(settled = {})
        val keepingReady: CompletableJob = Job()

        binds.bound()
        binds.unbound(keepingReady)
        advanceUntilIdle()
        assertEquals(0, stopped)

        keepingReady.complete()
        advanceUntilIdle()
        assertEquals(1, stopped)
    }
}
