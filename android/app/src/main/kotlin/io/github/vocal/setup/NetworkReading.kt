package io.github.vocal.setup

import io.github.vocal.core.Network

object NetworkReading {
    fun of(validated: Boolean, unmetered: Boolean): Network = when {
        !validated -> Network.None
        unmetered -> Network.WiFi
        else -> Network.Metered
    }
}
