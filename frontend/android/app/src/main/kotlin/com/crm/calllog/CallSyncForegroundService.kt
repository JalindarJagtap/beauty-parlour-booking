package com.crm.calllog

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

class CallSyncForegroundService : Service() {

    private val scheduler = Executors.newSingleThreadScheduledExecutor()
    private var periodicTask: ScheduledFuture<*>? = null

    companion object {
        const val CHANNEL_ID = "crm_call_sync_channel"
        const val NOTIFICATION_ID = 1001
        const val ACTION_SYNC_NOW = "com.crm.calllog.ACTION_SYNC_NOW"
        const val SYNC_INTERVAL_MINUTES = 2L
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
        // Continuous background updates every 2 minutes
        periodicTask = scheduler.scheduleAtFixedRate(
            {
                CallLogHelper.syncLogsInBackground(applicationContext)
                CallLogHelper.syncContactsInBackground(applicationContext)
            },
            SYNC_INTERVAL_MINUTES,
            SYNC_INTERVAL_MINUTES,
            TimeUnit.MINUTES
        )
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        scheduler.execute {
            CallLogHelper.syncLogsInBackground(applicationContext)
            CallLogHelper.syncContactsInBackground(applicationContext)
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        periodicTask?.cancel(true)
        scheduler.shutdown()
        super.onDestroy()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Glamora Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps Glamora salon booking updates active"
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Glamora")
            .setContentText("Salon booking & appointment alerts active")
            .setSmallIcon(android.R.drawable.ic_menu_my_calendar)
            .setOngoing(true)
            .build()
    }
}
