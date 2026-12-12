package io.github.vocal.ui.history

import app.cash.paparazzi.Paparazzi
import io.github.vocal.core.Retention
import io.github.vocal.ui.Devices
import org.junit.Rule
import org.junit.Test

class HistoryScreenRenders {
    @get:Rule
    val paparazzi = Paparazzi(deviceConfig = Devices.flipMain, useDeviceResolution = true)

    private val three = listOf(
        HistoryEntry("1733493900000-2", "14:05", "WhatsApp", "Running ten minutes late, save me a seat."),
        HistoryEntry("1733476320000-1", "09:12", null, "Buy oat milk, eggs and the good bread.\nAnd batteries for the remote."),
        HistoryEntry("1733420400000-0", "Yesterday 18:40", "Samsung Messages", "  Happy birthday! 🎉 Hope the day is a good one."),
    )

    @Test
    fun emptyOn() = render(HistoryScreenState(Retention.OneDay, emptyList()))

    @Test
    fun emptyOff() = render(HistoryScreenState(Retention.Off, emptyList()))

    @Test
    fun threeEntries() = render(HistoryScreenState(Retention.OneDay, three))

    @Test
    fun foldEmptyOn() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        render(HistoryScreenState(Retention.OneDay, emptyList()))
    }

    @Test
    fun foldEmptyOff() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        render(HistoryScreenState(Retention.Off, emptyList()))
    }

    @Test
    fun foldThreeEntries() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        render(HistoryScreenState(Retention.OneWeek, three))
    }

    private fun render(state: HistoryScreenState) = paparazzi.snapshot {
        HistoryScreen(state, onKeepFor = {}, onCopy = {}, onDelete = {}, onDeleteAll = {})
    }
}
