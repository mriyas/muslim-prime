package app.muslimprime.study

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import java.nio.FloatBuffer

/** Called only on MainActivity's serial voice worker. No PCM or features on disk. */
class RecitationEngine : AutoCloseable {
    private val env = OrtEnvironment.getEnvironment()
    private var session: OrtSession? = null
    fun open(path: String) {
        if (session != null) return
        OrtSession.SessionOptions().use { opts ->
            opts.setIntraOpNumThreads(3)
            opts.setInterOpNumThreads(1)
            session = env.createSession(path, opts)
        }
        try {
            // Check that the device supports all quantized operators before recording.
            check(infer(FloatArray(64 * 160)).size == 32 * 43)
            android.util.Log.i("PrimeQA", "Offline phoneme engine passed inference check")
        } catch (e: Throwable) {
            close()
            throw e
        }
    }
    fun infer(features: FloatArray): FloatArray {
        require(features.size % 160 == 0 && features.size in 320..202000)
        val shape = longArrayOf(1L, features.size / 160L, 160L)
        OnnxTensor.createTensor(env, FloatBuffer.wrap(features), shape).use { input ->
            checkNotNull(session).run(mapOf("input_features" to input)).use { result ->
                val data = (result[0] as OnnxTensor).floatBuffer
                return FloatArray(data.remaining()).also { data.get(it) }
            }
        }
    }
    override fun close() {
        session?.close()
        session = null
    }
}
