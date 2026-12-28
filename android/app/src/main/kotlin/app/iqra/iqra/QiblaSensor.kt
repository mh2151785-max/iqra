package app.iqra.iqra

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import android.view.WindowManager

/**
 * The phone's own heading, from the fused rotation vector.
 *
 * The app used to read the magnetometer itself and take atan2 of the raw field
 * in the phone's own frame, which is the heading only while the phone lies
 * perfectly flat: held at a reading angle - the way a man holds it to pray - it
 * was 20 to 40 degrees out, by a different amount for every direction. The
 * rotation vector is the platform's own fusion of accelerometer, gyroscope and
 * magnetometer, already in the world frame, so tilt is not the app's problem any
 * more.
 *
 * It also reports its own accuracy, which matters more than smoothing: a compass
 * that says it does not know is worth more than one that is confidently wrong.
 * The values match SensorManager.SENSOR_STATUS_*: 0 unreliable, 1 low, 2 medium,
 * 3 high.
 */
class QiblaSensor(private val ctx: Context) : SensorEventListener {
    private val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val sensor: Sensor? = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val rot = FloatArray(9)
    private val remapped = FloatArray(9)
    private val orient = FloatArray(3)

    @Volatile private var azimuth = -1.0
    @Volatile private var accuracy = -1

    fun start() {
        sensor?.let { sm.registerListener(this, it, SensorManager.SENSOR_DELAY_UI) }
    }

    fun stop() {
        sm.unregisterListener(this)
    }

    /** The latest reading. azimuth is -1 until the first sample. */
    fun read(): Map<String, Any> = mapOf(
        "azimuth" to azimuth,
        "accuracy" to accuracy,
        "has" to (sensor != null),
    )

    override fun onSensorChanged(e: SensorEvent) {
        SensorManager.getRotationMatrixFromVector(rot, e.values)
        // The rotation vector is in the device's own axes. When the screen is
        // turned, the axes the app draws in are not the device's, so the frame
        // is remapped to match - otherwise the heading is 90 degrees out in
        // landscape.
        val r = rotation()
        val m = when (r) {
            Surface.ROTATION_90 -> {
                SensorManager.remapCoordinateSystem(
                    rot, SensorManager.AXIS_Z, SensorManager.AXIS_MINUS_X, remapped
                )
                remapped
            }
            Surface.ROTATION_180 -> {
                SensorManager.remapCoordinateSystem(
                    rot, SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y, remapped
                )
                remapped
            }
            Surface.ROTATION_270 -> {
                SensorManager.remapCoordinateSystem(
                    rot, SensorManager.AXIS_MINUS_Z, SensorManager.AXIS_X, remapped
                )
                remapped
            }
            else -> rot
        }
        SensorManager.getOrientation(m, orient)
        azimuth = (Math.toDegrees(orient[0].toDouble()) + 360.0) % 360.0
        accuracy = e.accuracy
    }

    override fun onAccuracyChanged(s: Sensor?, a: Int) {
        accuracy = a
    }

    private fun rotation(): Int {
        val wm = ctx.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        return if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
            ctx.display?.rotation ?: Surface.ROTATION_0
        } else {
            @Suppress("DEPRECATION")
            wm.defaultDisplay.rotation
        }
    }
}
