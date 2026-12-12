package io.github.vocal.core

sealed interface MicOption {
    data object Phone : MicOption

    data class External(val mic: InputMic) : MicOption
}
