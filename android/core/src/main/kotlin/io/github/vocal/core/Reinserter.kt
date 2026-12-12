package io.github.vocal.core

class Reinserter(private val focus: Focus, private val inserter: Inserter) {
    suspend fun reinsert(text: String): Boolean {
        val target = focus.current() ?: return false
        return target.isStillFocused() && inserter.insert(text, target)
    }
}
