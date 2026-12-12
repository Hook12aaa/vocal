package io.github.vocal.core

enum class Retention(val millis: Long) {
    Off(0),
    OneHour(3_600_000),
    OneDay(86_400_000),
    OneWeek(604_800_000),
}
