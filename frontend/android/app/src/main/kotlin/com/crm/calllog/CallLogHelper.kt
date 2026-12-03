package com.crm.calllog

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CallLog
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL

object CallLogHelper {

    fun fetchDeviceCallLogs(context: Context, limit: Int = 50): List<Map<String, Any>> {
        val granted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.READ_CALL_LOG
        ) == PackageManager.PERMISSION_GRANTED

        if (!granted) return emptyList()

        val logs = mutableListOf<Map<String, Any>>()
        val projection = arrayOf(
            CallLog.Calls.NUMBER,
            CallLog.Calls.CACHED_NAME,
            CallLog.Calls.TYPE,
            CallLog.Calls.DATE,
            CallLog.Calls.DURATION
        )

        context.contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            projection,
            null,
            null,
            "${CallLog.Calls.DATE} DESC"
        )?.use { cursor ->
            val numIdx = cursor.getColumnIndex(CallLog.Calls.NUMBER)
            val nameIdx = cursor.getColumnIndex(CallLog.Calls.CACHED_NAME)
            val typeIdx = cursor.getColumnIndex(CallLog.Calls.TYPE)
            val dateIdx = cursor.getColumnIndex(CallLog.Calls.DATE)
            val durIdx = cursor.getColumnIndex(CallLog.Calls.DURATION)

            var count = 0
            while (cursor.moveToNext() && count < limit) {
                val number = if (numIdx >= 0) cursor.getString(numIdx) ?: "" else ""
                if (number.isBlank()) continue

                val name = if (nameIdx >= 0) cursor.getString(nameIdx) ?: "" else ""
                val rawType = if (typeIdx >= 0) cursor.getInt(typeIdx) else 0
                val timestamp = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
                val duration = if (durIdx >= 0) cursor.getInt(durIdx) else 0

                val callType = when (rawType) {
                    CallLog.Calls.INCOMING_TYPE -> "INCOMING"
                    CallLog.Calls.OUTGOING_TYPE -> "OUTGOING"
                    CallLog.Calls.MISSED_TYPE -> "MISSED"
                    CallLog.Calls.REJECTED_TYPE -> "REJECTED"
                    else -> "OTHER"
                }

                logs.add(
                    mapOf(
                        "call_key" to "${number}_${timestamp}_${duration}_$callType",
                        "phone_number" to number,
                        "contact_name" to name,
                        "call_type" to callType,
                        "duration_seconds" to duration,
                        "call_timestamp" to timestamp
                    )
                )
                count++
            }
        }
        return logs
    }

    fun syncLogsInBackground(context: Context) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val token = prefs.getString("flutter.auth_token", null) ?: return
        val baseUrl = prefs.getString("flutter.api_base_url", null)
            ?: "https://backend-theta-seven-40.vercel.app"

        val logs = fetchDeviceCallLogs(context, limit = 30)
        if (logs.isEmpty()) return

        try {
            val jsonArray = JSONArray()
            for (item in logs) {
                val obj = JSONObject()
                obj.put("call_key", item["call_key"])
                obj.put("phone_number", item["phone_number"])
                obj.put("contact_name", item["contact_name"])
                obj.put("call_type", item["call_type"])
                obj.put("duration_seconds", item["duration_seconds"])
                obj.put("call_timestamp", item["call_timestamp"])
                jsonArray.put(obj)
            }

            val payload = JSONObject().apply { put("logs", jsonArray) }
            val url = URL("${baseUrl.trimEnd('/')}/api/call-logs/sync")
            val conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                setRequestProperty("Content-Type", "application/json")
                setRequestProperty("Authorization", "Bearer $token")
                connectTimeout = 15000
                readTimeout = 15000
                doOutput = true
            }

            OutputStreamWriter(conn.outputStream).use { writer ->
                writer.write(payload.toString())
                writer.flush()
            }
            conn.responseCode
            conn.disconnect()
        } catch (_: Exception) {
            // Silently ignore; next call end or periodic foreground sync will retry
        }
    }
}
