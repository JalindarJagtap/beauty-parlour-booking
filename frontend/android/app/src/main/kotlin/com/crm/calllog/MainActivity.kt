package com.crm.calllog

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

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
                    "getCurrentLocation" -> {
                        result.success(fetchBestLocation())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun fetchBestLocation(): Map<String, Any>? {
        val fine = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        if (!fine && !coarse) return null

        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        var best: Location? = null
        for (provider in lm.getProviders(true)) {
            val loc = lm.getLastKnownLocation(provider) ?: continue
            if (best == null || loc.accuracy < best.accuracy) {
                best = loc
            }
        }
        if (best == null) return null

        var areaLabel = "Current Location"
        try {
            val geocoder = Geocoder(this, Locale.getDefault())
            @Suppress("DEPRECATION")
            val addresses = geocoder.getFromLocation(best.latitude, best.longitude, 1)
            if (!addresses.isNullOrEmpty()) {
                val addr = addresses[0]
                val sub = addr.subLocality ?: addr.thoroughfare ?: ""
                val city = addr.locality ?: addr.subAdminArea ?: ""
                areaLabel = listOf(sub, city).filter { it.isNotBlank() }.joinToString(", ")
                if (areaLabel.isBlank()) areaLabel = "Current Location"
            }
        } catch (_: Exception) {
        }

        return mapOf(
            "lat" to best.latitude,
            "lng" to best.longitude,
            "label" to areaLabel
        )
    }
}
