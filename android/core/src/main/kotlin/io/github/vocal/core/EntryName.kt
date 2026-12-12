package io.github.vocal.core

internal data class EntryName(val at: Long, val sequence: Long) : Comparable<EntryName> {
    val id: String get() = "$at-$sequence"

    override fun compareTo(other: EntryName): Int = compareValuesBy(this, other, { it.at }, { it.sequence })

    companion object {
        const val EXTENSION = "dictation"
        private val SHAPE = Regex("""(0|[1-9]\d*)-(0|[1-9]\d*)\.$EXTENSION""")

        fun parse(fileName: String): EntryName? {
            val match = SHAPE.matchEntire(fileName) ?: return null
            val at = match.groupValues[1].toLongOrNull() ?: return null
            val sequence = match.groupValues[2].toLongOrNull() ?: return null
            return EntryName(at, sequence)
        }
    }
}
