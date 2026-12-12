package io.github.vocal.history

import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

class EntryTime(private val zone: ZoneId, private val clock: DateTimeFormatter, private val date: DateTimeFormatter) {
    fun format(at: Long, now: Long): String {
        val moment = Instant.ofEpochMilli(at).atZone(zone)
        val today = Instant.ofEpochMilli(now).atZone(zone).toLocalDate()
        val time = clock.format(moment)
        return when (ChronoUnit.DAYS.between(moment.toLocalDate(), today)) {
            0L -> time
            1L -> "Yesterday $time"
            else -> "${date.format(moment)} $time"
        }
    }
}
