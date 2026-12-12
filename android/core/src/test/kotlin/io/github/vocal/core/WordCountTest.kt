package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals

class WordCountTest {
    @Test
    fun countsWordsSeparatedByAnyWhitespace() {
        assertEquals(2, wordCount("  hello\n world  "))
    }

    @Test
    fun emptyTextHasNoWords() {
        assertEquals(0, wordCount(""))
    }
}
