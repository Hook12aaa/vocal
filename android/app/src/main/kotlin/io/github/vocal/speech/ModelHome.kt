package io.github.vocal.speech

import android.content.Context
import java.io.File

object ModelHome {
    fun directory(context: Context): File = File(context.filesDir, "model")
}
