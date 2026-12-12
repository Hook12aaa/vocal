package io.github.vocal.core

internal sealed interface RecorderOutcome {
    sealed interface Jammed : RecorderOutcome {
        val jam: Jam
    }

    data object Finalised : RecorderOutcome

    data object StorageFull : Jammed {
        override val jam: Jam get() = Jam.StorageFull
    }

    data class StartFailed(override val jam: Jam) : Jammed

    data object StopFailed : Jammed {
        override val jam: Jam get() = Jam.MicBusy
    }
}
