package health.medsmarter.medsmarter_mobile

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.os.Build
import java.text.SimpleDateFormat
import java.util.*

/** One pending alarm for all enabled medication schedules. No drug names on the lock screen. */
class DoseReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        schedule(context)
    }

    companion object {
        private const val channel = "medsmarter_reminders"
        private const val id = 5710
        private fun state(c: Context) = c.getSharedPreferences("dose_times", Context.MODE_PRIVATE)

        fun allowed(c: Context): Boolean {
            val manager = c.getSystemService(NotificationManager::class.java)
            return manager.areNotificationsEnabled() &&
                (Build.VERSION.SDK_INT < 26 || manager.getNotificationChannel(channel)?.importance != NotificationManager.IMPORTANCE_NONE) &&
                (Build.VERSION.SDK_INT < 33 || c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED)
        }

        fun update(c: Context, times: List<String>, english: Boolean) {
            val prefs = state(c)
            val old = prefs.getStringSet("times", emptySet()).orEmpty()
            if (old.any { !times.contains(it) }) c.getSystemService(NotificationManager::class.java).cancel(id)
            prefs.edit().putStringSet("times", times.toSet()).putBoolean("en", english).apply()
            schedule(c)
        }

        fun notifyUser(c: Context, clinical: Boolean, english: Boolean) {
            val manager = c.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(NotificationChannel(channel, "MedSmarter", NotificationManager.IMPORTANCE_DEFAULT))
            }
            if (!allowed(c)) return
            val text = when {
                clinical && english -> "A medication safety alert needs review. Open the assistant."
                clinical -> "هشدار ایمنی دارو را در بخش دستیار بررسی کنید."
                english -> "A scheduled dose is still unrecorded. Check your log."
                else -> "مصرف یک نوبت هنوز ثبت نشده است. سابقه را بررسی کنید."
            }
            val open = PendingIntent.getActivity(c, id, Intent(c,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            @Suppress("DEPRECATION")
            val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c,channel) else Notification.Builder(c)
            try {
                manager.notify(if (clinical) id+1 else id, b.setContentTitle("MedSmarter")
                    .setSmallIcon(android.R.drawable.ic_popup_reminder).setContentText(text)
                    .setStyle(Notification.BigTextStyle().bigText(text)).setContentIntent(open)
                    .setAutoCancel(true).setVisibility(Notification.VISIBILITY_PRIVATE).build())
            } catch (_: SecurityException) { /* Permission may have been revoked. */ }
        }

        private fun schedule(c: Context) {
            val alarms = c.getSystemService(AlarmManager::class.java)
            val intent = PendingIntent.getBroadcast(c,id,Intent(c,DoseReceiver::class.java),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            alarms.cancel(intent)
            val prefs = state(c)
            val format = SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.US).apply { isLenient=false }
            val now = System.currentTimeMillis()
            val future = mutableSetOf<String>()
            var next=Long.MAX_VALUE
            var due=false
            for (time in prefs.getStringSet("times", emptySet()).orEmpty()) {
                val at = runCatching { format.parse(time)?.time }.getOrNull() ?: continue
                if (at > now) {
                    future.add(time)
                    next=minOf(next,at)
                } else if (now-at < 3600000L) due=true
            }
            prefs.edit().putStringSet("times",future).apply()
            if (due) notifyUser(c,false,prefs.getBoolean("en",false))
            if (next!=Long.MAX_VALUE) alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,next,intent)
        }
    }
}
