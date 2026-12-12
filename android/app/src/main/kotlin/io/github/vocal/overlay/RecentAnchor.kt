package io.github.vocal.overlay

data class RecentAnchor(val displayId: Int, val keyboardTop: Int?) {
    fun lostTo(next: RecentAnchor): Boolean =
        next.displayId != displayId || (keyboardTop != null && next.keyboardTop == null)
}
