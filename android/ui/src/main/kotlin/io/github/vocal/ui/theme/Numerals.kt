package io.github.vocal.ui.theme

import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle

object Numerals {
    private val number = Regex("\\d+(?: MB|%)?")
    private val mono = SpanStyle(fontFamily = Faces.mono, fontWeight = FontWeight.SemiBold)

    fun inMono(text: String): AnnotatedString = buildAnnotatedString {
        var at = 0
        number.findAll(text).forEach { match ->
            append(text.substring(at, match.range.first))
            withStyle(mono) { append(match.value) }
            at = match.range.last + 1
        }
        append(text.substring(at))
    }
}
