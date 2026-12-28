package app.muslimprime.study

import android.app.Activity
import android.content.*
import android.content.res.AssetFileDescriptor
import android.database.MatrixCursor
import android.net.Uri
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.FileNotFoundException

private const val ROOT = "flutter_assets/assets/stickers/"
private data class Pack(val id: String, val name: String, val emoji: String,
                        val animated: Boolean, val labels: List<String>) {
    val tray = "$id.png"
    fun file(index: Int) = "${id}_$index.webp"
}

private fun Context.packs(): List<Pack> {
    val data = JSONArray(assets.open(ROOT + "packs.json").bufferedReader().use { it.readText() })
    return List(data.length()) { i ->
        val p = data.getJSONObject(i)
        val labels = p.getJSONArray("labels")
        Pack(p.getString("id"), p.getString("name"), p.getString("emoji"),
            p.getBoolean("animated"), List(labels.length()) { labels.getString(it) })
    }
}

class StickerProvider : ContentProvider() {
    private val packs by lazy { requireNotNull(context).packs() }
    override fun onCreate() = true

    override fun query(uri: Uri, projection: Array<out String>?, selection: String?,
                       selectionArgs: Array<out String>?, sortOrder: String?): MatrixCursor {
        val path = uri.pathSegments
        val id = path.getOrNull(1)
        if (path.firstOrNull() == "metadata" && path.size <= 2) {
            val rows = MatrixCursor(arrayOf("sticker_pack_identifier", "sticker_pack_name",
                "sticker_pack_publisher", "sticker_pack_icon", "android_play_store_link",
                "ios_app_download_link", "sticker_pack_publisher_email", "sticker_pack_publisher_website",
                "sticker_pack_privacy_policy_website", "sticker_pack_license_agreement_website",
                "image_data_version", "whatsapp_will_not_cache_stickers", "animated_sticker_pack"))
            for (p in packs) if (id == null || id == p.id) {
                rows.addRow(arrayOf<Any>(p.id, p.name, "Muslim Prime", p.tray,
                    "", "", "", "", "", "", "1", 0, if (p.animated) 1 else 0))
            }
            return rows
        }
        require(path.size == 2 && path[0] == "stickers")
        val rows = MatrixCursor(arrayOf("sticker_file_name", "sticker_emoji", "sticker_accessibility_text"))
        packs.find { it.id == id }?.let { p ->
            p.labels.forEachIndexed { i, label -> rows.addRow(arrayOf(p.file(i), p.emoji, label)) }
        }
        return rows
    }

    // Only serve the named pack's own files, even for encoded paths.
    private fun asset(uri: Uri): String {
        val path = uri.pathSegments
        if (path.size == 3 && path[0] == "stickers_asset") {
            val pack = packs.find { it.id == path[1] }
            if (pack != null && (path[2] == pack.tray ||
                    pack.labels.indices.any { pack.file(it) == path[2] })) return path[2]
        }
        throw FileNotFoundException()
    }

    override fun openAssetFile(uri: Uri, mode: String): AssetFileDescriptor {
        if (mode != "r") throw FileNotFoundException()
        return requireNotNull(context).assets.openFd(ROOT + asset(uri))
    }

    override fun getType(uri: Uri): String {
        val type = uri.pathSegments.firstOrNull()
        if (type == "stickers_asset") return if (asset(uri).endsWith(".png")) "image/png" else "image/webp"
        require(type == "metadata" || type == "stickers")
        val kind = if (type == "metadata" && uri.pathSegments.size == 2) "item" else "dir"
        return "vnd.android.cursor.$kind/vnd.${uri.authority}.$type"
    }

    override fun delete(uri: Uri, selection: String?, args: Array<out String>?) = throw UnsupportedOperationException()
    override fun insert(uri: Uri, values: ContentValues?) = throw UnsupportedOperationException()
    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?) = throw UnsupportedOperationException()
}

class StickerImport(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object { const val REQUEST = 7321 }
    private var pending: MethodChannel.Result? = null

    @Suppress("DEPRECATION")
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "add") return result.notImplemented()
        if (pending != null) return result.error("busy", null, null)
        val pack = activity.packs().find { it.id == call.arguments } ?: return result.error("pack", null, null)
        val intent = Intent("com.whatsapp.intent.action.ENABLE_STICKER_PACK")
            .putExtra("sticker_pack_id", pack.id)
            .putExtra("sticker_pack_authority", activity.packageName + ".stickers")
            .putExtra("sticker_pack_name", pack.name)
        for (app in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            try {
                activity.startActivityForResult(intent.setPackage(app), REQUEST)
                pending = result
                return
            } catch (_: ActivityNotFoundException) { continue }
        }
        result.error("missing", null, null)
    }

    fun receive(code: Int, data: Intent?) {
        val result = pending ?: return
        pending = null
        if (code == Activity.RESULT_OK) result.success(true)
        else if (data?.hasExtra("validation_error") == true) result.error("validation", null, null)
        else result.success(false)
    }
}
