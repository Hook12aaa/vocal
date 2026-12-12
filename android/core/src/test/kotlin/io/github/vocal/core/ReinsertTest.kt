package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.rules.TemporaryFolder

@OptIn(ExperimentalCoroutinesApi::class)
class ReinsertTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun TestScope.harness(focus: List<FocusTarget?>) = ControllerHarness(this, folder.root, focus)

    @Test
    fun reinsertTypesIntoTheFocusedField() = runTest {
        val x = FakeTarget("x")
        val h = harness(listOf(x))

        assertTrue(Reinserter(h.focus, h.inserter).reinsert("  back again 🎉\nsecond line"))

        assertEquals(listOf<InsertEvent>(InsertEvent.Insert("  back again 🎉\nsecond line", x)), h.inserter.log)
    }

    @Test
    fun reinsertWithNoFocusedFieldReturnsFalse() = runTest {
        val h = harness(listOf(null))

        assertFalse(Reinserter(h.focus, h.inserter).reinsert("nowhere to go"))

        assertTrue(h.inserter.log.isEmpty())
    }

    @Test
    fun reinsertIntoAFieldThatLostFocusReturnsFalse() = runTest {
        val x = FakeTarget("x").apply { focused = false }
        val h = harness(listOf(x))

        assertFalse(Reinserter(h.focus, h.inserter).reinsert("too late"))

        assertTrue(h.inserter.log.isEmpty())
    }
}
