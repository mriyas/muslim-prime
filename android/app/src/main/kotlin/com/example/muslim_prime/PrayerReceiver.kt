package app.muslimprime.study

import android.app.*
import android.appwidget.AppWidgetManager
import android.content.*
import android.media.AudioAttributes
import android.os.*
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

private enum class WidgetScene(
    val background: Int,
    val highlight: Int,
    val base: Int,
    val accent: Int,
) {
    FAJR(
        R.drawable.widget_prayer_fajr, R.drawable.widget_prayer_fajr_highlight,
        R.color.widget_prayer_fajr_base, R.color.widget_prayer_fajr_accent,
    ),
    DHUHR(
        R.drawable.widget_prayer_dhuhr, R.drawable.widget_prayer_dhuhr_highlight,
        R.color.widget_prayer_dhuhr_base, R.color.widget_prayer_dhuhr_accent,
    ),
    ASR(
        R.drawable.widget_prayer_asr, R.drawable.widget_prayer_asr_highlight,
        R.color.widget_prayer_asr_base, R.color.widget_prayer_asr_accent,
    ),
    MAGHRIB(
        R.drawable.widget_prayer_maghrib, R.drawable.widget_prayer_maghrib_highlight,
        R.color.widget_prayer_maghrib_base, R.color.widget_prayer_maghrib_accent,
    ),
    ISHA(
        R.drawable.widget_prayer_isha, R.drawable.widget_prayer_isha_highlight,
        R.color.widget_prayer_isha_base, R.color.widget_prayer_isha_accent,
    ),
    EMERALD(
        R.drawable.widget_prayer_emerald, R.drawable.widget_prayer_emerald_highlight,
        R.color.widget_prayer_emerald_base, R.color.widget_prayer_emerald_accent,
    );

    companion object {
        // Schedule indices skip sunrise (1).
        fun forPrayer(index: Int?) = when (index) {
            0 -> FAJR
            2 -> DHUHR
            3 -> ASR
            4 -> MAGHRIB
            5 -> ISHA
            else -> EMERALD
        }
    }
}

class PrayerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val restoring = intent.action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        refresh(context, intent.getLongExtra("at", 0), restoring)
        if (context.getSystemService(UserManager::class.java).isUserUnlocked) HomeWidgets.refresh(context)
    }

    companion object {
        const val PRAYER_ID = 71
        private const val TEST_ID = 72
        private const val TEST_MS = 8000L

        fun exact(c: Context) = Build.VERSION.SDK_INT < 31 ||
            c.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

        fun status(c: Context): Map<String, Any> {
            val nm = c.getSystemService(NotificationManager::class.java)
            val status = mutableMapOf<String, Any>(
                "exact" to exact(c),
                "needsExactAccess" to (Build.VERSION.SDK_INT >= 31),
                "notifications" to nm.areNotificationsEnabled()
            )
            if (Build.VERSION.SDK_INT >= 26) {
                val channel = nm.getNotificationChannel("adhan") ?: nm.getNotificationChannel("prayer_adhan")
                status["silentChannel"] = channel != null &&
                    (channel.importance < NotificationManager.IMPORTANCE_DEFAULT || channel.sound == null)
            }
            // The next AlarmManager wakeup can be a widget update or an early
            // reminder. Show the next enabled prayer from the saved schedule.
            val prefs = AdhanAudio.preferences(c)
            val now = System.currentTimeMillis()
            val events = JSONArray(prefs.getString("events", "[]"))
            for (i in 0 until events.length()) {
                val event = events.getJSONObject(i)
                val at = event.getLong("at")
                if (at > now && event.getBoolean("alert") && !event.getBoolean("early")) {
                    status["nextAt"] = at
                    status["nextTitle"] = event.getString("title")
                    break
                }
            }
            return status
        }

        // The short sound check never starts full-length playback.
        fun testAdhan(c: Context, title: String): Boolean {
            if (!AdhanAudio.preferences(c).getBoolean("sound", true)) return false
            return post(c, title, adhan = true, test = true)
        }

        fun stopTest(c: Context): Boolean {
            c.getSystemService(NotificationManager::class.java).cancel(TEST_ID)
            return true
        }

        fun refresh(c: Context, due: Long = 0, restoring: Boolean = false) {
            val prefs = AdhanAudio.preferences(c)
            val events = JSONArray(prefs.getString("events","[]"))
            val now = System.currentTimeMillis()
            // Boot broadcasts can arrive after an alarm fell due. Apply the
            // normal grace period only to the alarm we actually scheduled.
            val pendingTime = if (restoring) prefs.getLong("nextAlarm", 0) else due
            val slots = sortedMapOf<Int, JSONObject>()
            val calendar = java.util.Calendar.getInstance()
            val today = calendar.get(java.util.Calendar.DAY_OF_YEAR)
            val year = calendar.get(java.util.Calendar.YEAR)
            var next: JSONObject? = null
            var alarm = 0L
            for (i in 0 until events.length()) {
                val event = events.getJSONObject(i)
                val time = event.getLong("at")
                if (time == pendingTime && event.getBoolean("alert") && now - time in 0..599999 &&
                    time != prefs.getLong("lastAlert", 0)) {
                    prefs.edit().putLong("lastAlert", time).apply()
                    post(c, event.getString("title"),
                        adhan = prefs.getBoolean("sound", true) && !event.getBoolean("early"),
                        scheduled = !restoring)
                }
                if (event.has("index") && !event.getBoolean("early")) {
                    calendar.timeInMillis = time
                    if (calendar.get(java.util.Calendar.DAY_OF_YEAR) == today && calendar.get(java.util.Calendar.YEAR) == year)
                        slots[event.getInt("index")] = event
                }
                if (time <= now) continue
                if (alarm == 0L && event.getBoolean("alert")) alarm = time
                if (next == null && !event.getBoolean("early")) next = event
            }
            val manager = AppWidgetManager.getInstance(c)
            val component = ComponentName(c, PrayerReceiver::class.java)
            if (c.getSystemService(UserManager::class.java).isUserUnlocked &&
                manager.getAppWidgetIds(component).isNotEmpty()) {
                val view = RemoteViews(c.packageName, R.layout.prayer)
                view.setOnClickPendingIntent(R.id.panel, HomeWidgets.launch(c, "prayer"))
                view.setTextViewText(R.id.heading, prefs.getString("nextLabel", "Next prayer"))
                view.removeAllViews(R.id.slots)
                val target = next?.optInt("index", -1)
                val scene = WidgetScene.forPrayer(target)
                val base = c.getColor(scene.base)
                val accent = c.getColor(scene.accent)
                view.setInt(R.id.panel, "setBackgroundResource", scene.background)
                view.setInt(R.id.slots, "setBackgroundColor", base)
                view.setTextColor(R.id.heading, accent)
                view.setTextColor(R.id.timer, accent)
                if (next != null && target != null && target >= 0) {
                    slots[target] = next
                    for ((index, event) in slots) {
                        val slot = RemoteViews(c.packageName, R.layout.prayer_slot)
                        slot.setTextViewText(R.id.slot, event.getString("title").replace(" · ", "\n"))
                        if (index == target) {
                            slot.setInt(R.id.slot, "setBackgroundResource", scene.highlight)
                            slot.setTextColor(R.id.slot, base)
                        }
                        view.addView(R.id.slots, slot)
                    }
                }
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
            prefs.edit().putLong("nextAlarm", alarm).apply()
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

        fun open(c:Context) = PendingIntent.getActivity(c,0,
            Intent(c, MainActivity::class.java),PendingIntent.FLAG_IMMUTABLE)

        @Suppress("DEPRECATION","MissingPermission")
        fun post(c: Context, title: String, adhan: Boolean, test: Boolean = false,
                 scheduled: Boolean = false): Boolean {
            val nm = c.getSystemService(NotificationManager::class.java)
            if (!nm.areNotificationsEnabled()) return false
            val uri = AdhanAudio.uri(c)
            val channelId = if (Build.VERSION.SDK_INT >= 26) {
                val prefs = AdhanAudio.preferences(c)
                val label = if (adhan) prefs.getString("adhanLabel", "Adhan")
                    else prefs.getString("remindersLabel", "Prayer reminders")
                // Android persists channel sounds. Migrate the obsolete resource
                // channel once, retaining a user's muted, blocked or custom tone.
                val old = if (adhan) nm.getNotificationChannel("adhan") else null
                val migrate = old != null && old.importance != NotificationManager.IMPORTANCE_NONE &&
                    old.sound?.scheme == ContentResolver.SCHEME_ANDROID_RESOURCE &&
                    old.sound?.authority == c.packageName
                val id = when {
                    !adhan -> "reminders"
                    old != null && !migrate -> old.id
                    else -> "prayer_adhan"
                }
                if (old == null || migrate) {
                    val channel = NotificationChannel(id, label ?: "Muslim Prime",
                        old?.importance ?: NotificationManager.IMPORTANCE_HIGH)
                    if (adhan) channel.setSound(uri, AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION).build())
                    if (old != null) {
                        channel.vibrationPattern = old.vibrationPattern
                        channel.enableVibration(old.shouldVibrate())
                        channel.enableLights(old.shouldShowLights())
                        channel.lightColor = old.lightColor
                        channel.lockscreenVisibility = old.lockscreenVisibility
                        channel.setShowBadge(old.canShowBadge())
                    }
                    nm.createNotificationChannel(channel)
                    if (migrate) nm.deleteNotificationChannel("adhan")
                }
                if (nm.getNotificationChannel(id)?.importance == NotificationManager.IMPORTANCE_NONE) return false
                id
            } else "prayer_adhan"
            // Boot catch-up, early reminders and the guide's test stay with
            // Android. A scheduled Adhan owns its player until completion.
            if (scheduled && adhan && AdhanPlayback.start(c, title, channelId)) return true
            if (adhan) {
                // SystemUI needs access only when Android plays the tone.
                c.grantUriPermission("com.android.systemui", uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, channelId)
            else Notification.Builder(c).apply {
                if (adhan) setSound(uri) else setDefaults(Notification.DEFAULT_SOUND)
            }
            // Identify an explicitly scheduled prayer alarm to Android's
            // notification cooldown policy. Keep the notification audio
            // stream, channel settings and system silent mode in control.
            if (adhan) builder.setCategory(Notification.CATEGORY_ALARM)
            if (test && Build.VERSION.SDK_INT >= 26) builder.setTimeoutAfter(TEST_MS)
            try {
                nm.notify(if (test) TEST_ID else PRAYER_ID, builder.setContentTitle(title)
                    .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                    .setContentText("Muslim Prime").setAutoCancel(true).setContentIntent(open(c)).build())
                if (test && Build.VERSION.SDK_INT < 26) {
                    Handler(Looper.getMainLooper()).postDelayed({ nm.cancel(TEST_ID) }, TEST_MS)
                }
                return true
            } catch (_: SecurityException) { return false }
        }
    }
}
