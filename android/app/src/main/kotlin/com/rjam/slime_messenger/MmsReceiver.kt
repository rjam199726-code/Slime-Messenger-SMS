package com.rjam.slime_messenger

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class MmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // MMS delivery plumbing is registered; parsing/downloading MMS parts is a later milestone.
    }
}
