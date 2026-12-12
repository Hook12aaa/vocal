package io.github.vocal.core

internal interface TakePipelineDelegate {
    fun takeQueued(showing: BubbleState)

    fun takeLeftQueue()

    fun present(state: BubbleState)

    fun concluded(conclusion: TakeConclusion)
}
