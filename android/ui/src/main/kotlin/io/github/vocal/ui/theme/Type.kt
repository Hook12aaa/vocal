package io.github.vocal.ui.theme

import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp

object Type {
    val display = TextStyle(fontFamily = Faces.body, fontWeight = FontWeight.Bold, fontSize = 32.sp, lineHeight = 40.sp, letterSpacing = (-0.01).em, color = Ink.ink)
    val title = TextStyle(fontFamily = Faces.body, fontWeight = FontWeight.Bold, fontSize = 22.sp, lineHeight = 28.sp, color = Ink.ink)
    val bodyLarge = TextStyle(fontFamily = Faces.body, fontWeight = FontWeight.Normal, fontSize = 20.sp, lineHeight = 28.sp, color = Ink.ink)
    val body = TextStyle(fontFamily = Faces.body, fontWeight = FontWeight.Normal, fontSize = 18.sp, lineHeight = 24.sp, color = Ink.inkSoft)
    val button = TextStyle(fontFamily = Faces.body, fontWeight = FontWeight.Bold, fontSize = 20.sp, lineHeight = 24.sp, color = Ink.ink)
    val wordmark = TextStyle(fontFamily = Faces.stamp, fontWeight = FontWeight.Black, fontSize = 20.sp, lineHeight = 24.sp, letterSpacing = 0.12.em, color = Ink.paper)
    val stamp = TextStyle(fontFamily = Faces.stamp, fontWeight = FontWeight.Black, fontSize = 13.sp, lineHeight = 16.sp, letterSpacing = 0.16.em, color = Ink.ink)
    val note = TextStyle(fontFamily = Faces.stamp, fontWeight = FontWeight.Bold, fontSize = 12.sp, lineHeight = 16.sp, letterSpacing = 0.16.em, color = Ink.paper)
    val tape = TextStyle(fontFamily = Faces.stamp, fontWeight = FontWeight.Black, fontSize = 15.sp, lineHeight = 20.sp, letterSpacing = 0.01.em, color = Ink.ink)
    val counter = TextStyle(fontFamily = Faces.mono, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, lineHeight = 24.sp, color = Ink.ink)
    val caption = TextStyle(fontFamily = Faces.mono, fontWeight = FontWeight.Medium, fontSize = 12.sp, lineHeight = 16.sp, color = Ink.inkSoft)
}
