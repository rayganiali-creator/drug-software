package health.medsmarter.medsmarter_mobile

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.util.Calendar

class DoseAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION) {
            sync(context)
            return
        }
        val minute = intent.getIntExtra(MINUTE, -1)
        if (minute !in times(context)) return
        schedule(context, minute)
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return
        val english = prefs(context).getBoolean("english", false)
        val title = if (english) "Medication reminder" else "یادآوری مصرف دارو"
        val body = if (english) "Open med smarter to see your scheduled dose."
            else "برای دیدن نوبت مصرف، med smarter را باز کنید."
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_DEFAULT))
        }
        val open = PendingIntent.getActivity(context, 0,
            Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
            else @Suppress("DEPRECATION") Notification.Builder(context)
        manager.notify(minute, builder
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentIntent(open)
            .setAutoCancel(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .build())
    }

    companion object {
        private const val ACTION = "health.medsmarter.DOSE_REMINDER"
        private const val MINUTE = "minute"
        private const val CHANNEL = "dose-reminders"
        private fun prefs(context: Context) = context.getSharedPreferences("dose_alerts", Context.MODE_PRIVATE)
        private fun times(context: Context) = prefs(context).getStringSet("times", emptySet())
            .orEmpty().mapNotNull { it.toIntOrNull() }.filter { it in 0 until 1440 }.toSet()

        fun canNotify(context: Context): Boolean {
            val allowed = Build.VERSION.SDK_INT < 33 ||
                context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
            return allowed && context.getSystemService(NotificationManager::class.java).areNotificationsEnabled()
        }

        fun update(context: Context, minutes: List<Int>, english: Boolean) {
            val alarms = context.getSystemService(AlarmManager::class.java)
            for (minute in times(context) - minutes.toSet()) alarms.cancel(pending(context, minute))
            prefs(context).edit().putStringSet("times", minutes.map { it.toString() }.toSet())
                .putBoolean("english", english).apply()
            sync(context)
        }

        private fun sync(context: Context) {
            for (minute in times(context)) schedule(context, minute)
        }

        private fun pending(context: Context, minute: Int) = PendingIntent.getBroadcast(
            context, minute, Intent(context, DoseAlarmReceiver::class.java).setAction(ACTION).putExtra(MINUTE, minute),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

        private fun schedule(context: Context, minute: Int) {
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, minute / 60)
                set(Calendar.MINUTE, minute % 60)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
            }
            context.getSystemService(AlarmManager::class.java)
                .setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, pending(context, minute))
        }
    }
}
