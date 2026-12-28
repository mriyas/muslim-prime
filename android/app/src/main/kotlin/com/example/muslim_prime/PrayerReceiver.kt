package app.muslimprime.study

import android.app.*
import android.appwidget.AppWidgetManager
import android.content.*
import android.media.AudioAttributes
import android.net.Uri
import android.os.*
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class PrayerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        refresh(context, intent.getLongExtra("at", 0))
    }

    companion object {
        fun exact(c: Context) = Build.VERSION.SDK_INT < 31 ||
            c.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

        fun refresh(c: Context, due: Long = 0) {
            val prefs = c.getSharedPreferences("daily", 0)
            val events = JSONArray(prefs.getString("events","[]"))
            val now = System.currentTimeMillis()
            var next: JSONObject? = null
            var alarm = 0L
            for (i in 0 until events.length()) {
                val event = events.getJSONObject(i)
                val time = event.getLong("at")
                if (time == due && event.getBoolean("alert") && now - due in 0..599999) {
                    notifyPrayer(c, event, prefs.getBoolean("sound",true))
                }
                if (time <= now) continue
                if (alarm == 0L && event.getBoolean("alert")) alarm = time
                if (next == null && !event.getBoolean("early")) next = event
            }
            val manager = AppWidgetManager.getInstance(c)
            val component = ComponentName(c, PrayerReceiver::class.java)
            if (manager.getAppWidgetIds(component).isNotEmpty()) {
                val view = RemoteViews(c.packageName, R.layout.prayer)
                view.setOnClickPendingIntent(R.id.panel, open(c))
                view.setTextViewText(R.id.prayer, next?.getString("title") ?: prefs.getString("openPrime", "Open Muslim Prime"))
                view.setViewVisibility(R.id.timer, if (next == null) 8 else 0)
                if (next != null) {
                    val at = next.getLong("at")
                    view.setChronometerCountDown(R.id.timer, true)
                    view.setChronometer(R.id.timer, SystemClock.elapsedRealtime()+at-now,null,true)
                    if (alarm == 0L || at < alarm) alarm = at
                }
                manager.updateAppWidget(component,view)
            }
            val service = c.getSystemService(AlarmManager::class.java)
            val pending = PendingIntent.getBroadcast(c,0,
                Intent(c,PrayerReceiver::class.java).putExtra("at",alarm),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            service.cancel(pending)
            if (alarm == 0L) return
            if (exact(c)) {
                try {
                    service.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,alarm,pending)
                    return
                } catch (_: SecurityException) {}
            }
            service.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,alarm,pending)
        }

        private fun open(c:Context) = PendingIntent.getActivity(c,0,
            Intent(c, MainActivity::class.java),PendingIntent.FLAG_IMMUTABLE)

        @Suppress("DEPRECATION","MissingPermission")
        private fun notifyPrayer(c: Context, event: JSONObject, sound: Boolean) {
            val nm = c.getSystemService(NotificationManager::class.java)
            val adhan = sound && !event.getBoolean("early")
            val id = if (adhan) "adhan" else "reminders"
            val uri = Uri.parse("android.resource://"+c.packageName+"/raw/adhan")
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                val prefs = c.getSharedPreferences("daily", 0)
                val label = if (adhan) prefs.getString("adhanLabel", "Adhan")
                    else prefs.getString("remindersLabel", "Prayer reminders")
                val channel = NotificationChannel(id, label ?: "Muslim Prime",
                    NotificationManager.IMPORTANCE_HIGH)
                if (adhan) channel.setSound(uri,AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION).build())
                nm.createNotificationChannel(channel)
                Notification.Builder(c,id)
            } else Notification.Builder(c).apply {
                if (adhan) setSound(uri) else setDefaults(Notification.DEFAULT_SOUND)
            }
            nm.notify(71,builder.setContentTitle(event.getString("title"))
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentText("Muslim Prime").setAutoCancel(true).setContentIntent(open(c)).build())
        }
    }
}
