package io.github.vocal.core

interface FocusTarget {
    val app: String?
    val isSecret: Boolean

    fun isStillFocused(): Boolean
}
