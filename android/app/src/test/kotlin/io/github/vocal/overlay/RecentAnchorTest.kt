package io.github.vocal.overlay

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class RecentAnchorTest {
    @Test
    fun aListOpenedWithNoKeyboardStaysThroughRepeatedNoKeyboardReports() {
        assertFalse(RecentAnchor(0, null).lostTo(RecentAnchor(0, null)))
    }

    @Test
    fun aListStaysWhenAKeyboardOpensOrMoves() {
        assertFalse(RecentAnchor(0, null).lostTo(RecentAnchor(0, 1200)))
        assertFalse(RecentAnchor(0, 1200).lostTo(RecentAnchor(0, 1100)))
    }

    @Test
    fun aListGoesWhenItsKeyboardCloses() {
        assertTrue(RecentAnchor(0, 1200).lostTo(RecentAnchor(0, null)))
    }

    @Test
    fun aListGoesWhenTheDisplayChanges() {
        assertTrue(RecentAnchor(0, null).lostTo(RecentAnchor(2, null)))
        assertTrue(RecentAnchor(0, 1200).lostTo(RecentAnchor(2, 900)))
    }
}
