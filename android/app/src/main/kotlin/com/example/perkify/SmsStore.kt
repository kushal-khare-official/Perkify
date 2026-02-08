package com.example.perkify

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Simple shared-preferences-based store for SMS messages received by the BroadcastReceiver.
 * Flutter polls this store via MethodChannel and clears it after reading.
 */
object SmsStore {
    private const val PREFS_NAME = "perkify_sms_store"
    private const val KEY_MESSAGES = "pending_messages"

    fun addMessage(context: Context, sender: String, body: String, timestamp: Long) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existing = prefs.getString(KEY_MESSAGES, "[]") ?: "[]"
        val array = JSONArray(existing)

        val msg = JSONObject().apply {
            put("sender", sender)
            put("body", body)
            put("timestamp", timestamp)
        }
        array.put(msg)

        prefs.edit().putString(KEY_MESSAGES, array.toString()).apply()
    }

    fun getPendingMessages(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString(KEY_MESSAGES, "[]") ?: "[]"
    }

    fun clearPendingMessages(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(KEY_MESSAGES, "[]").apply()
    }
}
