package io.github.vocal.ui.recent

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import app.cash.paparazzi.Paparazzi
import io.github.vocal.core.Dictation
import io.github.vocal.ui.Devices
import org.junit.Rule
import org.junit.Test

class RecentListRenders {
    @get:Rule
    val paparazzi = Paparazzi(deviceConfig = Devices.flipMain, useDeviceResolution = true)

    private val one = listOf(Dictation("1733493900000-2", 1_733_493_900_000L, "com.whatsapp", "Running ten minutes late, save me a seat."))

    private val five = listOf(
        Dictation("1733493900000-6", 1_733_493_900_000L, "com.whatsapp", "Running ten minutes late, save me a seat."),
        Dictation("1733493800000-5", 1_733_493_800_000L, null, "Buy oat milk, eggs and the good bread.\nAnd batteries for the remote."),
        Dictation("1733493700000-4", 1_733_493_700_000L, "com.samsung.android.messaging", "  Happy birthday! 🎉 Hope the day is a good one."),
        Dictation("1733493600000-3", 1_733_493_600_000L, "com.google.android.gm", "Thanks, that works for me."),
        Dictation("1733493500000-2", 1_733_493_500_000L, "com.whatsapp", "On my way."),
    )

    private val long = listOf(
        Dictation(
            "1733493900000-1",
            1_733_493_900_000L,
            "com.google.android.gm",
            "Hi both, a quick note on Thursday. The room moved to the third floor,\nthe projector there needs the grey adapter,\n" +
                "and lunch is now at half twelve instead of one, so please bring the printed agenda with you.",
        ),
    )

    @Test
    fun oneEntry() = render(one)

    @Test
    fun fiveEntries() = render(five)

    @Test
    fun longEntry() = render(long)

    @Test
    fun foldOneEntry() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        render(one)
    }

    @Test
    fun foldFiveEntries() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        render(five)
    }

    @Test
    fun foldLongEntry() {
        paparazzi.unsafeUpdateConfig(deviceConfig = Devices.foldInner)
        render(long)
    }

    private fun render(entries: List<Dictation>) = paparazzi.snapshot {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.BottomCenter) {
            RecentList(entries, onInsert = {}, onCopy = {}, onAllHistory = {}, onDismiss = {})
        }
    }
}
