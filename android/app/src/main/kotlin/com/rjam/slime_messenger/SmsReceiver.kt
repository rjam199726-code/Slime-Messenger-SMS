package com.rjam.slime_messenger

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_DELIVER_ACTION) return
        // The system delivers the SMS to the default SMS app. The platform provider stores
        // the message; the Flutter inbox reads it from the SMS provider on refresh.
    }
}
