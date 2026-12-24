package app.muslimprime.study

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.graphics.ImageDecoder
import android.os.Build
import android.provider.MediaStore
import androidx.core.content.FileProvider
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** The camera only receives a grant for this temporary file. */
class LabelScan(private val host: Activity) {
    companion object { const val REQUEST = 7092 }
    private var callback: MethodChannel.Result? = null
    private val file = File(host.cacheDir, "label_scan/capture.jpg")
    private var capture: Uri? = null

    fun start(camera: Boolean, reply: MethodChannel.Result) {
        if (callback != null) {
            reply.error("busy", null, null)
            return
        }
        callback = reply
        try {
            file.parentFile?.mkdirs()
            file.delete()
            val request = if (camera) {
                val target = FileProvider.getUriForFile(host, host.packageName + ".labelscan", file)
                capture = target
                Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                    putExtra(MediaStore.EXTRA_OUTPUT, target)
                    clipData = ClipData.newRawUri("label", target)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                }
            } else Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
            }
            host.startActivityForResult(request, REQUEST)
        } catch (_: Exception) { finish(null, true, "open") }
    }

    fun receive(code: Int, data: Intent?) {
        if (code != Activity.RESULT_OK || callback == null) return finish(null)
        if (capture != null && file.length() == 0L) capture = null
        val uri = capture ?: data?.data
        if (uri == null || uri.scheme != "content") return finish(null, true)
        Thread {
            try {
                val image = if (Build.VERSION.SDK_INT >= 28) {
                    val source = ImageDecoder.createSource(host.contentResolver, uri)
                    val bitmap = ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                        decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                        val side = maxOf(info.size.width, info.size.height)
                        decoder.setTargetSampleSize(maxOf(1, side / 1800))
                    }
                    InputImage.fromBitmap(bitmap, 0)
                } else InputImage.fromFilePath(host.applicationContext, uri)
                val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                recognizer.process(image).addOnCompleteListener { task ->
                    recognizer.close()
                    if (task.isSuccessful) finish(task.result.text) else finish(null, true)
                }
            } catch (_: Exception) { host.runOnUiThread { finish(null, true) } }
        }.start()
    }
    private fun finish(text: String?, failed: Boolean = false, code: String = "scan") {
        file.delete()
        capture = null
        val reply = callback
        callback = null
        if (failed) reply?.error(code, null, null) else reply?.success(text)
    }
}
