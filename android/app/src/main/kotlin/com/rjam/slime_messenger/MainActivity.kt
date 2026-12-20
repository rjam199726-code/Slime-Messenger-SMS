package com.rjam.slime_messenger

import android.app.role.RoleManager
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.provider.ContactsContract
import android.provider.Telephony
import android.telephony.SmsManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "com.rjam.slime_messenger/sms"
    private var pendingRoleResult: MethodChannel.Result? = null
    private var pendingContactsResult: MethodChannel.Result? = null
    private val roleRequest = 7301

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "isDefaultSmsApp" -> result.success(isDefaultSms())
                "requestDefaultSmsRole" -> requestSmsRole(result)
                "requestContactsPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val missing = mutableListOf<String>()
                        if (checkSelfPermission(android.Manifest.permission.READ_CONTACTS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                            missing.add(android.Manifest.permission.READ_CONTACTS)
                        }
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                            missing.add(android.Manifest.permission.POST_NOTIFICATIONS)
                        }
                        if (missing.isNotEmpty()) {
                            pendingContactsResult = result
                            requestPermissions(missing.toTypedArray(), 7302)
                            return@setMethodCallHandler
                        }
                    }
                    result.success(null)
                }
                "getThreads" -> {
                    if (!isDefaultSms()) { result.error("NOT_DEFAULT", "Set Slime Messenger as the default SMS app first.", null); return@setMethodCallHandler }
                    result.success(readThreads())
                }
                "getMessages" -> {
                    if (!isDefaultSms()) { result.error("NOT_DEFAULT", "Set Slime Messenger as the default SMS app first.", null); return@setMethodCallHandler }
                    result.success(readMessages(call.argument<Int>("threadId") ?: -1))
                }
                "sendSms" -> {
                    if (!isDefaultSms()) { result.error("NOT_DEFAULT", "Set Slime Messenger as the default SMS app first.", null); return@setMethodCallHandler }
                    try {
                        val address = call.argument<String>("address")?.trim().orEmpty()
                        val body = call.argument<String>("body").orEmpty()
                        require(address.isNotEmpty()) { "Missing phone number" }
                        require(body.isNotEmpty()) { "Message is empty" }
                        val threadId = findOrCreateThreadId(address)
                        val values = android.content.ContentValues().apply {
                            put(Telephony.Sms.ADDRESS, address)
                            put(Telephony.Sms.BODY, body)
                            put(Telephony.Sms.DATE, System.currentTimeMillis())
                            put(Telephony.Sms.READ, 1)
                            put(Telephony.Sms.SEEN, 1)
                            put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_QUEUED)
                            put(Telephony.Sms.STATUS, Telephony.Sms.STATUS_PENDING)
                            if (threadId != null) put(Telephony.Sms.THREAD_ID, threadId)
                        }
                        val messageUri = contentResolver.insert(Telephony.Sms.Sent.CONTENT_URI, values)
                            ?: throw IllegalStateException("Android could not save the outgoing message.")
                        val manager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) getSystemService(SmsManager::class.java) else SmsManager.getDefault()
                        val parts = manager.divideMessage(body)
                        val callbacks = ArrayList<android.app.PendingIntent>()
                        parts.indices.forEach { index ->
                            val callback = Intent(this, SmsSentReceiver::class.java)
                                .setAction("com.rjam.slime_messenger.SMS_SENT")
                                .putExtra("message_uri", messageUri.toString())
                                .putExtra("part_index", index)
                            callbacks.add(android.app.PendingIntent.getBroadcast(
                                this, (messageUri.toString() + index).hashCode(), callback,
                                android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
                            ))
                        }
                        try {
                            if (parts.size > 1) manager.sendMultipartTextMessage(address, null, parts, callbacks, null)
                            else manager.sendTextMessage(address, null, body, callbacks.first(), null)
                            result.success(null)
                        } catch (e: Exception) {
                            contentResolver.update(messageUri, android.content.ContentValues().apply {
                                put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_FAILED)
                                put(Telephony.Sms.STATUS, Telephony.Sms.STATUS_FAILED)
                            }, null, null)
                            throw e
                        }
                    } catch (e: Exception) { result.error("SEND_FAILED", e.message, null) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun findOrCreateThreadId(address: String): Long? {
        val uri = Uri.parse("content://mms-sms/threadID").buildUpon()
            .appendQueryParameter("recipient", address).build()
        return contentResolver.query(uri, arrayOf("_id"), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) cursor.getLong(0) else null
        }
    }

    /**
     * On Android 10+, RoleManager is the authoritative source for whether
     * this package currently holds ROLE_SMS. Keep the legacy package check
     * only for older Android versions.
     */
    private fun isDefaultSms(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            roleManager?.isRoleHeld(RoleManager.ROLE_SMS) == true
        } else {
            Telephony.Sms.getDefaultSmsPackage(this) == packageName
        }
    }

    private fun requestSmsRole(result: MethodChannel.Result) {
        if (isDefaultSms()) { result.success(true); return }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            if (!roleManager.isRoleAvailable(RoleManager.ROLE_SMS)) { result.error("ROLE_UNAVAILABLE", "SMS role is unavailable on this device.", null); return }
            pendingRoleResult = result
            startActivityForResult(roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS), roleRequest)
        } else {
            val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
            intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
            pendingRoleResult = result
            startActivityForResult(intent, roleRequest)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7302) {
            pendingContactsResult?.success(null)
            pendingContactsResult = null
        }
    }

    @Deprecated("Activity result compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == roleRequest) {
            pendingRoleResult?.success(isDefaultSms())
            pendingRoleResult = null
        }
    }

    private fun readThreads(): List<Map<String, Any?>> {
        val output = mutableListOf<Map<String, Any?>>()
        val cursor = contentResolver.query(
            Uri.parse("content://mms-sms/conversations?simple=true"),
            arrayOf("_id", "recipient_ids", "snippet", "date"),
            null, null, "date DESC"
        ) ?: return output
        cursor.use {
            val idColumn = it.getColumnIndex("_id")
            val recipientsColumn = it.getColumnIndex("recipient_ids")
            val snippetColumn = it.getColumnIndex("snippet")
            val dateColumn = it.getColumnIndex("date")
            while (it.moveToNext()) {
                val threadId = it.getLong(idColumn).toInt()
                val recipientIds = if (recipientsColumn >= 0) it.getString(recipientsColumn).orEmpty() else ""
                // The provider may encode recipient IDs as comma- or
                // whitespace-separated values depending on Android version.
                val recipientIdList = recipientIds.trim()
                    .split(Regex("[,\\s]+"))
                    .filter { it.isNotBlank() }
                val addresses = recipientIdList.mapNotNull { id ->
                    resolveCanonicalAddress(id)?.trim()?.takeIf { it.isNotEmpty() }
                }.distinct().ifEmpty {
                    // Some providers omit recipient_ids in the simplified thread
                    // cursor. Recover the address from the newest SMS in this thread.
                    resolveThreadAddress(threadId)?.let { listOf(it) } ?: emptyList()
                }
                val address = addresses.joinToString(", ")
                val contactName = addresses.mapNotNull { resolveContactName(it) }
                    .distinct().joinToString(", ").ifBlank { address }
                output.add(mapOf(
                    "threadId" to threadId,
                    "address" to address.ifBlank { "Unknown recipient" },
                    "displayName" to contactName.ifBlank { "Unknown recipient" },
                    "snippet" to if (snippetColumn >= 0) it.getString(snippetColumn).orEmpty() else "",
                    "date" to if (dateColumn >= 0) it.getLong(dateColumn) else 0L,
                    "unread" to countUnread(threadId)
                ))
            }
        }
        return output
    }

    private fun countUnread(threadId: Int): Int {
        return try {
            contentResolver.query(
                Telephony.Sms.Inbox.CONTENT_URI,
                arrayOf(Telephony.Sms._ID),
                "thread_id=? AND read=0",
                arrayOf(threadId.toString()),
                null
            )?.use { it.count } ?: 0
        } catch (_: Exception) { 0 }
    }

    private fun resolveThreadAddress(threadId: Int): String? {
        return try {
            contentResolver.query(
                Telephony.Sms.CONTENT_URI,
                arrayOf(Telephony.Sms.ADDRESS),
                "thread_id=? AND address IS NOT NULL",
                arrayOf(threadId.toString()),
                "date DESC"
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0)?.trim()?.takeIf { it.isNotEmpty() } else null
            }
        } catch (_: Exception) { null }
    }

    private fun resolveContactName(address: String): String? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            checkSelfPermission(android.Manifest.permission.READ_CONTACTS) != android.content.pm.PackageManager.PERMISSION_GRANTED) return null
        return try {
            val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(address))
            contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
        } catch (_: Exception) { null }
    }

    private fun resolveCanonicalAddress(id: String): String? {
        return try {
            val cursor = contentResolver.query(
                Uri.parse("content://mms-sms/canonical-addresses/$id"),
                arrayOf("address"), null, null, null
            ) ?: return null
            cursor.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (_: Exception) { null }
    }

    private fun readMessages(threadId: Int): List<Map<String, Any?>> {
        val output = mutableListOf<Map<String, Any?>>()
        val cursor = contentResolver.query(
            Uri.parse("content://sms"),
            arrayOf("_id", "body", "date", "type", "thread_id"),
            "thread_id=?", arrayOf(threadId.toString()), "date ASC"
        ) ?: return output
        cursor.use {
            val bodyColumn = it.getColumnIndex("body")
            val dateColumn = it.getColumnIndex("date")
            val typeColumn = it.getColumnIndex("type")
            while (it.moveToNext()) output.add(mapOf(
                "body" to if (bodyColumn >= 0) it.getString(bodyColumn).orEmpty() else "",
                "date" to if (dateColumn >= 0) it.getLong(dateColumn) else 0L,
                "type" to if (typeColumn >= 0) it.getInt(typeColumn) else 0
            ))
        }
        return output
    }
}
