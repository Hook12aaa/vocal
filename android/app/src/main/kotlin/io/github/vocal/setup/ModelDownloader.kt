package io.github.vocal.setup

import io.github.vocal.core.DownloadDecision
import io.github.vocal.core.DownloadPolicy
import io.github.vocal.core.DownloadResult
import io.github.vocal.core.MobileData
import io.github.vocal.core.Network
import io.github.vocal.prefs.StoredMobileData
import io.github.vocal.prefs.StoredStrings
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class ModelDownloader(
    private val fetch: suspend (onFraction: (Float) -> Unit) -> DownloadResult,
    private val filesInstalled: () -> Boolean,
    private val strings: StoredStrings,
    private val scope: CoroutineScope,
    private val onInstalled: suspend () -> Unit,
) {
    private var mobileData: MobileData = StoredMobileData.read(strings)
    private var network = Network.None
    private var running: Job? = null

    private val _fraction = MutableStateFlow<Float?>(null)
    val fraction: StateFlow<Float?> = _fraction.asStateFlow()

    private val _failed = MutableStateFlow(false)
    val failed: StateFlow<Boolean> = _failed.asStateFlow()

    private val _asking = MutableStateFlow(false)
    val asking: StateFlow<Boolean> = _asking.asStateFlow()

    private val _installed = MutableStateFlow(filesInstalled())
    val installed: StateFlow<Boolean> = _installed.asStateFlow()

    fun networkChanged(now: Network) {
        network = now
        reconsider()
    }

    fun downloadNow() {
        answer(MobileData.Allowed)
    }

    fun waitForWifi() {
        answer(MobileData.Refused)
    }

    fun retry() {
        _failed.value = false
        reconsider()
    }

    private fun answer(given: MobileData) {
        StoredMobileData.write(strings, given)
        mobileData = given
        reconsider()
    }

    private fun reconsider() {
        noticeInstalled()
        val decision = if (_installed.value || _failed.value) null else DownloadPolicy.decide(network, mobileData)
        _asking.value = decision == DownloadDecision.Ask
        if (decision == DownloadDecision.Go) start() else running?.cancel()
    }

    private fun start() {
        val previous = running
        if (previous?.isActive == true) return
        running = scope.launch {
            previous?.cancel()
            withContext(NonCancellable) { previous?.join() }
            ensureActive()
            val result = try {
                fetch(WholePercent { _fraction.value = it }::offer)
            } catch (stopped: CancellationException) {
                noticeInstalled()
                throw stopped
            }
            ensureActive()
            when (result) {
                DownloadResult.Done -> markInstalled()
                DownloadResult.Failed, DownloadResult.StorageFull -> _failed.value = true
            }
        }
    }

    private fun noticeInstalled() {
        if (!_installed.value && filesInstalled()) markInstalled()
    }

    private fun markInstalled() {
        _installed.value = true
        _asking.value = false
        scope.launch { onInstalled() }
    }
}
