package io.github.vocal.prefs

import io.github.vocal.service.RecordPath
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class StoredRecordPathTest {
    private val strings = MapStrings()

    @Test
    fun tapIsTheDefaultPath() {
        assertEquals(RecordPath.Tap, StoredRecordPath.read(strings))
        assertEquals(0, strings.size)
    }

    @Test
    fun aStoredPathIsReadByName() {
        strings["record_path"] = "Persistent"
        assertEquals(RecordPath.Persistent, StoredRecordPath.read(strings))
    }

    @Test
    fun aWrittenPathIsRead() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        assertEquals(RecordPath.Persistent, StoredRecordPath.read(strings))
    }

    @Test
    fun aWrittenPathKeepsItsStringForm() {
        StoredRecordPath.write(strings, RecordPath.Persistent)
        assertEquals("Persistent", strings["record_path"])

        StoredRecordPath.write(strings, RecordPath.Tap)
        assertEquals("Tap", strings["record_path"])
    }

    @Test
    fun aDamagedPathFailsLoudly() {
        strings["record_path"] = "Sideways"
        val thrown = assertThrows(IllegalArgumentException::class.java) { StoredRecordPath.read(strings) }
        assertEquals("No enum constant io.github.vocal.service.RecordPath.Sideways", thrown.message)
    }
}
