package io.github.vocal.core

import java.io.IOException
import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class OutOfSpaceTest {
    @Test
    fun enospcMessageIsOutOfSpace() {
        assertTrue(IOException("write failed: ENOSPC (No space left on device)").isOutOfSpace())
    }

    @Test
    fun otherMessagesAreNot() {
        assertFalse(IOException("connection reset").isOutOfSpace())
        assertFalse(IOException().isOutOfSpace())
    }
}
