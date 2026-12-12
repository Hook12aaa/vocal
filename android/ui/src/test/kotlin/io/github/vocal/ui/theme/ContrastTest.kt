package io.github.vocal.ui.theme

import androidx.compose.ui.graphics.Color
import io.github.vocal.ui.sheet.BitmapInks
import org.junit.Assert.assertTrue
import org.junit.Test

class ContrastTest {
    @Test
    fun bodyTextAA() {
        assertAtLeast(4.5, Ink.ink, Ink.paper, "ink on paper")
        assertAtLeast(4.5, Ink.inkSoft, Ink.paper, "inkSoft on paper")
    }

    @Test
    fun tapeTextAA() {
        assertAtLeast(4.5, Ink.ink, Ink.label, "ink on label")
    }

    @Test
    fun lampOnBezel() {
        assertAtLeast(3.0, Ink.rec, BitmapInks.shell, "rec on shell")
        assertAtLeast(3.0, Ink.read, BitmapInks.shell, "read on shell")
        assertAtLeast(3.0, Ink.jam, BitmapInks.shell, "jam on shell")
    }

    private fun assertAtLeast(minimum: Double, foreground: Color, background: Color, pair: String) {
        val ratio = WcagContrast.ratio(foreground, background)
        assertTrue("$pair is %.2f:1, needs %.1f:1".format(ratio, minimum), ratio >= minimum)
    }
}
