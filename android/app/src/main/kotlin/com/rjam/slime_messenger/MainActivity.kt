package com.rjam.slime_messenger

import android.app.role.RoleManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Telephony
import android.telephony.SmsManager
import android.database.Cursor
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "com.rjam.slime_messenger/sms"
    private var pendingRoleResult: MethodChannel.Result? = null
    private val roleRequest = 7301

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "isDefaultSmsApp" -> result.success(Telephony.Sms.getDefaultSmsPackage(this) == packageName)
                "requestDefaultSmsRole" -> requestSmsRole(result)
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
                        val address = call.argument<String>("address") ?: error("Missing phone number")
                        val body = call.argument<String>("body") ?: error("Missing message")
                        val manager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) getSystemService(SmsManager::class.java) else SmsManager.getDefault()
                        manager.sendTextMessage(address, null, body, null, null)
                        result.success(null)
                    } catch (e: Exception) { result.error("SEND_FAILED", e.message, null) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isDefaultSms() = Telephony.Sms.getDefaultSmsPackage(this) == packageName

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
        val cursor = contentResolver.query(Uri.parse("content://mms-sms/conversations?simple=true"), null, null, null, "date DESC") ?: return output
        cursor.use {
            while (it.moveToNext()) output.add(mapOf(
                "threadId" to it.getLong(it.getColumnIndexOrThrow("_id")).toInt(),
                "address" to (it.getString(it.getColumnIndex("recipient_ids")) ?: "Conversation"),
                "snippet" to (it.getString(it.getColumnIndex("snippet")) ?: ""),
                "date" to (it.getLong(it.getColumnIndex("date")))))
        }
        return output
    }

    private fun readMessages(threadId: Int): List<Map<String, Any?>> {
        val output = mutableListOf<Map<String, Any?>>()
        val uri = Uri.parse("content://sms")
        val cursor = contentResolver.query(uri, arrayOf("_id", "address", "body", "date", "type", "thread_id"), "thread_id=?", arrayOf(threadId.toString()), "date ASC") ?: return output
        cursor.use {
            while (it.moveToNext()) output.add(mapOf(
                "body" to (it.getString(it.getColumnIndexOrThrow("body")) ?: ""),
                "date" to it.getLong(it.getColumnIndexOrThrow("date")),
                "type" to it.getInt(it.getColumnIndexOrThrow("type"))))
        }
        return output
    }
}
