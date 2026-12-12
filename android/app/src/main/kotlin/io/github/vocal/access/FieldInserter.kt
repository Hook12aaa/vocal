package io.github.vocal.access

import android.accessibilityservice.InputMethod
import android.os.Bundle
import android.view.accessibility.AccessibilityNodeInfo
import io.github.vocal.core.FieldText
import io.github.vocal.core.FocusTarget
import io.github.vocal.core.Inserter
import io.github.vocal.core.Insertion
import io.github.vocal.core.InsertionCheck
import kotlinx.coroutines.delay

class FieldInserter(private val connection: () -> InputMethod.AccessibilityInputConnection?) : Inserter {
    private companion object {
        const val READBACK_MILLIS = 400L
    }

    private enum class Commit { Typed, Untyped, NotConfirmed }

    override suspend fun insert(text: String, into: FocusTarget): Boolean {
        require(into is FieldTarget) { "Vocal types only into fields the accessibility service found" }
        val field = into.field
        if (!field.refresh()) return false
        val before = snapshot(field)
        if (!into.isStillFocused()) return false
        return when (commitThroughConnection(into, before, text)) {
            Commit.Typed -> true
            Commit.Untyped -> false
            Commit.NotConfirmed -> setTextDirectly(field, before, text)
        }
    }

    private suspend fun commitThroughConnection(into: FieldTarget, before: FieldText, text: String): Commit {
        val inputConnection = connection() ?: return Commit.NotConfirmed
        inputConnection.commitText(text, 1, null)
        if (readBack(into.field, before, text) != Insertion.Unchanged) return Commit.Typed
        return if (into.isStillFocused()) Commit.NotConfirmed else Commit.Untyped
    }

    private suspend fun setTextDirectly(field: AccessibilityNodeInfo, before: FieldText, text: String): Boolean {
        val merged = InsertionCheck.merged(before, text)
        field.performAction(
            AccessibilityNodeInfo.ACTION_SET_TEXT,
            Bundle().apply { putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, merged.text) },
        )
        field.performAction(
            AccessibilityNodeInfo.ACTION_SET_SELECTION,
            Bundle().apply {
                putInt(AccessibilityNodeInfo.ACTION_ARGUMENT_SELECTION_START_INT, merged.cursor)
                putInt(AccessibilityNodeInfo.ACTION_ARGUMENT_SELECTION_END_INT, merged.cursor)
            },
        )
        val outcome = readBack(field, before, text)
        return outcome != null && outcome != Insertion.Unchanged
    }

    private suspend fun readBack(field: AccessibilityNodeInfo, before: FieldText, text: String): Insertion? {
        delay(READBACK_MILLIS)
        if (!field.refresh()) return null
        return InsertionCheck.outcome(before, shownText(field), text)
    }

    private fun snapshot(field: AccessibilityNodeInfo): FieldText =
        FieldText(shownText(field), field.textSelectionStart, field.textSelectionEnd)

    private fun shownText(field: AccessibilityNodeInfo): String =
        if (field.isShowingHintText || field.text == null) "" else field.text.toString()
}
