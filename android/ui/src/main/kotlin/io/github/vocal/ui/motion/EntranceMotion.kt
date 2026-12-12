package io.github.vocal.ui.motion

import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

data class EntranceMotion(val rise: Dp, val enterScale: Float, val leaveScale: Float) {
    companion object {
        val reel = EntranceMotion(rise = 8.dp, enterScale = 0.85f, leaveScale = 0.9f)
        val sheet = EntranceMotion(rise = 12.dp, enterScale = 1f, leaveScale = 1f)
    }
}
