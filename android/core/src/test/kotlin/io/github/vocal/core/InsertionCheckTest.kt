package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals

class InsertionCheckTest {
    @Test
    fun mergeReplacesSelection() {
        assertEquals(Merged("hello kind world", 10), InsertionCheck.merged(FieldText("hello cruel world", 6, 11), "kind"))
        assertEquals(Merged("hello big world", 10), InsertionCheck.merged(FieldText("hello world", 6, 6), "big "))
    }

    @Test
    fun mergeAppendsWhenNoSelection() {
        assertEquals(Merged("hello there", 11), InsertionCheck.merged(FieldText("hello", -1, -1), " there"))
        assertEquals(Merged("note", 4), InsertionCheck.merged(FieldText("", -1, -1), "note"))
    }

    @Test
    fun landedTrueWhenExistingKept() {
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", 3, 3), "Hi big there", "big "))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("say cat now", 4, 7), "say dog now", "dog"))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("say cat now", 4, 7), "say cat now", "cat"))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("", -1, -1), "note", "note"))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("ok", -1, -1), "ok ok", " ok"))
    }

    @Test
    fun ignoredPasteIsNotLanded() {
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", 8, 8), "Hi there", "big"))
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("ok then ok", 10, 10), "ok then ok", "ok"))
    }

    @Test
    fun landedFalseWhenExistingLost() {
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", 8, 8), "big", "big"))
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", 3, 3), "Hi big ", "big "))
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", 3, 3), "big there", "big "))
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", -1, -1), "Hi therebig extra", "big"))
    }

    @Test
    fun backwardSelectionIsNormalised() {
        assertEquals(Merged("hello kind world", 10), InsertionCheck.merged(FieldText("hello cruel world", 11, 6), "kind"))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("say cat now", 7, 4), "say dog now", "dog"))
    }

    @Test
    fun bothIgnoredIsNotLanded() {
        val before = FieldText("Hi there", 3, 3)
        val afterIgnoredPaste = before.text
        val afterIgnoredSetText = before.text
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(before, afterIgnoredPaste, "big "))
        assertNotEquals(Insertion.Landed, InsertionCheck.outcome(before, afterIgnoredSetText, "big "))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(before, InsertionCheck.merged(before, "big ").text, "big "))
    }

    @Test
    fun insertionOutcomeLandedUnchangedChanged() {
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("Hi there", 3, 3), "Hi big there", "big "))
        assertEquals(Insertion.Landed, InsertionCheck.outcome(FieldText("", -1, -1), "note", "note"))
        assertEquals(Insertion.Unchanged, InsertionCheck.outcome(FieldText("Hi there", 3, 3), "Hi there", "big "))
        assertEquals(Insertion.Changed, InsertionCheck.outcome(FieldText("Hi there", 8, 8), "big", "big"))
        assertEquals(Insertion.Changed, InsertionCheck.outcome(FieldText("Message", -1, -1), "Yeah.", "Yeah."))
    }
}
