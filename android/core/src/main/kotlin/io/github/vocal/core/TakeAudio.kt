package io.github.vocal.core

import java.io.File

sealed interface TakeAudio {
    val file: File

    data class Recorded(val id: TakeId, override val file: File) : TakeAudio

    data class Kept(override val file: File) : TakeAudio
}
