package app.muslimprime.study

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.abs

class MainActivity : FlutterActivity() {
    private val stickers by lazy { StickerImport(this) }
    private val labels by lazy { LabelScan(this) }
    private val stories by lazy { VerseStories(this) }

    @Deprecated("Activity delegation for system camera and file chooser")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        if (requestCode == LabelScan.REQUEST) labels.receive(resultCode, data)
        else if (requestCode == StickerImport.REQUEST) stickers.receive(resultCode, data)
        else super.onActivityResult(requestCode, resultCode, data)
    }

    private val adhanWorker = Executors.newSingleThreadExecutor()
    private fun openAlertSettings(exact: Boolean): Boolean {
        val app = Uri.parse("package:$packageName")
        val details = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app)
        val target = when {
            exact && Build.VERSION.SDK_INT >= 31 ->
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, app)
            !exact && Build.VERSION.SDK_INT >= 26 ->
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            else -> details
        }
        // Some manufacturers omit the app-specific settings activity.
        for (intent in listOf(target, details, Intent(Settings.ACTION_SETTINGS))) {
            try {
                startActivity(intent)
                return true
            } catch (_: ActivityNotFoundException) {
                continue
            } catch (_: SecurityException) {
                continue
            }
        }
        return false
    }

    private var alerts: MethodChannel.Result? = null
    private var recitation: RecitationEngine? = null
    private val worker = Executors.newSingleThreadExecutor()
    // Keep model access serial, independently of the blocking microphone loop.
    private val phoneWorker = Executors.newSingleThreadExecutor()
    private data class Preview(val id: Int, val pcm: ShortArray, val end: Int)
    @Volatile private var phonePreview: Preview? = null
    @Volatile private var recordingId = 0
    @Volatile private var listening = false
    private var tts: TextToSpeech? = null
    private var ready = false
    private var fallback: TextToSpeech? = null
    private var backupReady = false

    private fun localVoice(player: TextToSpeech?, language: String) =
        player?.voices?.filter { it.locale.language == language &&
            !it.isNetworkConnectionRequired && "notInstalled" !in it.features }?.maxByOrNull { it.quality }

    private fun backupLanguage(lang: String): Boolean {
        val engine = fallback ?: return false
        if (!backupReady) return false
        val locale = java.util.Locale.forLanguageTag(lang)
        return engine.isLanguageAvailable(locale) >= TextToSpeech.LANG_AVAILABLE
    }

    @Volatile private var peak = 0
    @Volatile private var lastSample = 0L
    private var prompt: MethodChannel.Result? = null
    private var promptId=0
    private fun finishPrompt(ok:Boolean) {
        val reply = prompt ?: return
        prompt = null
        reply.success(ok)
    }
    private fun stopAudio() {
        finishPrompt(false)
        tts?.stop()
        fallback?.stop()
    }
    private var permission: MethodChannel.Result? = null
    private external fun generateAnswer(path: String, prompt: ByteArray): ByteArray?
    private external fun transcribe(path: String, language: String, pcm: ShortArray): ByteArray?

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "prime/stickers").setMethodCallHandler(stickers)
        MethodChannel(engine.dartExecutor.binaryMessenger, "prime/stories").setMethodCallHandler(stories)
        io.flutter.plugin.common.EventChannel(engine.dartExecutor.binaryMessenger,
            "prime/compass").setStreamHandler(Compass(this))
        MethodChannel(engine.dartExecutor.binaryMessenger, "prime/daily").setMethodCallHandler { call, result ->
            when (call.method) {
                "mapsIdentity" -> result.success(mapsIdentity())
                "placeName" -> lookupPlaceName(call, result)
                "scanLabel" -> labels.start(call.arguments == true, result)
                "reading" -> {
                    val flag = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.arguments == true || call.arguments == "repeat") window.addFlags(flag) else window.clearFlags(flag)
                    result.success(null)
                }
                "adhanLibrary", "inspectAdhan", "verifyAdhan", "selectAdhan" -> adhanWorker.execute {
                    try {
                        val value = when (call.method) {
                            "adhanLibrary" -> AdhanAudio.library(this)
                            "inspectAdhan" -> AdhanAudio.inspect(this, call.argument<Int>("id")!!,
                                call.argument<Int>("seconds")!!)
                            "verifyAdhan" -> AdhanAudio.verified(this, call.arguments as String) != null
                            else -> AdhanAudio.select(this, call.arguments as String?)
                        }
                        runOnUiThread { result.success(value) }
                    } catch (_: Exception) {
                        runOnUiThread { result.error("adhan", null, null) }
                    }
                }
                "sync" -> {
                    AdhanAudio.preferences(this).edit().putString("events",call.argument<String>("events"))
                        .putString("openPrime", call.argument<String>("openPrime"))
                        .putString("adhanLabel", call.argument<String>("adhanLabel"))
                        .putString("stopLabel", call.argument<String>("stopLabel"))
                        .putString("remindersLabel", call.argument<String>("remindersLabel"))
                        .putBoolean("sound",call.argument<Boolean>("sound") == true).apply()
                    PrayerReceiver.refresh(this)
                    result.success(PrayerReceiver.exact(this))
                }
                "exact", "notificationSettings" -> result.success(openAlertSettings(call.method == "exact"))
                "alarmStatus" -> result.success(PrayerReceiver.status(this))
                "testAdhan" -> result.success(PrayerReceiver.testAdhan(this, call.arguments as String))
                "stopTestAdhan" -> result.success(PrayerReceiver.stopTest(this))
                "enable" -> {
                    if (android.os.Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        if (alerts != null) result.success(false) else {
                            alerts = result
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS),905)
                        }
                    } else result.success(getSystemService(android.app.NotificationManager::class.java).areNotificationsEnabled())
                }
                else -> result.notImplemented()
            }
        }
        tts = TextToSpeech(this) { ready = it == TextToSpeech.SUCCESS }
        if (packageManager.queryIntentServices(android.content.Intent(TextToSpeech.Engine.INTENT_ACTION_TTS_SERVICE).setPackage("com.reecedunn.espeak"), 0).isNotEmpty()) {
            fallback = TextToSpeech(this, { backupReady = it == TextToSpeech.SUCCESS }, "com.reecedunn.espeak")
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "prime/voice").setMethodCallHandler { call, result ->
            val language = (call.arguments as? Map<*, *>)?.get("lang") as? String ?: "en"
            when (call.method) {
                "micLevel" -> result.success(
                    if (listening && android.os.SystemClock.elapsedRealtime()-lastSample < 600) peak else -1
                )
                "phonePreview" -> {
                    // Published samples are never overwritten. Only copy the most recent
                    // 2.4 seconds when Flutter has finished the previous inference.
                    val frame = phonePreview
                    if (!listening || frame == null || frame.id != recordingId || frame.end <= (call.arguments as Int)) {
                        result.success(null)
                    } else {
                        val start = maxOf(0, minOf(frame.end, frame.pcm.size) - 38400)
                        val bytes = java.nio.ByteBuffer.allocate((minOf(frame.end, frame.pcm.size) - start) * 2)
                            .order(java.nio.ByteOrder.LITTLE_ENDIAN)
                        bytes.asShortBuffer().put(frame.pcm, start, bytes.capacity() / 2)
                        result.success(listOf(frame.end, bytes.array()))
                    }
                }
                "openPhones", "capturePhones", "inferPhones", "closePhones" -> {
                    if (call.method == "capturePhones") {
                        stopAudio()
                        phonePreview = null
                        if (call.arguments == true || call.arguments == "repeat") window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        lastSample=0L
                        recordingId++
                        listening = true
                    }
                    val id = recordingId
                    val executor = if (call.method == "capturePhones") worker else phoneWorker
                    executor.execute {
                        try {
                            val value: Any? = when (call.method) {
                                "openPhones" -> {
                                    val engine = recitation ?: RecitationEngine().also { recitation = it }
                                    engine.open(call.arguments as String)
                                    true
                                }
                                "capturePhones" -> {
                                    val samples = capture(id, call.arguments == true, call.arguments == "repeat")
                                    val bytes = java.nio.ByteBuffer.allocate(samples.size * 2)
                                        .order(java.nio.ByteOrder.LITTLE_ENDIAN)
                                    bytes.asShortBuffer().put(samples)
                                    bytes.array()
                                }
                                "inferPhones" -> checkNotNull(recitation).infer(call.arguments as FloatArray)
                                else -> { recitation?.close(); recitation = null; null }
                            }
                            runOnUiThread { result.success(value) }
                        } catch (e: Throwable) {
                            if (call.method != "capturePhones") android.util.Log.e("PrimeQA", "Phoneme engine failure", e)
                            runOnUiThread { result.error(call.method, null, null) }
                        } finally {
                            if (call.method == "capturePhones") runOnUiThread {
                                if (recordingId == id) {
                                    if (call.arguments == true || call.arguments == "repeat") window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                                    phonePreview = null
                                    listening = false
                                }
                            }
                        }
                    }
                }
                "prepareAnswers" -> {
                    try {
                        System.loadLibrary("answers")
                        android.util.Log.i("PrimeQA", "Verified local model and loaded offline generator")
                        result.success(true)
                    } catch (e: LinkageError) {
                        result.error("native", e.message, null)
                    }
                }
                "generate" -> {
                    val file = call.argument<String>("path")!!
                    val prompt = call.argument<String>("prompt")!!.toByteArray(Charsets.UTF_8)
                    worker.execute {
                        try {
                            System.loadLibrary("answers")
                            val bytes = generateAnswer(file, prompt)
                            val text = bytes?.let { String(it, Charsets.UTF_8) }
                            runOnUiThread { result.success(text) }
                        } catch (e: Throwable) {
                            runOnUiThread { result.error("qa", e.message, null) }
                        }
                    }
                }
                "permission" -> {
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        permission = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 904)
                    }
                }
                "stop" -> { listening = false; stopAudio(); result.success(null) }
                "listen", "check" -> {
                    stopAudio()
                    val file = call.argument<String>("path")!!
                    val check = call.method == "check"
                    listening = !check
                    worker.execute {
                        try {
                            System.loadLibrary("prime")
                            val samples = if (check) ShortArray(16000) else capture()
                            val bytes = transcribe(file, language, samples) ?: error("Model unavailable")
                            val text = String(bytes, Charsets.UTF_8).trim()
                            runOnUiThread { result.success(text) }
                        } catch (e: Throwable) {
                            runOnUiThread { result.error("voice", e.message, null) }
                        } finally { listening = false }
                    }
                }
                "diagnostics" -> result.success("ready=$ready fallback=$backupReady engines=${tts?.engines?.map{it.name}} locales=${fallback?.availableLanguages?.map{it.language}?.filter{it in listOf("ml","en","ar")}}")
                "voices" -> result.success(listOf("en","ml","ar").filter {
                    (ready && localVoice(tts,it) != null) || backupLanguage(it)
                })
                "speak", "synthesizeTest", "sayWord" -> {
                    stopAudio()
                    val player = if (ready && localVoice(tts,language) != null) tts else if (backupReady) fallback else null
                    val local = localVoice(player,language)
                    val selected = when {
                        player == null -> false
                        player == fallback && backupLanguage(language) -> player.setLanguage(java.util.Locale.forLanguageTag(language)) >= 0
                        local != null -> player.setVoice(local) == TextToSpeech.SUCCESS
                        else -> false
                    }
                    if (player == null || !selected) {
                        result.error("missing", "Offline voice unavailable", null)
                    } else if (call.method == "sayWord") {
                        val tag="word-${++promptId}"
                        prompt=result
                        player.setOnUtteranceProgressListener(object:android.speech.tts.UtteranceProgressListener(){
                            override fun onStart(id:String) {}
                            private fun complete(id:String, ok:Boolean) {
                                runOnUiThread {
                                    if(id==tag && prompt===result) {
                                        player.setOnUtteranceProgressListener(null)
                                        finishPrompt(ok)
                                    }
                                }
                            }
                            override fun onDone(id:String)=complete(id,true)
                            override fun onError(id:String)=complete(id,false)
                            override fun onStop(id:String,interrupted:Boolean)=complete(id,false)
                        })
                        if(player.speak(call.argument<String>("text")!!,TextToSpeech.QUEUE_FLUSH,null,tag)!=TextToSpeech.SUCCESS)finishPrompt(false)
                    } else if (call.method == "synthesizeTest") {
                        val file = java.io.File.createTempFile("speech", ".wav", cacheDir)
                        player.setOnUtteranceProgressListener(object : android.speech.tts.UtteranceProgressListener() {
                            override fun onStart(id: String) {}
                            override fun onDone(id: String) {
                                val size = file.length()
                                file.delete()
                                player.setOnUtteranceProgressListener(null)
                                runOnUiThread { result.success(size) }
                            }
                            override fun onError(id: String) {
                                file.delete()
                                player.setOnUtteranceProgressListener(null)
                                runOnUiThread { result.error("voice","Cannot synthesize",null) }
                            }
                        })
                        if (player.synthesizeToFile(call.argument<String>("text")!!,null,file,"test") != TextToSpeech.SUCCESS) {
                            file.delete()
                            result.error("voice","Cannot synthesize",null)
                        }
                    } else {
                        player.stop()
                        val parts = call.argument<String>("text")!!.chunked(3000)
                        val ok = parts.withIndex().all { (i, part) ->
                            player.speak(part, TextToSpeech.QUEUE_ADD, null, "reading$i") == TextToSpeech.SUCCESS
                        }
                        result.success(ok)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("MissingPermission")
    private fun capture(id: Int? = null, continuous: Boolean = false, repeat: Boolean = false): ShortArray {
        val min = AudioRecord.getMinBufferSize(16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        val mic = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,16000,
            AudioFormat.CHANNEL_IN_MONO,AudioFormat.ENCODING_PCM_16BIT,maxOf(min,8192))
        val pcm = ShortArray(if (continuous) 38400 else 16000*25)
        val block = ShortArray(1600)
        var count = 0
        var lastVoice = 0
        try {
            mic.startRecording()
            while (listening && (id == null || id == recordingId) && (continuous || count < pcm.size)) {
                if (continuous) {
                    val n = mic.read(block, 0, block.size)
                    if (n <= 0) error("Recording failed")
                    peak=(0 until n).maxOf { abs(block[it].toInt()) }
                    lastSample=android.os.SystemClock.elapsedRealtime()
                    val kept = minOf(count, pcm.size - n)
                    if (count + n > pcm.size) pcm.copyInto(pcm, 0, pcm.size - kept)
                    block.copyInto(pcm, kept, 0, n)
                    count += n
                    if ((0 until n).count { abs(block[it].toInt()) > 450 } > 24) lastVoice = count
                    // Publish a little trailing silence to settle the last phones.
                    // A breath never closes the recorder or starts a new session.
                    if (count >= 8000 && lastVoice > 0 && count-lastVoice <= 8000 && id != null && id == recordingId) {
                        phonePreview = Preview(id, pcm.copyOf(minOf(count, pcm.size)), count)
                    }
                    continue
                }
                val n = mic.read(pcm,count,minOf(1600,pcm.size-count))
                if (n <= 0) error("Recording failed")
                if (repeat) {
                    peak=(count until count+n).maxOf { abs(pcm[it].toInt()) }
                    lastSample=android.os.SystemClock.elapsedRealtime()
                }
                if ((count until count+n).count { abs(pcm[it].toInt()) > 450 } > 24) lastVoice=count+n
                count += n
                if (id != null && id == recordingId && count >= 8000 && lastVoice == count) {
                    phonePreview = Preview(id, pcm, count)
                }
                if (lastVoice > 0 && count-lastVoice > (if (repeat) 11520 else 24000)) break
                if (repeat && lastVoice == 0 && count>6400) {
                    pcm.copyInto(pcm, 0, count-4800, count)
                    count=4800
                }
                if (lastVoice == 0 && count > 128000) break
            }
            mic.stop()
        } finally { mic.release() }
        if (continuous || (repeat && lastVoice==0)) return ShortArray(0)
        if (lastVoice == 0 || count < 5000) error("No speech")
        return pcm.copyOf(count)
    }
    override fun onRequestPermissionsResult(code: Int, names: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code,names,grants)
        if (code == VerseStories.SAVE_PERMISSION) {
            stories.onSavePermission(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            return
        }
        if (code == 905) {
            alerts?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            alerts = null
            return
        }
        if (code == 904) {
            permission?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            permission = null
        }
    }
    override fun onPause() { listening = false; stopAudio(); super.onPause() }
    override fun onDestroy() {
        adhanWorker.shutdown()
        stories.cancel()
        listening=false
        phoneWorker.execute { recitation?.close() }
        phoneWorker.shutdown()
        worker.shutdown()
        tts?.shutdown()
        fallback?.shutdown()
        super.onDestroy()
    }
}
