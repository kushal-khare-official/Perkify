package com.example.perkify.ai

import android.util.Log
import org.json.JSONObject

/**
 * Parses AI-generated responses into structured JSON.
 * Handles malformed responses, JSON extraction from markdown blocks,
 * and validation of required fields.
 */
object SmsResponseParser {
    private const val TAG = "SmsResponseParser"

    /**
     * Parse the raw AI response into a validated JSON object.
     * Falls back gracefully if the response is malformed.
     */
    fun parse(rawResponse: String, sender: String, body: String): JSONObject {
        val result = JSONObject()

        try {
            // Extract JSON from the response (handle markdown code blocks)
            val jsonStr = extractJson(rawResponse)
            val parsed = JSONObject(jsonStr)

            // Validate and copy classification
            val classification = parsed.optString("classification", "personal")
            result.put("classification", validateClassification(classification))

            val hasDeal = parsed.optBoolean("hasDeal", false)
            result.put("hasDeal", hasDeal)

            // Extract deal data if present
            if (hasDeal && !parsed.isNull("deal")) {
                val dealObj = parsed.getJSONObject("deal")
                val deal = JSONObject()

                deal.put("brand", dealObj.optString("brand", extractBrandFallback(sender)))
                deal.put("couponCode", dealObj.opt("couponCode") ?: JSONObject.NULL)
                deal.put("discountPercent", dealObj.opt("discountPercent") ?: JSONObject.NULL)
                deal.put("discountAmount", dealObj.opt("discountAmount") ?: JSONObject.NULL)
                deal.put("description", dealObj.optString("description", null))
                deal.put("expiryDate", dealObj.opt("expiryDate") ?: JSONObject.NULL)
                deal.put("category", validateCategory(dealObj.optString("category", "other")))
                deal.put("qualityScore", dealObj.optInt("qualityScore", 50).coerceIn(0, 100))

                result.put("deal", deal)
            } else {
                result.put("deal", JSONObject.NULL)
            }

            result.put("engine", "ai")

        } catch (e: Exception) {
            Log.w(TAG, "Failed to parse AI response: ${e.message}")
            // Return a minimal fallback
            result.put("classification", "personal")
            result.put("hasDeal", false)
            result.put("deal", JSONObject.NULL)
            result.put("engine", "fallback")
        }

        return result
    }

    /**
     * Extract JSON from a response that may include markdown code blocks.
     */
    private fun extractJson(raw: String): String {
        val trimmed = raw.trim()

        // Direct JSON
        if (trimmed.startsWith("{")) return trimmed

        // JSON in markdown code block: ```json ... ``` or ``` ... ```
        val codeBlockPattern = Regex("""```(?:json)?\s*\n?(.*?)\n?\s*```""", RegexOption.DOT_MATCHES_ALL)
        val match = codeBlockPattern.find(trimmed)
        if (match != null) {
            return match.groupValues[1].trim()
        }

        // Try to find the first { and last }
        val start = trimmed.indexOf('{')
        val end = trimmed.lastIndexOf('}')
        if (start >= 0 && end > start) {
            return trimmed.substring(start, end + 1)
        }

        throw IllegalArgumentException("No JSON found in response")
    }

    private fun validateClassification(value: String): String {
        return when (value.lowercase().trim()) {
            "personal" -> "personal"
            "promotional" -> "promotional"
            "transactional" -> "transactional"
            "deal" -> "deal"
            else -> "personal"
        }
    }

    private fun validateCategory(value: String): String {
        val valid = setOf(
            "shopping", "food", "travel", "entertainment",
            "health", "finance", "electronics", "other"
        )
        val lower = value.lowercase().trim()
        return if (lower in valid) lower else "other"
    }

    /**
     * Fallback brand extraction from sender ID.
     * Used when AI doesn't return a brand name.
     */
    private fun extractBrandFallback(sender: String): String {
        val cleaned = sender.replace(Regex("^[A-Z]{2}-", RegexOption.IGNORE_CASE), "")

        val brandMap = mapOf(
            "AMAZON" to "Amazon", "FLIPKRT" to "Flipkart", "MYNTRA" to "Myntra",
            "SWIGGY" to "Swiggy", "ZOMATO" to "Zomato", "MAKEMYT" to "MakeMyTrip",
            "GOIBIBO" to "Goibibo", "PAYTM" to "Paytm", "PHONEPE" to "PhonePe",
            "NYKAA" to "Nykaa", "AJIO" to "Ajio", "MEESHO" to "Meesho",
            "CRED" to "CRED", "BIGBSKT" to "BigBasket", "NETFLIX" to "Netflix",
            "UBER" to "Uber", "OLA" to "Ola"
        )

        val upper = cleaned.uppercase()
        for ((key, value) in brandMap) {
            if (upper.contains(key)) return value
        }

        return if (cleaned.isNotEmpty()) cleaned else "Unknown"
    }
}
