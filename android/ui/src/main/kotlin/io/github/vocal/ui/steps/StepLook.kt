package io.github.vocal.ui.steps

import io.github.vocal.core.SetupProgress
import io.github.vocal.core.SetupStep
import io.github.vocal.ui.parts.StepState

internal val SetupStep.title: String
    get() = when (this) {
        SetupStep.Microphone -> "Allow microphone"
        SetupStep.TurnOn -> "Turn on Vocal"
        SetupStep.KeepAwake -> "Keep Vocal awake"
    }

private fun SetupProgress.isDone(step: SetupStep): Boolean = when (step) {
    SetupStep.Microphone -> micGranted
    SetupStep.TurnOn -> serviceOn
    SetupStep.KeepAwake -> unrestricted
}

internal fun SetupProgress.stateOf(step: SetupStep): StepState = when {
    isDone(step) -> StepState.Done
    step == next -> StepState.Next
    else -> StepState.Waiting
}
