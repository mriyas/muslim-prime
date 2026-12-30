package app.muslimprime.study

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import java.util.TimeZone

class QuranWidget : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            "list", "close" -> {
                HomeWidgets.picking = intent.action == "list"
                HomeWidgets.refresh(context)
            }
            else -> super.onReceive(context, intent)
        }
    }
    override fun onDisabled(context: Context) {
        context.stopService(Intent(context, WidgetPlayer::class.java))
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        HomeWidgets.refresh(context)
}

class AyahWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        HomeWidgets.refresh(context)
}

object HomeWidgets {
    var picking = false

    const val ACTION = "app.muslimprime.study.WIDGET"

    fun launch(c: Context, target: String): PendingIntent = PendingIntent.getActivity(
        c, target.hashCode(), Intent(c, MainActivity::class.java)
            .setAction(ACTION).putExtra("target", target)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )

    fun pin(c: Context, type: String): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val manager = AppWidgetManager.getInstance(c)
        val provider = when (type) {
            "prayer" -> PrayerReceiver::class.java
            "quran" -> QuranWidget::class.java
            "ayah" -> AyahWidget::class.java
            else -> return false
        }
        return manager.isRequestPinAppWidgetSupported &&
            manager.requestPinAppWidget(ComponentName(c, provider), null, null)
    }

    fun refresh(c: Context) {
        val prefs = c.getSharedPreferences("home_widgets", 0)
        val manager = AppWidgetManager.getInstance(c)
        val quran = ComponentName(c, QuranWidget::class.java)
        if (manager.getAppWidgetIds(quran).isNotEmpty()) {
            manager.updateAppWidget(quran, WidgetPlayer.views(c))
        }
        val ayah = ComponentName(c, AyahWidget::class.java)
        if (manager.getAppWidgetIds(ayah).isEmpty()) return
        val verses = JSONArray(prefs.getString("verses", "[]"))
        val view = RemoteViews(c.packageName, R.layout.ayah)
        val now = System.currentTimeMillis()
        // Match Dart's local calendar date expressed as days since UTC epoch.
        val day = (now + TimeZone.getDefault().getOffset(now)) / 86400000L
        val verse = if (verses.length() == 0) null else verses.getJSONObject((day % verses.length()).toInt())
        val ref = verse?.getString("ref")
        val label = prefs.getString("ayahLabel", "Today’s ayah")
        view.setTextViewText(R.id.heading, if (ref == null) label else "$label  ·  $ref")
        view.setTextViewText(R.id.verse, verse?.getString("text") ?: prefs.getString("openPrime", "Open Muslim Prime"))
        view.setViewVisibility(R.id.share, if (ref == null) View.GONE else View.VISIBLE)
        view.setTextViewText(R.id.share, prefs.getString("shareLabel", "Share"))
        view.setOnClickPendingIntent(R.id.panel, launch(c, if (ref == null) "home" else "read:$ref"))
        if (ref != null) view.setOnClickPendingIntent(R.id.share, launch(c, "share:$ref"))
        manager.updateAppWidget(ayah, view)
    }
}
