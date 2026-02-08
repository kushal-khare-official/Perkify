package com.example.perkify

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/**
 * Receives incoming SMS messages when Perkify is the default SMS app.
 * Extracts sender and body, then forwards to Flutter via a shared event mechanism.
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Telephony.Sms.Intents.SMS_DELIVER_ACTION) {
            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            for (smsMessage in messages) {
                val sender = smsMessage.displayOriginatingAddress ?: ""
                val body = smsMessage.messageBody ?: ""
                val timestamp = smsMessage.timestampMillis

                // Store in shared preferences so Flutter can pick it up,
                // or send via a broadcast to the running Flutter engine.
                SmsStore.addMessage(context, sender, body, timestamp)
            }
        }
    }
}
