package com.rjam.slime_messenger

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/**
 * Updates the outgoing SMS row after the radio/network accepts or rejects a send.
 * A failed multipart segment keeps the entire message marked as failed.
 */
class SmsSentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != "com.rjam.slime_messenger.SMS_SENT") return
        val rawUri = intent.getStringExtra("message_uri") ?: return
        val uri = android.net.Uri.parse(rawUri)
        val values = ContentValues()
        if (resultCode == Activity.RESULT_OK) {
            val existingType = context.contentResolver.query(
                uri, arrayOf(Telephony.Sms.TYPE), null, null, null
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getInt(0) else null
            }
            if (existingType == Telephony.Sms.MESSAGE_TYPE_FAILED) return
            values.put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_SENT)
            values.put(Telephony.Sms.STATUS, Telephony.Sms.STATUS_COMPLETE)
        } else {
            values.put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_FAILED)
            values.put(Telephony.Sms.STATUS, Telephony.Sms.STATUS_FAILED)
        }
        context.contentResolver.update(uri, values, null, null)
    }
}
