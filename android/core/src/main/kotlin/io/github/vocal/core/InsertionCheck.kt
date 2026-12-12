package io.github.vocal.core

import kotlin.math.max
import kotlin.math.min

object InsertionCheck {
    fun merged(field: FieldText, text: String): Merged {
        val replaced = replacedRange(field)
        return Merged(field.text.replaceRange(replaced, text), replaced.first + text.length)
    }

    fun outcome(before: FieldText, after: String, text: String): Insertion =
        when {
            landed(before, after, text) -> Insertion.Landed
            after == before.text -> Insertion.Unchanged
            else -> Insertion.Changed
        }

    private fun landed(before: FieldText, after: String, text: String): Boolean {
        val replaced = replacedRange(before)
        val replacedLength = replaced.last - replaced.first + 1
        return after.length == before.text.length + text.length - replacedLength &&
            after.contains(text) &&
            after.startsWith(before.text.substring(0, replaced.first)) &&
            after.endsWith(before.text.substring(replaced.last + 1))
    }

    private fun replacedRange(field: FieldText): IntRange {
        val start = min(field.selectionStart, field.selectionEnd)
        val end = max(field.selectionStart, field.selectionEnd)
        val selectionKnown = start >= 0 && end <= field.text.length
        return if (selectionKnown) start until end else field.text.length until field.text.length
    }
}
