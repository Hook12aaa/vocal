package io.github.vocal.prefs

import io.github.vocal.core.Retention
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class StoredRetentionTest {
    private val strings = MapStrings()

    @Test
    fun oneDayIsTheDefault() {
        assertEquals(Retention.OneDay, StoredRetention.read(strings))
        assertEquals(0, strings.size)
    }

    @Test
    fun aStoredRetentionIsReadByName() {
        strings["history_retention"] = "OneWeek"
        assertEquals(Retention.OneWeek, StoredRetention.read(strings))
    }

    @Test
    fun aWrittenRetentionIsRead() {
        StoredRetention.write(strings, Retention.OneWeek)
        assertEquals(Retention.OneWeek, StoredRetention.read(strings))
    }

    @Test
    fun aWrittenRetentionKeepsItsStringForm() {
        StoredRetention.write(strings, Retention.OneHour)
        assertEquals("OneHour", strings["history_retention"])

        StoredRetention.write(strings, Retention.Off)
        assertEquals("Off", strings["history_retention"])
    }

    @Test
    fun aDamagedRetentionFailsLoudly() {
        strings["history_retention"] = "Forever"
        val thrown = assertThrows(IllegalArgumentException::class.java) { StoredRetention.read(strings) }
        assertEquals("stored history retention is damaged: Forever", thrown.message)
    }
}
