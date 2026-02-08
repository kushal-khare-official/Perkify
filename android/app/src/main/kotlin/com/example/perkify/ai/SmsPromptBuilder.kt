package com.example.perkify.ai

/**
 * Builds structured prompts for on-device AI inference.
 * The prompt instructs the model to return a strict JSON response with
 * SMS classification, deal extraction, and quality scoring.
 */
object SmsPromptBuilder {

    /**
     * Build a complete prompt for processing a single SMS.
     * Uses a single inference call that returns classification + extraction + ranking.
     */
    fun buildPrompt(sender: String, body: String): String {
        return """
You are an SMS analysis agent. Analyze the following SMS message and return ONLY a valid JSON object. Do not include any explanation or markdown.

SMS:
From: $sender
Body: $body

Return a JSON object with these exact fields:

{
  "classification": "<one of: personal, promotional, transactional, deal>",
  "hasDeal": <true if the message contains an actionable coupon/offer/discount, false otherwise>,
  "deal": {
    "brand": "<the company/brand name, e.g. Amazon, Swiggy, Myntra>",
    "couponCode": "<extracted coupon/promo code, or null if none>",
    "discountPercent": <percentage discount as a number, or null>,
    "discountAmount": <flat discount in Rupees as a number, or null>,
    "description": "<one-line summary of the deal, max 80 chars>",
    "expiryDate": "<expiry date in ISO 8601 format YYYY-MM-DD, or null if unknown>",
    "category": "<one of: shopping, food, travel, entertainment, health, finance, electronics, other>",
    "qualityScore": <integer 0-100 rating the deal quality based on: discount value (higher=better), brand recognition (known brands score higher), deal uniqueness (unusual/rare offers score higher), clarity (clear terms score higher)>
  }
}

Rules:
- "classification" must be exactly one of: personal, promotional, transactional, deal
- "personal" = messages from real people (friends, family, colleagues)
- "transactional" = OTPs, bank alerts, delivery updates, booking confirmations
- "promotional" = marketing messages without actionable coupons/codes
- "deal" = messages with specific discounts, coupon codes, or cashback offers
- If "hasDeal" is false, set "deal" to null
- For "qualityScore": 80-100 = exceptional deal, 60-79 = good deal, 40-59 = average, 0-39 = low value
- Extract the brand from the sender ID (e.g., "AD-AMAZON" -> "Amazon", "VM-FLIPKRT" -> "Flipkart")
- Expiry dates: extract from "valid till", "expires on", "last date" patterns; if "today only", use today's date
- If no percentage or flat discount is mentioned, set both to null
- Return ONLY the JSON object, no other text
""".trimIndent()
    }
}
