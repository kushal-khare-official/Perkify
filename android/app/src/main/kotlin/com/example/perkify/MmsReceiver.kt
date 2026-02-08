package com.example.perkify

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Receives incoming MMS messages when Perkify is the default SMS app.
 * MMS handling is required to be a default SMS app but we don't process MMS content.
 */
class MmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Required for default SMS app but we don't actively process MMS.
        // The system will still store the MMS in the telephony provider.
    }
}
