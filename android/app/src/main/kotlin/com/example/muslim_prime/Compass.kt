package app.muslimprime.study

import android.content.Context
import android.hardware.*
import io.flutter.plugin.common.EventChannel

class Compass(context: Context): EventChannel.StreamHandler, SensorEventListener {
    private val manager = context.getSystemService(SensorManager::class.java)
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val location = arguments as List<*>
        declination = GeomagneticField((location[0] as Double).toFloat(),
            (location[1] as Double).toFloat(),0f,System.currentTimeMillis()).declination
        sink = events
        val sensor = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null || !manager.registerListener(this,sensor,SensorManager.SENSOR_DELAY_UI)) {
            events.endOfStream()
        }
    }
    override fun onCancel(arguments: Any?) {
        manager.unregisterListener(this)
        sink = null
    }
    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    override fun onSensorChanged(event: SensorEvent) {
        val matrix = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(matrix,event.values)
        val angles = SensorManager.getOrientation(matrix, FloatArray(3))
        sink?.success(Math.toDegrees(angles[0].toDouble())+declination)
    }
}
