package io.github.vocal.core

import kotlin.test.Test
import kotlin.test.assertEquals

class ModelManifestTest {
    @Test
    fun namedFilesAreTheManifestFiles() {
        assertEquals(
            listOf(ModelManifest.encoder, ModelManifest.decoder, ModelManifest.joiner, ModelManifest.tokens),
            ModelManifest.files,
        )
        assertEquals("encoder.int8.onnx", ModelManifest.encoder.name)
        assertEquals("decoder.int8.onnx", ModelManifest.decoder.name)
        assertEquals("joiner.int8.onnx", ModelManifest.joiner.name)
        assertEquals("tokens.txt", ModelManifest.tokens.name)
    }
}
