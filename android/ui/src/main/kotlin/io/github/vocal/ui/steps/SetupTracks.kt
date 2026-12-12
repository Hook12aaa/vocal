package io.github.vocal.ui.steps

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import io.github.vocal.core.SetupProgress
import io.github.vocal.core.SetupStep
import io.github.vocal.ui.parts.SpliceRule
import io.github.vocal.ui.parts.StepRow
import io.github.vocal.ui.parts.StepState

@Composable
internal fun SetupTracks(
    progress: SetupProgress,
    modifier: Modifier = Modifier,
    detail: @Composable ColumnScope.(SetupStep, StepState) -> Unit = { _, _ -> },
) {
    Column(modifier) {
        SetupStep.entries.forEachIndexed { index, step ->
            if (index > 0) SpliceRule()
            val state = progress.stateOf(step)
            StepRow(index + 1, step.title, state) { detail(step, state) }
        }
    }
}
