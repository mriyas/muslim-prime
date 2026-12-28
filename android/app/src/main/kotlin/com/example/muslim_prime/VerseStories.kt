package app.muslimprime.study

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.core.content.FileProvider
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.transformer.*
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

@androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
class VerseStories(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var encoder: Transformer? = null
    @Volatile private var progress = 0
    private var partial: File? = null
    private val directory get() = File(activity.cacheDir, "stories")

    fun cancel() {
        encoder?.cancel()
        encoder = null
        partial?.delete()
        partial = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "progress") return result.success(progress)
        if (encoder != null) return result.error("busy", null, null)
        try {
            when (call.method) {
                "export" -> export(call, result)
                "share", "save" -> {
                    val file = File(call.argument<String>("path")!!)
                    require(file.parentFile == directory && file.isFile)
                    if (call.method == "save") return save(file, result)
                    val uri = FileProvider.getUriForFile(activity, activity.packageName + ".labelscan", file)
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "video/mp4"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    share(send, call.argument<String>("target"))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            cancel()
            result.error("video", e.message, null)
        }
    }

    companion object { const val SAVE_PERMISSION = 906 }
    private var pendingSave: Pair<File, MethodChannel.Result>? = null

    fun onSavePermission(granted: Boolean) {
        val (file, result) = pendingSave ?: return
        pendingSave = null
        if (granted) copyToGallery(file, result)
        else result.error("permission", "Storage permission denied", null)
    }

    private fun save(file: File, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 29 &&
            activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
            if (pendingSave != null) return result.error("busy", null, null)
            pendingSave = file to result
            activity.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), SAVE_PERMISSION)
        } else copyToGallery(file, result)
    }

    @Suppress("DEPRECATION")
    private fun copyToGallery(file: File, result: MethodChannel.Result) {
        val resolver = activity.applicationContext.contentResolver
        kotlin.concurrent.thread(name = "VerseGallery") {
            val media = MediaStore.Video.Media.EXTERNAL_CONTENT_URI
            val folder = Environment.DIRECTORY_MOVIES + "/Muslim Prime"
            val name = "MuslimPrime-" + file.name
            try {
                val values = ContentValues().apply {
                    put(MediaStore.Video.Media.DISPLAY_NAME, name)
                    put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                    if (Build.VERSION.SDK_INT >= 29) {
                        put(MediaStore.Video.Media.RELATIVE_PATH, folder)
                        put(MediaStore.Video.Media.IS_PENDING, 1)
                    } else {
                        val dir = File(Environment.getExternalStorageDirectory(), folder)
                        check(dir.isDirectory || dir.mkdirs())
                        put(MediaStore.Video.Media.DATA, File(dir, name).absolutePath)
                    }
                }
                val uri = checkNotNull(resolver.insert(media, values))
                try {
                    checkNotNull(resolver.openOutputStream(uri)).use { out ->
                        file.inputStream().use { input -> check(input.copyTo(out) == file.length()) }
                    }
                    values.clear()
                    if (Build.VERSION.SDK_INT >= 29) values.put(MediaStore.Video.Media.IS_PENDING, 0)
                    else values.put(MediaStore.Video.Media.SIZE, file.length())
                    check(resolver.update(uri, values, null, null) == 1)
                } catch (e: Exception) {
                    resolver.delete(uri, null, null)
                    throw e
                }
                result.success(null)
            } catch (e: Exception) {
                result.error("save", e.message, null)
            }
        }
    }

    private fun share(send: Intent, target: String?) {
        val packages = when (target) {
            "whatsapp" -> listOf("com.whatsapp", "com.whatsapp.w4b")
            "facebook" -> listOf("com.facebook.katana", "com.facebook.lite")
            "instagram" -> listOf("com.instagram.android")
            else -> emptyList()
        }
        for (name in packages) {
            try {
                activity.startActivity(Intent(send).setPackage(name))
                return
            } catch (_: ActivityNotFoundException) {
                // The requested app may be absent or unable to accept MP4 files.
            }
        }
        activity.startActivity(Intent.createChooser(send, null))
    }

    private fun export(call: MethodCall, result: MethodChannel.Result) {
        progress = 0
        val frames = call.argument<List<String>>("overlays")!!
        val starts = call.argument<List<Int>>("starts")!!
        val durationMs = call.argument<Int>("durationMs")!!
        require(durationMs > 0 && starts.size == frames.size && starts.first() == 0)
        // Apply to the complete composition so the clock continues past each
        // 30-second background boundary. Decode only the current caption.
        val captions = object : BitmapOverlay() {
            private var current = -1
            private lateinit var bitmap: Bitmap

            override fun getBitmap(presentationTimeUs: Long): Bitmap {
                val ms = (presentationTimeUs.coerceAtLeast(0) / 1000).toInt()
                progress = (ms * 100L / durationMs).coerceAtMost(99).toInt()
                val match = starts.binarySearch(ms)
                val index = if (match >= 0) match else -match - 2
                if (index != current) {
                    bitmap = requireNotNull(BitmapFactory.decodeFile(frames[index]))
                    current = index
                }
                return bitmap
            }
        }
        val overlay = OverlayEffect(listOf(captions))
        val asset = FlutterInjector.instance().flutterLoader()
            .getLookupKeyForAsset(call.argument<String>("asset")!!)
        // The non-looping audio sequence sets the exact composition duration.
        val background = EditedMediaItem.Builder(MediaItem.fromUri("asset:///$asset"))
            .setRemoveAudio(true).build()
        val audio = call.argument<List<String>>("audio")!!.map { path ->
            EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(File(path)))).build()
        }
        val composition = Composition.Builder(
            EditedMediaItemSequence.withVideoFrom(listOf(background))
                .buildUpon().setIsLooping(true).build(),
            EditedMediaItemSequence.withAudioFrom(audio)
        ).setEffects(Effects(emptyList(), listOf(overlay))).build()
        directory.mkdirs()
        val now = System.currentTimeMillis()
        directory.listFiles()?.filter { now - it.lastModified() > 86400000L }?.forEach { it.delete() }
        val output = File(directory, "verse-$now.mp4")
        partial = output
        val transformer = Transformer.Builder(activity)
            .setVideoMimeType(MimeTypes.VIDEO_H264)
            .setAudioMimeType(MimeTypes.AUDIO_AAC)
            .addListener(object : Transformer.Listener {
                override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                    encoder = null
                    partial = null
                    result.success(output.path)
                }
                override fun onError(composition: Composition, exportResult: ExportResult, exportException: ExportException) {
                    encoder = null
                    cancel()
                    result.error("export", exportException.message, null)
                }
            }).build()
        encoder = transformer
        transformer.start(composition, output.path)
    }
}
