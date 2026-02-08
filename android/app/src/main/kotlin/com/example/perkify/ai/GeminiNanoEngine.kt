package com.example.perkify.ai

import android.content.Context
import android.util.Log
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.prompt.GenerateContentRequest
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.GenerativeModel
import com.google.mlkit.genai.prompt.TextPart
import com.google.mlkit.genai.prompt.generateContentRequest
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.collect
import kotlinx.coroutines.withContext

/**
 * Gemini Nano engine via ML Kit Prompt API.
 * Available on Pixel 8+, Samsung S24+, and other flagships with AICore.
 */
class GeminiNanoEngine(private val context: Context) : AiEngine {
    companion object {
        private const val TAG = "GeminiNanoEngine"
    }

    private var model: GenerativeModel? = null

    override suspend fun isAvailable(): Boolean = withContext(Dispatchers.IO) {
        try {
            val generativeModel = Generation.getClient()
            val status = generativeModel.checkStatus()
            val available = status == FeatureStatus.AVAILABLE || status == FeatureStatus.DOWNLOADABLE
            Log.d(TAG, "Gemini Nano status: $status, available: $available")
            generativeModel.close()
            available
        } catch (e: Exception) {
            Log.d(TAG, "Gemini Nano not available: ${e.message}")
            false
        }
    }

    override suspend fun initialize() {
        withContext(Dispatchers.IO) {
            val generativeModel = Generation.getClient()
            val status = generativeModel.checkStatus()

            when (status) {
                FeatureStatus.DOWNLOADABLE -> {
                    Log.i(TAG, "Downloading Gemini Nano model...")
                    generativeModel.download().collect { downloadStatus ->
                        when (downloadStatus) {
                            is DownloadStatus.DownloadStarted ->
                                Log.d(TAG, "Download started")
                            is DownloadStatus.DownloadProgress ->
                                Log.d(TAG, "Downloaded ${downloadStatus.totalBytesDownloaded} bytes")
                            DownloadStatus.DownloadCompleted ->
                                Log.i(TAG, "Download complete")
                            is DownloadStatus.DownloadFailed ->
                                throw downloadStatus.e
                        }
                    }
                }
                FeatureStatus.AVAILABLE -> {
                    Log.i(TAG, "Gemini Nano model already available")
                }
                else -> {
                    throw IllegalStateException("Gemini Nano not available (status=$status)")
                }
            }

            model = generativeModel
            // Warm up the model for faster first inference
            generativeModel.warmup()
            Log.i(TAG, "Gemini Nano model initialized and warmed up")
        }
    }

    override suspend fun generateText(prompt: String): String = withContext(Dispatchers.IO) {
        val generativeModel = model ?: throw IllegalStateException("Model not initialized")

        val request = generateContentRequest(TextPart(prompt)) {
            temperature = 0.2f
            topK = 16
            maxOutputTokens = 1024
        }

        val response = generativeModel.generateContent(request)
        val text = response.candidates.firstOrNull()?.text ?: ""

        Log.d(TAG, "Generated ${text.length} chars")
        text
    }

    override fun release() {
        model?.close()
        model = null
    }
}
