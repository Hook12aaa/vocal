package io.github.vocal.core

import java.io.IOException

class StorageFullException(cause: IOException) : IOException(cause.message, cause)

internal fun IOException.isOutOfSpace(): Boolean = message?.contains("ENOSPC") == true
