package io.github.vocal.service

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch

class ServiceBinds(
    private val scope: CoroutineScope,
    private val settled: suspend () -> Unit,
    private val stopForeground: () -> Unit,
) {
    private var generation = 0

    fun bound() {
        generation += 1
    }

    fun unbound(keepingReady: Job?) {
        val unboundAt = generation
        scope.launch {
            keepingReady?.join()
            settled()
            if (generation == unboundAt) stopForeground()
        }
    }
}
