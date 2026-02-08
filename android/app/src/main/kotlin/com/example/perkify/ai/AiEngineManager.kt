package com.example.perkify.ai

import android.content.Context
import android.util.Log
import kotlinx.coroutines.*
import org.json.JSONObject

/**
 * Manages on-device AI inference for SMS classification and deal extraction.
 *
 * Strategy: Gemini Nano (primary) -> MediaPipe Gemma (fallback).
 * Both are fully offline.
 */
class AiEngineManager(private val context: Context) {
    companion object {
        private const val TAG = "AiEngineManager"
    }

    private var geminiNanoEngine: GeminiNanoEngine? = null
    private var mediaPipeEngine: MediaPipeEngine? = null
    private var activeEngine: AiEngine? = null
    private var initialized = false

    /**
     * Initialize the best available AI engine.
     * Returns the name of the engine that was initialized.
     */
    suspend fun initialize(): String = withContext(Dispatchers.IO) {
        if (initialized) return@withContext getActiveEngineName()

        // Try Gemini Nano first (best quality, native on flagships)
        try {
            val gemini = GeminiNanoEngine(context)
            if (gemini.isAvailable()) {
                gemini.initialize()
                geminiNanoEngine = gemini
                activeEngine = gemini
                initialized = true
                Log.i(TAG, "Initialized Gemini Nano engine")
                return@withContext "gemini_nano"
            }
        } catch (e: Exception) {
            Log.w(TAG, "Gemini Nano not available: ${e.message}")
        }

        // Fallback to MediaPipe Gemma
        try {
            val mediaPipe = MediaPipeEngine(context)
            mediaPipe.initialize()
            mediaPipeEngine = mediaPipe
            activeEngine = mediaPipe
            initialized = true
            Log.i(TAG, "Initialized MediaPipe Gemma engine")
            return@withContext "mediapipe_gemma"
        } catch (e: Exception) {
            Log.w(TAG, "MediaPipe Gemma not available: ${e.message}")
        }

        Log.w(TAG, "No AI engine available, will use keyword fallback")
        initialized = true
        return@withContext "none"
    }

    /**
     * Process an SMS through the AI engine.
     * Returns a JSON string with classification and deal extraction results.
     */
    suspend fun processSms(sender: String, body: String): String = withContext(Dispatchers.IO) {
        val engine = activeEngine ?: return@withContext buildFallbackResponse()

        try {
            val prompt = SmsPromptBuilder.buildPrompt(sender, body)
            val rawResponse = engine.generateText(prompt)
            val parsed = SmsResponseParser.parse(rawResponse, sender, body)
            return@withContext parsed.toString()
        } catch (e: Exception) {
            Log.e(TAG, "AI inference failed: ${e.message}", e)
            return@withContext buildFallbackResponse()
        }
    }

    /**
     * Check if an AI engine is available and ready.
     */
    fun isReady(): Boolean = activeEngine != null

    fun getActiveEngineName(): String = when (activeEngine) {
        is GeminiNanoEngine -> "gemini_nano"
        is MediaPipeEngine -> "mediapipe_gemma"
        else -> "none"
    }

    fun release() {
        geminiNanoEngine?.release()
        mediaPipeEngine?.release()
        activeEngine = null
        initialized = false
    }

    private fun buildFallbackResponse(): String {
        return JSONObject().apply {
            put("engine", "none")
            put("classification", "unknown")
            put("hasDeal", false)
        }.toString()
    }
}
