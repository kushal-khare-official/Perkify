package com.example.perkify

import android.Manifest
import android.app.PendingIntent
import android.app.role.RoleManager
import android.content.ContentResolver
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.provider.ContactsContract
import android.provider.Telephony
import android.telephony.SmsManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.example.perkify.ai.AiEngineManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.perkify/sms"
    private val AI_CHANNEL = "com.perkify/ai"
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private lateinit var aiEngine: AiEngineManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        aiEngine = AiEngineManager(this)

        // SMS Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestDefaultSms" -> {
                    requestDefaultSmsApp()
                    result.success(true)
                }
                "isDefaultSms" -> {
                    result.success(isDefaultSmsApp())
                }
                "getExistingSms" -> {
                    val limit = call.argument<Int>("limit") ?: 200
                    val sinceTimestamp = call.argument<Number>("sinceTimestamp")?.toLong() ?: 0L
                    result.success(readExistingSms(limit, sinceTimestamp))
                }
                "getPendingMessages" -> {
                    val messages = SmsStore.getPendingMessages(this)
                    SmsStore.clearPendingMessages(this)
                    result.success(messages)
                }
                "resolveContactNames" -> {
                    try {
                        @Suppress("UNCHECKED_CAST")
                        val numbers = call.argument<List<String>>("numbers") ?: emptyList()
                        result.success(resolveContactNames(numbers))
                    } catch (e: Exception) {
                        android.util.Log.e("Perkify", "resolveContactNames failed", e)
                        result.success("{}")
                    }
                }
                "requestAppPermissions" -> {
                    requestAppPermissions()
                    result.success(true)
                }
                "hasContactsPermission" -> {
                    val granted = ContextCompat.checkSelfPermission(
                        this, Manifest.permission.READ_CONTACTS
                    ) == PackageManager.PERMISSION_GRANTED
                    result.success(granted)
                }
                "sendSms" -> {
                    val address = call.argument<String>("address") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val messageId = call.argument<Int>("messageId") ?: 0
                    try {
                        sendSms(address, body, messageId)
                        result.success(true)
                    } catch (e: Exception) {
                        android.util.Log.e("Perkify", "sendSms failed", e)
                        result.error("SEND_SMS_ERROR", e.message, null)
                    }
                }
                "getContacts" -> {
                    try {
                        result.success(getContacts())
                    } catch (e: Exception) {
                        android.util.Log.e("Perkify", "getContacts failed", e)
                        result.success("[]")
                    }
                }
                "getDeliveryStatus" -> {
                    val messageId = call.argument<Int>("messageId") ?: -1
                    val prefs = getSharedPreferences("sms_delivery", MODE_PRIVATE)
                    val status = prefs.getInt("delivery_$messageId", -1)
                    result.success(status)
                }
                else -> result.notImplemented()
            }
        }

        // AI Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AI_CHANNEL).setMethodCallHandler { call, channelResult ->
            when (call.method) {
                "initializeAi" -> {
                    scope.launch {
                        try {
                            val engineName = aiEngine.initialize()
                            channelResult.success(engineName)
                        } catch (e: Exception) {
                            channelResult.error("AI_INIT_ERROR", e.message, null)
                        }
                    }
                }
                "processSms" -> {
                    val sender = call.argument<String>("sender") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    scope.launch {
                        try {
                            val response = aiEngine.processSms(sender, body)
                            channelResult.success(response)
                        } catch (e: Exception) {
                            channelResult.error("AI_PROCESS_ERROR", e.message, null)
                        }
                    }
                }
                "isAiReady" -> {
                    channelResult.success(aiEngine.isReady())
                }
                "getActiveEngine" -> {
                    channelResult.success(aiEngine.getActiveEngineName())
                }
                else -> channelResult.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        aiEngine.release()
        super.onDestroy()
    }

    private fun isDefaultSmsApp(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            val isHeld = roleManager.isRoleHeld(RoleManager.ROLE_SMS)
            android.util.Log.d("Perkify", "isDefaultSmsApp (RoleManager): $isHeld")
            return isHeld
        }
        val defaultPkg = Telephony.Sms.getDefaultSmsPackage(this)
        val isDefault = defaultPkg == packageName
        android.util.Log.d("Perkify", "isDefaultSmsApp (Telephony): $isDefault")
        return isDefault
    }

    private fun requestDefaultSmsApp() {
        android.util.Log.d("Perkify", "requestDefaultSmsApp called, SDK=${Build.VERSION.SDK_INT}")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            val isAvailable = roleManager.isRoleAvailable(RoleManager.ROLE_SMS)
            val isHeld = roleManager.isRoleHeld(RoleManager.ROLE_SMS)
            android.util.Log.d("Perkify", "RoleManager: available=$isAvailable, held=$isHeld")
            if (isAvailable) {
                if (!isHeld) {
                    val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS)
                    startActivityForResult(intent, 1001)
                } else {
                    android.util.Log.d("Perkify", "Role held but trying Telephony approach")
                    try {
                        val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
                        intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
                        startActivity(intent)
                    } catch (e: Exception) {
                        android.util.Log.e("Perkify", "Fallback intent failed", e)
                    }
                }
            }
        } else {
            val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
            intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
            startActivity(intent)
        }
    }

    private fun readExistingSms(limit: Int, sinceTimestamp: Long = 0L): String {
        val array = JSONArray()
        val resolver: ContentResolver = contentResolver
        val selection = if (sinceTimestamp > 0) "${Telephony.Sms.DATE} > ?" else null
        val selectionArgs = if (sinceTimestamp > 0) arrayOf(sinceTimestamp.toString()) else null
        val cursor: Cursor? = resolver.query(
            Telephony.Sms.CONTENT_URI,
            arrayOf(
                Telephony.Sms._ID,
                Telephony.Sms.ADDRESS,
                Telephony.Sms.BODY,
                Telephony.Sms.DATE,
                Telephony.Sms.READ,
                Telephony.Sms.TYPE
            ),
            selection,
            selectionArgs,
            "${Telephony.Sms.DATE} DESC LIMIT $limit"
        )

        cursor?.use {
            while (it.moveToNext()) {
                val msg = JSONObject().apply {
                    put("id", it.getLong(0))
                    put("sender", it.getString(1) ?: "")
                    put("body", it.getString(2) ?: "")
                    put("timestamp", it.getLong(3))
                    put("isRead", it.getInt(4) == 1)
                    put("type", it.getInt(5))
                }
                array.put(msg)
            }
        }

        return array.toString()
    }

    private fun resolveContactNames(numbers: List<String>): String {
        val result = JSONObject()
        val resolver: ContentResolver = contentResolver

        for (number in numbers) {
            try {
                val lookupUri = Uri.withAppendedPath(
                    ContactsContract.PhoneLookup.CONTENT_FILTER_URI,
                    Uri.encode(number)
                )
                val cursor: Cursor? = resolver.query(
                    lookupUri,
                    arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME),
                    null,
                    null,
                    null
                )
                cursor?.use {
                    if (it.moveToFirst()) {
                        val name = it.getString(0)
                        if (!name.isNullOrBlank()) {
                            result.put(number, name)
                        }
                    }
                }
            } catch (e: Exception) {
                android.util.Log.w("Perkify", "Contact lookup failed for $number", e)
            }
        }

        return result.toString()
    }

    private fun sendSms(address: String, body: String, messageId: Int) {
        val smsManager = SmsManager.getDefault()

        val sentIntent = PendingIntent.getBroadcast(
            this, messageId,
            Intent("SMS_SENT").putExtra("message_id", messageId),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val deliveryIntent = PendingIntent.getBroadcast(
            this, messageId + 10000,
            Intent(this, SmsDeliveryReceiver::class.java).putExtra("message_id", messageId),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Split long messages
        val parts = smsManager.divideMessage(body)
        if (parts.size == 1) {
            smsManager.sendTextMessage(address, null, body, sentIntent, deliveryIntent)
        } else {
            val sentIntents = ArrayList<PendingIntent>(parts.size)
            val deliveryIntents = ArrayList<PendingIntent>(parts.size)
            for (i in parts.indices) {
                sentIntents.add(sentIntent)
                deliveryIntents.add(deliveryIntent)
            }
            smsManager.sendMultipartTextMessage(address, null, parts, sentIntents, deliveryIntents)
        }

        // Write to the system SMS database so other apps can see the sent message
        try {
            val values = ContentValues().apply {
                put(Telephony.Sms.ADDRESS, address)
                put(Telephony.Sms.BODY, body)
                put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_SENT)
                put(Telephony.Sms.DATE, System.currentTimeMillis())
                put(Telephony.Sms.READ, 1)
            }
            contentResolver.insert(Telephony.Sms.CONTENT_URI, values)
        } catch (e: Exception) {
            android.util.Log.w("Perkify", "Failed to write sent SMS to system DB", e)
        }

        android.util.Log.d("Perkify", "SMS sent to $address (messageId=$messageId)")
    }

    private fun getContacts(): String {
        val array = JSONArray()
        val resolver: ContentResolver = contentResolver

        val cursor: Cursor? = resolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER,
                ContactsContract.CommonDataKinds.Phone.PHOTO_THUMBNAIL_URI,
                ContactsContract.CommonDataKinds.Phone.CONTACT_ID,
            ),
            null, null,
            ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " ASC"
        )

        val seenIds = mutableSetOf<Long>()
        cursor?.use {
            while (it.moveToNext()) {
                val contactId = it.getLong(3)
                // Deduplicate by contact ID (a contact may have multiple numbers)
                if (seenIds.contains(contactId)) continue
                seenIds.add(contactId)

                val contact = JSONObject().apply {
                    put("name", it.getString(0) ?: "")
                    put("number", it.getString(1) ?: "")
                    put("photoUri", it.getString(2) ?: "")
                    put("contactId", contactId)
                }
                array.put(contact)
            }
        }

        return array.toString()
    }

    private fun requestAppPermissions() {
        val needed = mutableListOf<String>()

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CONTACTS)
            != PackageManager.PERMISSION_GRANTED) {
            needed.add(Manifest.permission.READ_CONTACTS)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED) {
                needed.add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }

        if (needed.isNotEmpty()) {
            android.util.Log.d("Perkify", "Requesting permissions: $needed")
            ActivityCompat.requestPermissions(this, needed.toTypedArray(), 2001)
        } else {
            android.util.Log.d("Perkify", "All permissions already granted")
        }
    }
}
