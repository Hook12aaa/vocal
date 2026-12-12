package io.github.vocal.ui.parts

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

@Composable
fun PrimaryButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier) =
    FaceButton(text, onClick, modifier) { label, pressed, focused, faceModifier -> TapeFace(label, pressed, focused, faceModifier) }
