package app.muslimprime.study

import android.content.*
import android.content.res.AssetFileDescriptor
import android.database.MatrixCursor
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.os.UserManager
import android.provider.OpenableColumns
import java.io.File
import java.io.FileNotFoundException
import java.security.MessageDigest
import kotlin.math.abs

// The receiver and the system ringtone player must work without a Flutter
// engine, including before the first unlock after a reboot.
object AdhanAudio {
    private const val ASSET = "flutter_assets/assets/ahmed_al_haddad.mp3"
    private const val SELECTED = "selectedAdhan"
    private val filename = Regex("""([0-9]+)-([0-9]+)-([a-f0-9]{64})\.mp3""")
    private fun storage(c: Context) = c.createDeviceProtectedStorageContext()
    private fun directory(c: Context) = File(storage(c).filesDir, "adhans")
    fun uri(c: Context): Uri = Uri.parse("content://${c.packageName}.adhan/current.mp3")

    @Synchronized
    fun preferences(c: Context): SharedPreferences {
        val device = storage(c)
        val prefs = device.getSharedPreferences("daily", Context.MODE_PRIVATE)
        if (!prefs.contains("migrated") && c.getSystemService(UserManager::class.java).isUserUnlocked) {
            // Only the rolling schedule and notification settings use "daily".
            if (device.moveSharedPreferencesFrom(c, "daily")) {
                return device.getSharedPreferences("daily", Context.MODE_PRIVATE).also {
                    it.edit().putBoolean("migrated", true).apply()
                }
            }
        }
        return prefs
    }

    private fun digest(file: File): String {
        val hash = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { stream ->
            val bytes = ByteArray(65536)
            while (true) {
                val n = stream.read(bytes)
                if (n < 0) break
                hash.update(bytes, 0, n)
            }
        }
        return hash.digest().joinToString("") { "%02x".format(it) }
    }

    // Validate a completed transfer with Android's own extractor before the
    // Dart side atomically renames the temporary file. Never trust just MIME.
    fun inspect(c: Context, id: Int, seconds: Int): String? {
        val file = File(directory(c), "$id.part")
        if (file.length() !in 8192L..33554432L) return null
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(file.path)
            if (extractor.trackCount != 1) return null
            val format = extractor.getTrackFormat(0)
            if (format.getString(MediaFormat.KEY_MIME) != MediaFormat.MIMETYPE_AUDIO_MPEG) return null
            val duration = format.getLong(MediaFormat.KEY_DURATION)
            if (duration < 1_000_000 || seconds > 0 &&
                abs(duration - seconds * 1_000_000L) > maxOf(4_000_000L, duration / 20)) return null
            extractor.selectTrack(0)
            extractor.seekTo(duration - 1_000_000, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
            if (extractor.sampleTime < duration - 3_000_000) return null
        } catch (_: Exception) {
            return null
        } finally {
            extractor.release()
        }
        return digest(file)
    }

    fun verified(c: Context, name: String): File? {
        val match = filename.matchEntire(name) ?: return null
        val file = File(directory(c), name)
        return try {
            file.takeIf { it.length() == match.groupValues[2].toLong() &&
                digest(it) == match.groupValues[3] }
        } catch (_: Exception) { null }
    }

    @Synchronized
    fun select(c: Context, name: String?): Boolean {
        if (name != null && verified(c, name) == null) return false
        check(preferences(c).edit().putString(SELECTED, name).commit())
        return true
    }

    @Synchronized
    private fun current(c: Context): File? {
        val prefs = preferences(c)
        val name = prefs.getString(SELECTED, null) ?: return null
        return verified(c, name) ?: run {
            prefs.edit().remove(SELECTED).apply()
            null
        }
    }

    @Synchronized
    fun library(c: Context): Map<String, String?> {
        val saved = preferences(c).getString(SELECTED, null)
        val selected = current(c)?.name
        return mapOf("directory" to directory(c).path, "selected" to selected,
            "damaged" to saved?.takeIf { selected == null })
    }

    fun open(c: Context): AssetFileDescriptor {
        current(c)?.let { file ->
            try {
                return AssetFileDescriptor(ParcelFileDescriptor.open(file,
                    ParcelFileDescriptor.MODE_READ_ONLY), 0, file.length())
            } catch (_: FileNotFoundException) { /* Fall through to the APK. */ }
        }
        return c.assets.openFd(ASSET)
    }
}

// A notification channel remembers its URI indefinitely. This single read-only
// endpoint resolves that URI at playback, never accepting a caller's file path.
class AdhanProvider : ContentProvider() {
    override fun onCreate() = true
    override fun getType(uri: Uri) =
        if (uri == AdhanAudio.uri(requireNotNull(context))) "audio/mpeg" else null

    override fun openAssetFile(uri: Uri, mode: String): AssetFileDescriptor {
        if (mode != "r" || getType(uri) == null) throw FileNotFoundException()
        return AdhanAudio.open(requireNotNull(context))
    }

    override fun query(uri: Uri, projection: Array<out String>?, selection: String?,
                       args: Array<out String>?, sort: String?): MatrixCursor? {
        if (getType(uri) == null) return null
        val columns = projection ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        return MatrixCursor(columns).apply {
            val row = newRow()
            for (column in columns) row.add(when (column) {
                OpenableColumns.DISPLAY_NAME, "title" -> AdhanAudio.preferences(requireNotNull(context))
                    .getString("adhanLabel", "Adhan")
                OpenableColumns.SIZE -> openAssetFile(uri, "r").use { it.length }
                "_id" -> 1
                else -> null
            })
        }
    }
    override fun delete(uri: Uri, selection: String?, args: Array<out String>?) = throw UnsupportedOperationException()
    override fun insert(uri: Uri, values: ContentValues?) = throw UnsupportedOperationException()
    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?) = throw UnsupportedOperationException()
}
