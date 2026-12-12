package io.github.vocal.ui

import io.github.vocal.core.SetupProgress

object SetupFixtures {
    val micGranted = SetupProgress(micGranted = true, serviceOn = false, unrestricted = false)
    val serviceOn = SetupProgress(micGranted = true, serviceOn = true, unrestricted = false)
    val allGranted = SetupProgress(micGranted = true, serviceOn = true, unrestricted = true)
}
