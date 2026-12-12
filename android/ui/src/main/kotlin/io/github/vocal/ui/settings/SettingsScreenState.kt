package io.github.vocal.ui.settings

import io.github.vocal.core.MicOption
import io.github.vocal.core.SetupProgress

data class SettingsScreenState(val progress: SetupProgress, val mics: List<MicOption>, val chosen: MicOption)
