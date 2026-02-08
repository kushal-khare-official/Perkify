package com.example.perkify

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * BroadcastReceiver for SMS delivery reports.
 * Updates SharedPreferences with the delivery result so Flutter can pick it up.
 */
class SmsDeliveryReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val messageId = intent.getIntExtra("message_id", -1)
        if (messageId == -1) return

        val status = when (resultCode) {
            Activity.RESULT_OK -> 3 // DeliveryStatus.delivered
            else -> 4 // DeliveryStatus.failed
        }

        // Store the delivery result so Flutter can query it
        val prefs = context.getSharedPreferences("sms_delivery", Context.MODE_PRIVATE)
        prefs.edit().putInt("delivery_$messageId", status).apply()

        android.util.Log.d("Perkify", "Delivery report for message $messageId: status=$status")
    }
}
