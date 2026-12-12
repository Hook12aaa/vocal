package io.github.vocal.ui.history

import io.github.vocal.core.Retention

internal val Retention.label: String
    get() = when (this) {
        Retention.Off -> "Off"
        Retention.OneHour -> "1 hour"
        Retention.OneDay -> "24 hours"
        Retention.OneWeek -> "7 days"
    }
