package io.github.vocal.core

sealed interface ReelTapAction {
    data object OpenRecent : ReelTapAction

    data object OpenSetup : ReelTapAction

    data object OpenStorage : ReelTapAction

    data object Toggle : ReelTapAction
}
