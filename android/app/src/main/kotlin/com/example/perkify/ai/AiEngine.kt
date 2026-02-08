package com.example.perkify.ai

/**
 * Abstract interface for on-device AI text generation engines.
 */
interface AiEngine {
    /** Check if this engine is available on the current device. */
    suspend fun isAvailable(): Boolean

    /** Initialize the engine and load the model. */
    suspend fun initialize()

    /** Generate text from a prompt. */
    suspend fun generateText(prompt: String): String

    /** Release resources. */
    fun release()
}
