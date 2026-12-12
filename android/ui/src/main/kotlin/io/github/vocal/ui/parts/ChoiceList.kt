package io.github.vocal.ui.parts

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import io.github.vocal.ui.theme.Ink
import io.github.vocal.ui.theme.Radius
import io.github.vocal.ui.theme.Space

@Composable
fun <T> ChoiceList(
    choices: List<T>,
    chosen: T,
    label: (T) -> String,
    onChoose: (T) -> Unit,
    modifier: Modifier = Modifier,
) {
    val shape = RoundedCornerShape(Radius.box)
    Column(
        modifier
            .fillMaxWidth()
            .clip(shape)
            .background(Ink.paper)
            .border(1.5.dp, Ink.ink, shape)
            .selectableGroup(),
    ) {
        choices.forEachIndexed { index, choice ->
            if (index > 0) Box(Modifier.padding(start = Space.x7).fillMaxWidth().height(1.dp).background(Ink.hairline))
            RadioRow(label(choice), selected = choice == chosen, onClick = { onChoose(choice) })
        }
    }
}
