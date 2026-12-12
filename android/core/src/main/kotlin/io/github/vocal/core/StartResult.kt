package io.github.vocal.core

internal sealed interface StartResult {
    class Running(val route: MicRoute) : StartResult

    class Failed(val jam: Jam) : StartResult
}
