package io.github.vocal.setup

import org.junit.Assert.assertEquals
import org.junit.Test

class WholePercentTest {
    @Test
    fun publishesOnlyWhenTheWholePercentChanges() {
        val published = mutableListOf<Float>()
        val percent = WholePercent { published += it }

        listOf(0.001f, 0.004f, 0.011f, 0.0199f, 0.02f, 0.5f, 0.505f, 1f).forEach(percent::offer)

        assertEquals(listOf(0.001f, 0.011f, 0.02f, 0.5f, 1f), published)
    }
}
