package io.github.vocal.prefs

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StoredMicRefusalTest {
    private val strings = MapStrings()

    @Test
    fun noRefusalUntilOneIsRemembered() {
        assertFalse(StoredMicRefusal.refusedBefore(strings))
        assertEquals(0, strings.size)
    }

    @Test
    fun aStoredRefusalIsRead() {
        strings["mic_refused_once"] = "true"
        assertTrue(StoredMicRefusal.refusedBefore(strings))
    }

    @Test
    fun aRefusalSurvivesARestart() {
        StoredMicRefusal.remember(strings)
        assertTrue(StoredMicRefusal.refusedBefore(strings))
    }

    @Test
    fun aRememberedRefusalKeepsItsStringForm() {
        StoredMicRefusal.remember(strings)
        assertEquals("true", strings["mic_refused_once"])
    }
}
