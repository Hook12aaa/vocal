package io.github.vocal.audio

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager

fun Context.micGranted(): Boolean =
    checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
