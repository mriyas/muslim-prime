package app.muslimprime.study

import android.app.*
import android.content.*
import android.appwidget.AppWidgetManager
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.net.Uri
import android.os.*
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import androidx.media3.common.*
import androidx.media3.exoplayer.ExoPlayer
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.Locale

// Launcher playback never needs to start a Flutter engine or an Activity.
private class Catalog(context: Context) {
    private val chapters = JSONArray(context.resources.openRawResource(R.raw.widget_surahs)
        .bufferedReader().use { it.readText() })
    val size get() = chapters.length()
    fun title(n: Int) = "$n. " + chapters.getJSONObject(n - 1).getString("name")
    fun count(n: Int) = chapters.getJSONObject(n - 1).getInt("count")
}

class SurahList : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = object : RemoteViewsFactory {
        val catalog = Catalog(applicationContext)
        override fun onCreate() {}
        override fun onDestroy() {}
        override fun onDataSetChanged() {}
        override fun getCount() = catalog.size
        override fun getItemId(position: Int) = position.toLong()
        override fun hasStableIds() = true
        override fun getViewTypeCount() = 1
        override fun getLoadingView(): RemoteViews? = null
        override fun getViewAt(position: Int) = RemoteViews(packageName, R.layout.surah_row).apply {
            setTextViewText(R.id.row, catalog.title(position + 1))
            setOnClickFillInIntent(R.id.row, Intent().putExtra("surah", position + 1))
        }
    }
}

