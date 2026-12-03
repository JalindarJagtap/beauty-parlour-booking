package com.crm.calllog

import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.crm.calllog/sync"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceCallLogs" -> {
                        val limit = call.argument<Int>("limit") ?: 50
                        val logs = CallLogHelper.fetchDeviceCallLogs(this, limit)
                        result.success(logs)
                    }
                    "getDeviceContacts" -> {
                        val limit = call.argument<Int>("limit") ?: 500
                        val contacts = CallLogHelper.fetchDeviceContacts(this, limit)
                        result.success(contacts)
                    }
                    "startBackgroundService", "syncNow" -> {
                        val intent = Intent(this, CallSyncForegroundService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }
                    "stopBackgroundService" -> {
                        stopService(Intent(this, CallSyncForegroundService::class.java))
                        result.success(true)
                    }
                    "dialPhone" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$phone"))
                        startActivity(intent)
                        result.success(true)
                    }
                    "sendSms" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:$phone")).apply {
                            putExtra("sms_body", message)
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
