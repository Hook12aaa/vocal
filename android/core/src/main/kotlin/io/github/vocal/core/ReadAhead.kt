package io.github.vocal.core

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.launch

class ReadAhead(private val readPiece: suspend (FloatArray) -> String, private val scope: CoroutineScope) {
    private inner class TakeReading {
        val queue = Channel<PieceStream.Piece>(Channel.UNLIMITED)
        val texts = mutableMapOf<IntRange, String>()
        var failure: Exception? = null
        val reader = scope.launch {
            for (piece in queue) {
                if (failure != null) continue
                catchingFailure { readPiece(piece.samples) }
                    .onSuccess { text -> texts[piece.range] = text }
                    .onFailure { thrown -> failure = thrown as Exception }
            }
        }

        suspend fun readEarly(): Map<IntRange, String> {
            queue.close()
            reader.join()
            failure?.let { throw it }
            return texts
        }
    }

    private val takes = mutableMapOf<TakeId, TakeReading>()

    fun heard(take: TakeId, piece: PieceStream.Piece) {
        synchronized(takes) {
            val sent = takes.getOrPut(take) { TakeReading() }.queue.trySend(piece)
            check(sent.isSuccess) { "audio arrived for a take that is already finishing" }
        }
    }

    suspend fun finish(take: TakeId, nextChunk: suspend () -> FloatArray?): String {
        val reading = synchronized(takes) { takes[take] }
        return readThrough(if (reading == null) emptyMap() else reading.readEarly(), nextChunk)
    }

    suspend fun readAll(nextChunk: suspend () -> FloatArray?): String = readThrough(emptyMap(), nextChunk)

    fun forget(take: TakeId) {
        val reading = synchronized(takes) { takes.remove(take) } ?: return
        reading.queue.close()
        reading.reader.cancel()
    }

    private suspend fun readThrough(early: Map<IntRange, String>, nextChunk: suspend () -> FloatArray?): String {
        val stream = PieceStream()
        val texts = mutableListOf<String>()
        suspend fun read(pieces: List<PieceStream.Piece>) {
            pieces.forEach { texts += early[it.range] ?: readPiece(it.samples) }
        }
        var chunk = nextChunk()
        while (chunk != null) {
            read(stream.append(chunk))
            chunk = nextChunk()
        }
        read(stream.finish())
        return joinPieces(texts)
    }
}
