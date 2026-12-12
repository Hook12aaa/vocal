package io.github.vocal.prefs

import io.github.vocal.core.MobileData
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class StoredMobileDataTest {
    private val strings = MapStrings()

    @Test
    fun nothingAnsweredReadsAsUnanswered() {
        assertEquals(MobileData.Unanswered, StoredMobileData.read(strings))
    }

    @Test
    fun answerSurvivesARestart() {
        StoredMobileData.write(strings, MobileData.Refused)
        assertEquals(MobileData.Refused, StoredMobileData.read(strings))

        StoredMobileData.write(strings, MobileData.Allowed)
        assertEquals(MobileData.Allowed, StoredMobileData.read(strings))
    }

    @Test
    fun aStoredAnswerKeepsItsStringForm() {
        StoredMobileData.write(strings, MobileData.Allowed)
        assertEquals("true", strings["mobile_data_allowed"])

        StoredMobileData.write(strings, MobileData.Refused)
        assertEquals("false", strings["mobile_data_allowed"])
    }

    @Test
    fun writingUnansweredFailsLoudly() {
        assertThrows(IllegalArgumentException::class.java) { StoredMobileData.write(strings, MobileData.Unanswered) }
    }

    @Test
    fun damagedAnswerFailsLoudly() {
        strings["mobile_data_allowed"] = "maybe"
        assertThrows(IllegalArgumentException::class.java) { StoredMobileData.read(strings) }
    }
}
