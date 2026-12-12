package io.github.vocal.ui.setup

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import io.github.vocal.core.SetupStep
import io.github.vocal.ui.parts.RestrictedSettingsHelp
import io.github.vocal.ui.parts.StepState
import io.github.vocal.ui.theme.Space

@Composable
internal fun ColumnScope.RestrictedSettingsDetail(step: SetupStep, state: StepState) {
    if (step == SetupStep.TurnOn && state == StepState.Next) {
        Spacer(Modifier.height(Space.x1))
        RestrictedSettingsHelp()
    }
}
