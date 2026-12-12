package io.github.vocal.core

fun wordCount(text: String): Int = text.split(Regex("\\s+")).count { it.isNotEmpty() }
