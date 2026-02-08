package com.example.perkify.ai

import android.content.Context
import android.util.Log
import com.google.mediapipe.tasks.genai.llminference.LlmInference
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/**
 * MediaPipe LLM Inference engine using Gemma 2B.
 * Works on any Android 14+ device with sufficient RAM (~4GB+).
 * Model is downloaded separately post-install.
 */
class MediaPipeEngine(private val context: Context) : AiEngine {
    companion object {
        private const val TAG = "MediaPipeEngine"
        private const val MODEL_FILENAME = "gemma-2b-it-gpu-int4.bin"
    }

    private var inference: LlmInference? = null

    override suspend fun isAvailable(): Boolean = withContext(Dispatchers.IO) {
        val modelFile = File(context.filesDir, "models/$MODEL_FILENAME")
        modelFile.exists()
    }

    override suspend fun initialize() {
        withContext(Dispatchers.IO) {
            val modelPath = File(context.filesDir, "models/$MODEL_FILENAME").absolutePath

            val options = LlmInference.LlmInferenceOptions.builder()
                .setModelPath(modelPath)
                .setMaxTokens(1024)
                .setMaxTopK(16)
                .build()

            inference = LlmInference.createFromOptions(context, options)
            Log.i(TAG, "MediaPipe Gemma model initialized")
        }
    }

    override suspend fun generateText(prompt: String): String = withContext(Dispatchers.IO) {
        val engine = inference ?: throw IllegalStateException("Model not initialized")
        val response = engine.generateResponse(prompt)
        Log.d(TAG, "Generated ${response.length} chars")
        response
    }

    override fun release() {
        inference?.close()
        inference = null
    }
}
