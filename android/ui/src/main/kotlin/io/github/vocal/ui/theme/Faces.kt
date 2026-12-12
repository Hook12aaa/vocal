package io.github.vocal.ui.theme

import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import io.github.vocal.ui.R

object Faces {
    val stamp = FontFamily(
        Font(R.font.archivo_expanded_bold, FontWeight.Bold),
        Font(R.font.archivo_expanded_heavy, FontWeight.Black),
    )
    val body = FontFamily(
        Font(R.font.atkinson_regular, FontWeight.Normal),
        Font(R.font.atkinson_bold, FontWeight.Bold),
    )
    val mono = FontFamily(
        Font(R.font.plex_mono_medium, FontWeight.Medium),
        Font(R.font.plex_mono_semibold, FontWeight.SemiBold),
    )
}
