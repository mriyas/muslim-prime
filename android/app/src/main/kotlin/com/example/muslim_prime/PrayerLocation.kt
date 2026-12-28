package app.muslimprime.study

import android.content.Context
import android.content.pm.PackageManager
import android.location.Address
import android.location.Geocoder
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest
import java.util.Locale
import kotlin.concurrent.thread

// Google Maps checks these headers against the key's Android app restrictions.
@Suppress("DEPRECATION")
internal fun Context.mapsIdentity(): Map<String, String>? = runCatching {
    val signatures = if (Build.VERSION.SDK_INT >= 28) {
        packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
            .signingInfo?.apkContentsSigners
    } else {
        packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES).signatures
    }
    val cert = signatures?.firstOrNull() ?: return null
    val fingerprint = MessageDigest.getInstance("SHA-1").digest(cert.toByteArray())
        .joinToString("") { "%02X".format(it) }
    mapOf("X-Android-Package" to packageName, "X-Android-Cert" to fingerprint)
}.getOrNull()

// Builds without a Maps key use the geocoder provided by the device.
@Suppress("DEPRECATION")
internal fun Context.lookupPlaceName(call: MethodCall, result: MethodChannel.Result) {
    val lat = call.argument<Double>("lat")!!
    val lon = call.argument<Double>("lon")!!
    val locale = Locale.forLanguageTag(call.argument<String>("language")!!)
    fun label(address: Address?): String? = address?.run {
        listOfNotNull(subLocality, locality ?: subAdminArea, adminArea, countryName)
            .filter { it.isNotBlank() }.distinct().joinToString(", ")
            .ifEmpty { getAddressLine(0) }
    }

    try {
        if (!Geocoder.isPresent()) return result.success(null)
        val geocoder = Geocoder(applicationContext, locale)
        if (Build.VERSION.SDK_INT >= 33) {
            geocoder.getFromLocation(lat, lon, 1, object : Geocoder.GeocodeListener {
                override fun onGeocode(addresses: List<Address>) {
                    result.success(label(addresses.firstOrNull()))
                }
                override fun onError(errorMessage: String?) = result.success(null)
            })
        } else {
            thread(name = "PrayerLocation") {
                result.success(runCatching {
                    label(geocoder.getFromLocation(lat, lon, 1)?.firstOrNull())
                }.getOrNull())
            }
        }
    } catch (_: Exception) {
        result.success(null)
    }
}
