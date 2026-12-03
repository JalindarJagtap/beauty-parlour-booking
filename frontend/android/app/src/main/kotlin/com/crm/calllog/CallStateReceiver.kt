package com.crm.calllog

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager

class CallStateReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return

        if (action == Intent.ACTION_BOOT_COMPLETED) {
            startSyncService(context)
            return
        }

        if (action == TelephonyManager.ACTION_PHONE_STATE_CHANGED) {
            val state = intent.getStringExtra(TelephonyManager.EXTRA_STATE)
            if (state == TelephonyManager.EXTRA_STATE_IDLE) {
                // Wait 2 seconds after call ends so Android writes the entry to CallLog
                Handler(Looper.getMainLooper()).postDelayed({
                    startSyncService(context)
                }, 2000)
            }
        }
    }

    private fun startSyncService(context: Context) {
        val serviceIntent = Intent(context, CallSyncForegroundService::class.java).apply {
            action = CallSyncForegroundService.ACTION_SYNC_NOW
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
