package io.github.vocal.setup

class WholePercent(private val publish: (Float) -> Unit) {
    private var shownPercent: Int? = null

    fun offer(fraction: Float) {
        val percent = (fraction * 100).toInt()
        if (percent == shownPercent) return
        shownPercent = percent
        publish(fraction)
    }
}
