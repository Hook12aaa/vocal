package io.github.vocal.core

class BubblePlacement(
    private val load: (String) -> Spot?,
    private val save: (String, Spot) -> Unit,
) {
    fun spot(shape: ScreenShape): Spot = load(shape.key) ?: FIRST_SPOT

    fun dropped(shape: ScreenShape, xDp: Float, yDp: Float) {
        val nearerSideIsRight = xDp >= shape.widthDp / 2f
        val fraction = (yDp / shape.heightDp).coerceIn(0f, 1f)
        save(shape.key, Spot(nearerSideIsRight, fraction))
    }

    private companion object {
        val FIRST_SPOT = Spot(edgeRight = true, yFraction = 0.62f)
    }
}
