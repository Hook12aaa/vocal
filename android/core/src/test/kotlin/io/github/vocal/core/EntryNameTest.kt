package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class EntryNameTest {
    @Test
    fun readsTheTimeAndSequenceFromAWellFormedName() {
        assertEquals(EntryName(1_700_000_000_123, 4), EntryName.parse("1700000000123-4.dictation"))
        assertEquals(EntryName(0, 0), EntryName.parse("0-0.dictation"))
    }

    @Test
    fun refusesNamesThatAreNotATimeAndASequence() {
        listOf(
            "",
            "12.dictation",
            "12-.dictation",
            "-3.dictation",
            "12-3",
            "12-3.dictation.tmp",
            "12-3-4.dictation",
            "a-3.dictation",
            "12-b.dictation",
            "+12-3.dictation",
            "12-3.txt",
            "012-3.dictation",
            "12-03.dictation",
            "99999999999999999999-0.dictation",
            "0-99999999999999999999.dictation",
        ).forEach { assertNull(EntryName.parse(it), it) }
    }

    @Test
    fun ordersByTimeThenSequence() {
        val names = listOf(EntryName(20, 0), EntryName(10, 3), EntryName(20, 1), EntryName(10, 12))
        assertEquals(
            listOf(EntryName(10, 3), EntryName(10, 12), EntryName(20, 0), EntryName(20, 1)),
            names.sorted(),
        )
    }
}