@Suppress("DEPRECATION")
class WidgetPlayer : Service() {
    companion object {
        private const val CHANNEL = "widget_recitation"
        private const val ID = 9014
        private var active: WidgetPlayer? = null
        private var failed = false

        private fun chapter(c: Context): Int {
            val old = c.getSharedPreferences("FlutterSharedPreferences", 0).getLong("flutter.widget.surah", 1)
            return c.getSharedPreferences("home_widgets", 0).getInt("surah", old.toInt()).coerceIn(1, 114)
        }

        private fun husary(c: Context) =
            c.getSharedPreferences("FlutterSharedPreferences", 0).getLong("flutter.q.voice", 0) == 1L

        private var timingIndex: JSONObject? = null

        // Each playlist item is one ayah. Unloaded items have no ExoPlayer duration.
        private fun estimates(c: Context, n: Int): LongArray {
            val index = timingIndex ?: c.resources.openRawResource(R.raw.widget_times)
                .bufferedReader().use { JSONObject(it.readText()) }.also { timingIndex = it }
            val entries = index.getJSONArray(if (husary(c)) "husary" else "alafasy").getJSONArray(n - 1)
            return LongArray(entries.length()) { entries.getLong(it) }
        }

        private fun clock(seconds: Long): String = if (seconds >= 3600)
            String.format(Locale.ROOT, "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
        else String.format(Locale.ROOT, "%d:%02d", seconds / 60, seconds % 60)

        private fun RemoteViews.showProgress(elapsed: Long, total: Long) {
            val ms = elapsed.coerceIn(0, total)
            setProgressBar(R.id.progress, total.toInt(), ms.toInt(), false)
            setTextViewText(R.id.elapsed, clock(ms / 1000))
            setTextViewText(R.id.remaining, "−" + clock((total - ms + 999) / 1000))
        }

        private fun command(c: Context, action: String): PendingIntent {
            val intent = Intent(c, WidgetPlayer::class.java).setAction(action)
            // Only the list template needs the launcher's row fill-in extra.
            val flags = if (action != "select") PendingIntent.FLAG_IMMUTABLE
                else if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
            return if (Build.VERSION.SDK_INT >= 26)
                PendingIntent.getForegroundService(c, action.hashCode(), intent, flags)
            else PendingIntent.getService(c, action.hashCode(), intent, flags)
        }

        fun views(c: Context): RemoteViews {
            val prefs = c.getSharedPreferences("home_widgets", 0)
            val n = chapter(c)
            val catalog = Catalog(c)
            val player = active?.player
            val playing = player?.playWhenReady == true
            val ml = prefs.getString("playLabel", "")?.firstOrNull()?.let { it.code in 0xD00..0xD7F } == true
            val label = when {
                failed -> if (ml) "വീണ്ടും ശ്രമിക്കുക" else "Audio unavailable · Retry"
                player == null -> if (husary(c)) "Mahmoud Al-Husary" else "Mishary Alafasy"
                player.playbackState == Player.STATE_BUFFERING && playing -> if (ml) "ലോഡ് ചെയ്യുന്നു…" else "Loading…"
                else -> (if (ml) "ആയത്ത് " else "Ayah ") + "${player.currentMediaItemIndex + 1} / ${catalog.count(n)}"
            }
            fun picker(action: String) = PendingIntent.getBroadcast(c, 0,
                Intent(c, QuranWidget::class.java).setAction(action), PendingIntent.FLAG_IMMUTABLE)
            return RemoteViews(c.packageName, R.layout.widget_player).apply {
                setViewVisibility(R.id.controls, if (HomeWidgets.picking) View.GONE else View.VISIBLE)
                setViewVisibility(R.id.picker, if (HomeWidgets.picking) View.VISIBLE else View.GONE)
                setTextViewText(R.id.heading, prefs.getString("playLabel", "Play Quran"))
                setTextViewText(R.id.chapter, catalog.title(n) + " ▾")
                setTextViewText(R.id.track, label)
                active?.renderProgress(this) ?: showProgress(0, estimates(c, n).sum())
                setImageViewResource(R.id.play, if (playing) R.drawable.widget_pause else R.drawable.widget_play)
                setContentDescription(R.id.play, if (playing) "Pause" else "Play")
                setOnClickPendingIntent(R.id.play, command(c, "toggle"))
                setOnClickPendingIntent(R.id.previous, command(c, "previous"))
                setOnClickPendingIntent(R.id.next, command(c, "next"))
                setOnClickPendingIntent(R.id.choose, picker("list"))
                setTextViewText(R.id.close_picker, "‹   " + prefs.getString("surahsLabel", "Surahs"))
                setOnClickPendingIntent(R.id.close_picker, picker("close"))
                setRemoteAdapter(R.id.surahs, Intent(c, SurahList::class.java))
                setPendingIntentTemplate(R.id.surahs, command(c, "select"))
            }
        }
    }

    private lateinit var player: ExoPlayer
    private lateinit var session: MediaSession
    private val catalog by lazy { Catalog(this) }
    private val handler = Handler(Looper.getMainLooper())
    private val expire = Runnable { stopSelf() }
    private var lengths = longArrayOf()

    private fun renderProgress(view: RemoteViews) {
        if (lengths.isEmpty()) return
        val current = player.currentMediaItemIndex.coerceIn(lengths.indices)
        val duration = player.duration
        if (duration > 0) lengths[current] = duration
        var elapsed = player.currentPosition
        for (i in 0 until current) elapsed += lengths[i]
        view.showProgress(elapsed, lengths.sum())
    }

    private val tick = object : Runnable {
        override fun run() {
            if (!player.isPlaying) return
            if (!HomeWidgets.picking && getSystemService(PowerManager::class.java).isInteractive) {
                val manager = AppWidgetManager.getInstance(this@WidgetPlayer)
                val ids = manager.getAppWidgetIds(ComponentName(this@WidgetPlayer, QuranWidget::class.java))
                if (ids.isNotEmpty()) {
                    val view = RemoteViews(packageName, R.layout.widget_player)
                    renderProgress(view)
                    manager.partiallyUpdateAppWidget(ids, view)
                }
            }
            handler.postDelayed(this, 1000)
        }
    }
    override fun onBind(intent: Intent): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, "Quran recitation", NotificationManager.IMPORTANCE_LOW))
        }
        player = ExoPlayer.Builder(this).build().apply {
            setAudioAttributes(AudioAttributes.Builder().setUsage(C.USAGE_MEDIA)
                .setContentType(C.AUDIO_CONTENT_TYPE_SPEECH).build(), true)
            setHandleAudioBecomingNoisy(true)
            setWakeMode(C.WAKE_MODE_LOCAL)
        }
        session = MediaSession(this, "Quran widget").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() = player.play()
                override fun onPause() = player.pause()
                override fun onStop() = stopSelf()
                override fun onSkipToNext() = change(1)
                override fun onSkipToPrevious() = change(-1)
            })
            isActive = true
        }
        active = this
        player.addListener(object : Player.Listener {
            override fun onEvents(p: Player, events: Player.Events) {
                if (active !== this@WidgetPlayer) return
                if (p.playerError != null || p.playbackState == Player.STATE_ENDED) {
                    failed = p.playerError != null
                    stopSelf()
                } else if (events.containsAny(Player.EVENT_MEDIA_ITEM_TRANSITION,
                    Player.EVENT_PLAYBACK_STATE_CHANGED, Player.EVENT_PLAY_WHEN_READY_CHANGED,
                    Player.EVENT_IS_PLAYING_CHANGED)) update()
            }
        })
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        HomeWidgets.picking = false
        failed = false
        startForeground(ID, notification())
        when (intent?.action) {
            "select" -> load(intent.getIntExtra("surah", chapter(this)).coerceIn(1, catalog.size))
            "previous" -> change(-1)
            "next" -> change(1)
            "toggle" -> when {
                player.mediaItemCount == 0 -> load(chapter(this))
                player.playWhenReady -> player.pause()
                else -> player.play()
            }
            else -> stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun change(delta: Int) = load((chapter(this) - 1 + delta + catalog.size) % catalog.size + 1)

    private fun load(n: Int) {
        getSharedPreferences("home_widgets", 0).edit().putInt("surah", n).apply()
        val voice = if (husary(this)) "Husary_128kbps" else "Alafasy_128kbps"
        val items = (1..catalog.count(n)).map { verse ->
            val name = String.format(Locale.US, "%03d%03d.mp3", n, verse)
            val local = File(filesDir, "recitations/$voice/$name")
            MediaItem.fromUri(if (local.exists()) Uri.fromFile(local)
                else Uri.parse("https://everyayah.com/data/$voice/$name"))
        }
        lengths = estimates(this, n)
        player.setMediaItems(items)
        player.prepare()
        player.play()
        update()
    }

    private fun notification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL)
            else Notification.Builder(this)
        return builder.setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(catalog.title(chapter(this)))
            .setContentText("Ayah ${player.currentMediaItemIndex + 1}")
            .setOnlyAlertOnce(true)
            .setStyle(Notification.MediaStyle().setMediaSession(session.sessionToken).setShowActionsInCompactView(0,1,2))
            .addAction(android.R.drawable.ic_media_previous, "Previous", command(this, "previous"))
            .addAction(if (player.playWhenReady) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                if (player.playWhenReady) "Pause" else "Play", command(this, "toggle"))
            .addAction(android.R.drawable.ic_media_next, "Next", command(this, "next"))
            .setDeleteIntent(command(this, "stop")).build()
    }

    private fun update() {
        handler.removeCallbacks(tick)
        handler.removeCallbacks(expire)
        if (player.isPlaying) handler.postDelayed(tick, 1000)
        if (!player.playWhenReady) handler.postDelayed(expire, 300000)
        val state = when {
            !player.playWhenReady -> PlaybackState.STATE_PAUSED
            player.isPlaying -> PlaybackState.STATE_PLAYING
            else -> PlaybackState.STATE_BUFFERING
        }
        session.setPlaybackState(PlaybackState.Builder().setActions(PlaybackState.ACTION_PLAY or
            PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_SKIP_TO_NEXT or
            PlaybackState.ACTION_SKIP_TO_PREVIOUS or PlaybackState.ACTION_STOP)
            .setState(state, player.currentPosition, if (player.isPlaying) 1f else 0f).build())
        session.setMetadata(MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, catalog.title(chapter(this)))
            .putString(MediaMetadata.METADATA_KEY_ARTIST, "Ayah ${player.currentMediaItemIndex + 1}").build())
        getSystemService(NotificationManager::class.java).notify(ID, notification())
        HomeWidgets.refresh(this)
    }

    override fun onDestroy() {
        active = null
        handler.removeCallbacks(tick)
        handler.removeCallbacks(expire)
        player.release()
        session.release()
        stopForeground(STOP_FOREGROUND_REMOVE)
        HomeWidgets.refresh(this)
        super.onDestroy()
    }
}
