package io.github.vocal.prefs

import io.github.vocal.core.Spot

object StoredSpot {
    private const val KEY_PREFIX = "spot_"
    private const val SEPARATOR = ':'

    fun read(strings: StoredStrings, shapeKey: String): Spot? = strings[KEY_PREFIX + shapeKey]?.let(::parse)

    fun write(strings: StoredStrings, shapeKey: String, spot: Spot) {
        strings[KEY_PREFIX + shapeKey] = "${spot.edgeRight}$SEPARATOR${spot.yFraction}"
    }

    private fun parse(stored: String): Spot {
        val parts = stored.split(SEPARATOR)
        require(parts.size == 2) { "stored spot is damaged: $stored" }
        return Spot(edgeRight = parts[0].toBooleanStrict(), yFraction = parts[1].toFloat())
    }
}
