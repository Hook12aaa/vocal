package io.github.vocal.core

import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Runnable

class HeldDispatcher : CoroutineDispatcher() {
    private val held = ArrayDeque<Runnable>()

    val waiting: Int get() = held.size

    override fun dispatch(context: CoroutineContext, block: Runnable) {
        held.addLast(block)
    }

    fun release() {
        while (held.isNotEmpty()) held.removeFirst().run()
    }
}
