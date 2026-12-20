package com.rjam.slime_messenger

import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Telephony

/**
 * Persists SMS_DELIVER messages for the default SMS application.
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_DELIVER_ACTION) return

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (messages.isEmpty()) return

        val address = messages.firstOrNull()?.originatingAddress ?: return
        val body = messages.joinToString(separator = "") { it.messageBody.orEmpty() }
        val timestamp = messages.minOfOrNull { it.timestampMillis } ?: System.currentTimeMillis()
        if (body.isBlank()) return

        try {
            val threadId = findOrCreateThreadId(context, address)
            val values = ContentValues().apply {
                put(Telephony.Sms.ADDRESS, address)
                put(Telephony.Sms.BODY, body)
                put(Telephony.Sms.DATE, timestamp)
                put(Telephony.Sms.READ, 0)
                put(Telephony.Sms.SEEN, 0)
                put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_INBOX)
                if (threadId != null) put(Telephony.Sms.THREAD_ID, threadId)
            }
            context.contentResolver.insert(Telephony.Sms.Inbox.CONTENT_URI, values)
        } catch (_: SecurityException) {
            // The OS only grants SMS provider access to the selected default SMS app.
        } catch (_: Exception) {
            // Never crash the broadcast delivery path on a provider error.
        }
    }

    /**
     * Uses the public SMS provider threadID endpoint instead of the
     * unavailable Telephony.Sms.getOrCreateThreadId API.
     */
    private fun findOrCreateThreadId(context: Context, address: String): Long? {
        val uri = Uri.parse("content://mms-sms/threadID")
            .buildUpon()
            .appendQueryParameter("recipient", address)
            .build()
        return context.contentResolver.query(uri, arrayOf("_id"), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) else null
        }
    }
}
