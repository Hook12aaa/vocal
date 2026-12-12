package io.github.vocal.history

import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

class EntryTimeTest {
    private val london = ZoneId.of("Europe/London")
    private val times = EntryTime(london, DateTimeFormatter.ofPattern("HH:mm", Locale.UK), DateTimeFormatter.ofPattern("d MMM", Locale.UK))

    private fun at(text: String, zone: ZoneId = london): Long = ZonedDateTime.of(LocalDateTime.parse(text), zone).toInstant().toEpochMilli()

    @Test
    fun todayIsTheTimeAlone() {
        assertEquals("14:05", times.format(at("2026-12-06T14:05"), now = at("2026-12-06T16:30")))
    }

    @Test
    fun justBeforeMidnightIsYesterdayOnceTheDayTurns() {
        assertEquals("Yesterday 23:50", times.format(at("2026-12-05T23:50"), now = at("2026-12-06T00:10")))
    }

    @Test
    fun olderThanYesterdayCarriesTheDate() {
        assertEquals("1 Dec 14:05", times.format(at("2026-12-01T14:05"), now = at("2026-12-06T10:00")))
    }

    @Test
    fun theDayIsReadInTheLocalZone() {
        val tokyo = EntryTime(ZoneId.of("Asia/Tokyo"), DateTimeFormatter.ofPattern("HH:mm", Locale.UK), DateTimeFormatter.ofPattern("d MMM", Locale.UK))
        assertEquals("Yesterday 23:30", tokyo.format(at("2026-12-05T14:30", ZoneId.of("UTC")), now = at("2026-12-06T01:00", ZoneId.of("UTC"))))
    }
}
