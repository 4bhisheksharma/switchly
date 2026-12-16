package app.utils.switchly.datapack

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import app.utils.switchly.LaunchRoutes
import app.utils.switchly.MainActivity
import app.utils.switchly.R
import app.utils.switchly.core.SharedConfig
import app.utils.switchly.reminders.ReminderNotifier

/**
 * Checks the data pack about once an hour and notifies at the warning level, when the pack is
 * used up, and a day before it expires. Uses an inexact alarm: Android batches it with other
 * wake-ups, so it costs almost no battery and needs no exact-alarm permission.
 */
object DataPackAlerts {
    private const val CHANNEL_ID = "data_pack_channel"
    private const val KEY_SENT = "data_pack_alerts_sent"
    private const val REQUEST_CODE = 7301
    private const val NOTIFICATION_BASE_ID = 7310

    /** Starts or stops the hourly check to match the saved pack. Safe to call often. */
    fun sync(context: Context) {
        val app = context.applicationContext
        val alarms = app.getSystemService(AlarmManager::class.java) ?: return
        val pending = pendingIntent(app)
        val config = DataPack.config(app)
        alarms.cancel(pending)
        if (config == null || !config.alertsEnabled) return
        alarms.setInexactRepeating(
            AlarmManager.ELAPSED_REALTIME,
            SystemClock.elapsedRealtime() + AlarmManager.INTERVAL_FIFTEEN_MINUTES,
            AlarmManager.INTERVAL_HOUR,
            pending,
        )
    }

    /** Runs one check now. Returns the alerts that were posted. */
    fun check(context: Context, now: Long = System.currentTimeMillis()): List<DataPackAlert> {
        val app = context.applicationContext
        val config = DataPack.config(app) ?: return emptyList()
        val status = DataPack.status(app, now) ?: return emptyList()
        val state = SharedConfig.nativeState(app)
        val sent = DataPackAlertRules.decodeSent(state.getString(KEY_SENT, null), status.cycleStart)
        val due = DataPackAlertRules.due(config, status, now, sent)
        if (due.isEmpty()) return emptyList()
        // Without notification permission, keep them unsent so they post once it's granted.
        if (!ReminderNotifier.areNotificationsAllowed(app)) return emptyList()
        due.forEach { (alert, _) -> notify(app, alert, config, status) }
        state.edit()
            .putString(KEY_SENT, DataPackAlertRules.encodeSent(status.cycleStart, sent + due.map { it.second }))
            .apply()
        DataPack.refreshTiles(app)
        return due.map { it.first }
    }

    private fun notify(context: Context, alert: DataPackAlert, config: DataPackConfig, status: DataPackStatus) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Data pack alerts", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Warnings when mobile data is running low or about to expire"
            },
        )
        val name = config.name.ifBlank { "Data pack" }
        val left = DataPackMath.formatBytes(status.remainingBytes)
        val (title, text) = when (alert) {
            DataPackAlert.THRESHOLD -> "$name: ${status.percentUsed}% used" to
                "$left left for ${plural(status.daysLeft, "day")}. About ${DataPackMath.formatBytes(status.dailyBudgetBytes)} a day."
            DataPackAlert.USED_UP -> "$name is used up" to
                "You've used all ${DataPackMath.formatBytes(status.totalBytes)}. Mobile data may now be charged from your balance."
            DataPackAlert.EXPIRING -> "$name expires soon" to
                "$left left. It expires within a day."
        }
        val open = PendingIntent.getActivity(
            context,
            REQUEST_CODE,
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra(LaunchRoutes.EXTRA_ROUTE, LaunchRoutes.tile("data_pack")),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_tile_data)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        manager.notify(NOTIFICATION_BASE_ID + alert.ordinal, notification)
    }

    private fun plural(n: Int, word: String) = "$n $word${if (n == 1) "" else "s"}"

    private fun pendingIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST_CODE,
        Intent(context, DataPackAlertReceiver::class.java),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
}

/** Fired by the hourly alarm. */
class DataPackAlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        Thread {
            try {
                DataPackAlerts.check(context)
            } finally {
                pending.finish()
            }
        }.start()
    }
}
