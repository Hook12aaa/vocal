package io.github.vocal.core

import java.io.IOException
import kotlinx.coroutines.CancellationException

internal inline fun <T> catchingFailure(block: () -> T): Result<T> =
    try {
        Result.success(block())
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (failure: Exception) {
        Result.failure(failure)
    }

internal fun IOException.jam(): Jam = Jam.StorageFull
