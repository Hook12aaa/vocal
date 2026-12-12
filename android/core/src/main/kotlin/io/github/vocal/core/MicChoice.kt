package io.github.vocal.core

object MicChoice {
    fun options(connected: List<InputMic>): List<MicOption> = listOf(MicOption.Phone) + connected.map(MicOption::External)

    fun resolve(chosenKey: String?, connected: List<InputMic>): InputMic? = connected.firstOrNull { it.key == chosenKey }

    fun chosen(chosenKey: String?, connected: List<InputMic>): MicOption =
        when (val mic = resolve(chosenKey, connected)) {
            null -> MicOption.Phone
            else -> MicOption.External(mic)
        }

    fun route(chosenKey: String?, resolved: InputMic?): MicRoute =
        when {
            resolved != null -> MicRoute.Chosen
            chosenKey != null -> MicRoute.PhoneBecauseChosenAbsent
            else -> MicRoute.Phone
        }
}
