package io.github.vocal.core

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

internal class NoticeHold(private val scope: CoroutineScope) {
    private class Shown(val notice: Notice, val take: TakeId)

    private var shown: Shown? = null

    fun notice(over: TakeId): Notice? = shown?.takeIf { it.take == over }?.notice

    fun show(notice: Notice, over: TakeId, ended: () -> Unit) {
        val showing = Shown(notice, over)
        shown = showing
        scope.launch {
            delay(LabelTiming.PLAIN_MILLIS)
            if (shown === showing) {
                shown = null
                ended()
            }
        }
    }
}
