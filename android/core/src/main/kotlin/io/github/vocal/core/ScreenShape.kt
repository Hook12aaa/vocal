package io.github.vocal.core

data class ScreenShape(val widthDp: Int, val heightDp: Int) {
    val key: String = "${widthDp}x$heightDp"
}
