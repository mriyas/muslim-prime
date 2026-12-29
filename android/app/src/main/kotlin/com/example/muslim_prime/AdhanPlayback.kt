package app.muslimprime.study

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * SystemUI has one notification player. Another alert can replace a recording
 * partway through, so keep the scheduled prayer's player independent of it.
 */
class AdhanPlayback : Service(), AudioManager.OnAudioFocusChangeListener {
    companion object {
        private const val TAG = "AdhanPlayback"
        private const val STOP = "app.muslimprime.study.STOP_ADHAN"

        fun start(c: Context, title: String, channelId: String): Boolean {
            val notifications = c.getSystemService(NotificationManager::class.java)
            val audio = c.getSystemService(AudioManager::class.java)
            // Delegate custom tones, silent channels and interruption policy
            // to Android rather than overriding a choice in system settings.
            if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ||
                audio.getStreamVolume(AudioManager.STREAM_NOTIFICATION) == 0 ||
                notifications.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL
            ) return false
            if (Build.VERSION.SDK_INT >= 26) {
                val channel = notifications.getNotificationChannel(channelId) ?: return false
                if (channel.importance < NotificationManager.IMPORTANCE_DEFAULT ||
                    channel.sound != AdhanAudio.uri(c)) return false
            }
            val intent = Intent(c, AdhanPlayback::class.java)
                .putExtra("title", title).putExtra("channel", channelId)
            return try {
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(intent) != null
                else c.startService(intent) != null
            } catch (_: IllegalStateException) {
                // An inexact alarm may lack a background start exemption.
                false
            } catch (_: SecurityException) {
                false
            }
        }
    }

    private val audio by lazy { getSystemService(AudioManager::class.java) }
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
    private val main = Handler(Looper.getMainLooper())
    private var focus: AudioFocusRequest? = null
    private var player: MediaPlayer? = null
    private var paused = false
    private val pauseTimeout = Runnable { if (paused) finishPlayback() }
    private lateinit var title: String
    private lateinit var channel: String

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == STOP) {
            finishPlayback(keepAlert = false)
            return START_NOT_STICKY
        }
        if (player != null) return START_NOT_STICKY
        title = requireNotNull(intent.getStringExtra("title"))
        channel = requireNotNull(intent.getStringExtra("channel"))
        try {
            startForeground(PrayerReceiver.PRAYER_ID, notification(playing = true))
        } catch (e: RuntimeException) {
            fallback(e)
            return START_NOT_STICKY
        }

        val mp = MediaPlayer()
        player = mp
        mp.setAudioAttributes(attributes)
        mp.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
        mp.setOnPreparedListener {
            if (player !== it) return@setOnPreparedListener
            if (!requestFocus()) {
                finishPlayback()
                return@setOnPreparedListener
            }
            it.start()
            Log.i(TAG, "Started recording of ${it.duration} ms")
        }
        mp.setOnCompletionListener {
            if (player === it) {
                Log.i(TAG, "Completed at ${it.currentPosition} of ${it.duration} ms")
                finishPlayback()
            }
        }
        mp.setOnErrorListener { failed, what, extra ->
            if (player === failed) fallback(IllegalStateException("MediaPlayer $what/$extra"))
            true
        }
        // A downloaded file's integrity check can involve several MB of I/O.
        Thread {
            val source = runCatching { AdhanAudio.open(applicationContext) }
            main.post {
                try {
                    source.getOrThrow().use { file ->
                        if (player !== mp) return@post
                        mp.setDataSource(file.fileDescriptor, file.startOffset, file.length)
                    }
                    mp.prepareAsync()
                } catch (e: Exception) {
                    if (player === mp) fallback(e)
                }
            }
        }.start()
        return START_NOT_STICKY
    }

    private fun notification(playing: Boolean): Notification {
        // Suppress the channel tone for this notification only. The service
        // plays one copy and leaves the channel available for sound checks.
        val builder = NotificationCompat.Builder(this, channel)
            .setSilent(true).setOnlyAlertOnce(true)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title).setContentText("Muslim Prime")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setContentIntent(PrayerReceiver.open(this))
            .setOngoing(playing).setAutoCancel(!playing)
        if (playing) {
            val stop = PendingIntent.getService(this, 0,
                Intent(this, AdhanPlayback::class.java).setAction(STOP), PendingIntent.FLAG_IMMUTABLE)
            val label = AdhanAudio.preferences(this).getString("stopLabel", "Stop audio")
            builder.setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                .addAction(android.R.drawable.ic_media_pause, label, stop)
                .setDeleteIntent(stop)
        }
        return builder.build()
    }

    @Suppress("DEPRECATION")
    private fun requestFocus(): Boolean {
        val result = if (Build.VERSION.SDK_INT >= 26) {
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attributes).setOnAudioFocusChangeListener(this).build()
            focus = request
            audio.requestAudioFocus(request)
        } else {
            audio.requestAudioFocus(this, AudioManager.STREAM_NOTIFICATION, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        }
        return result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    override fun onAudioFocusChange(change: Int) {
        val mp = player ?: return
        when (change) {
            AudioManager.AUDIOFOCUS_LOSS -> finishPlayback()
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> mp.setVolume(0.25f, 0.25f)
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                if (!paused) {
                    mp.pause()
                    paused = true
                    // Do not restart a prayer long after a call has ended.
                    main.postDelayed(pauseTimeout, 60_000)
                }
            }
            AudioManager.AUDIOFOCUS_GAIN -> {
                mp.setVolume(1f, 1f)
                if (paused) {
                    main.removeCallbacks(pauseTimeout)
                    paused = false
                    mp.start()
                }
            }
        }
    }

    private fun fallback(error: Exception) {
        Log.w(TAG, "Using Android notification playback", error)
        finishPlayback(keepAlert = false)
        PrayerReceiver.post(this, title, adhan = true)
    }

    @Suppress("MissingPermission")
    private fun finishPlayback(keepAlert: Boolean = true) {
        release()
        if (keepAlert) {
            stopForeground(STOP_FOREGROUND_DETACH)
            val notifications = getSystemService(NotificationManager::class.java)
            if (notifications.areNotificationsEnabled()) {
                notifications.notify(PrayerReceiver.PRAYER_ID, notification(playing = false))
            }
        } else {
            stopForeground(STOP_FOREGROUND_REMOVE)
        }
        stopSelf()
    }

    @Suppress("DEPRECATION")
    private fun release() {
        main.removeCallbacks(pauseTimeout)
        paused = false
        player?.release()
        player = null
        if (Build.VERSION.SDK_INT >= 26) {
            focus?.let { audio.abandonAudioFocusRequest(it) }
            focus = null
        } else {
            audio.abandonAudioFocus(this)
        }
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }
}
