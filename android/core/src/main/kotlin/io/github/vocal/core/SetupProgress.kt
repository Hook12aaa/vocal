package io.github.vocal.core

data class SetupProgress(val micGranted: Boolean, val serviceOn: Boolean, val unrestricted: Boolean) {
    val next: SetupStep? =
        when {
            !micGranted -> SetupStep.Microphone
            !serviceOn -> SetupStep.TurnOn
            !unrestricted -> SetupStep.KeepAwake
            else -> null
        }

    val done: Boolean = next == null
}
