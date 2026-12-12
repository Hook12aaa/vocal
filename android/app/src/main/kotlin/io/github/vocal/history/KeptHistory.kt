package io.github.vocal.history

import io.github.vocal.core.Dictation
import io.github.vocal.core.Retention

data class KeptHistory(val retention: Retention, val dictations: List<Dictation>)
