package com.example.perkify

import android.app.Service
import android.content.Intent
import android.os.IBinder
import android.telephony.TelephonyManager

/**
 * Required service for default SMS app registration.
 * Handles "respond via message" quick reply from incoming call notifications.
 */
class HeadlessSmsSendService : Service() {
    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Handle respond-via-message if needed in the future
        stopSelf(startId)
        return START_NOT_STICKY
    }
}
