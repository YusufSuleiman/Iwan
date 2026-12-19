package com.yusufsuleiman.iwan

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    // مستمع بوصلة القبلة النشط (يُسجَّل عند الاشتراك فقط).
    private var compassListener: SensorEventListener? = null
    private var sensorManager: SensorManager? = null
    // نتيجة منتقي ملفات النسخة الاحتياطية المنتظرة (حفظ أو فتح).
    private var pendingBackupResult: MethodChannel.Result? = null
    private var pendingBackupContent: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // طلب تحديث فوري لودجت الشاشة الرئيسية عند تغيّر الحالة
        // داخل التطبيق (تسجيل صلاة، تغيير موقع أو أرقام).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.yusufsuleiman.iwan/widget",
        ).setMethodCallHandler { call, result ->
            if (call.method == "refresh") {
                PrayerWidgetProvider.requestRefresh(this)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        // بوصلة القبلة: اتجاه الجهاز من الشمال المغناطيسي عبر
        // مستشعر متجه الدوران، أو المغناطيسي مع التسارع احتياطيًا.
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.yusufsuleiman.iwan/compass",
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                startCompass(events)
            }

            override fun onCancel(arguments: Any?) {
                stopCompass()
            }
        })
        // النسخ الاحتياطي عبر منتقي ملفات أندرويد (SAF): المستخدم
        // يختار مكان الحفظ أو ملف الاستيراد بنفسه، دون إذن تخزين.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.yusufsuleiman.iwan/backup",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "save" -> {
                    if (pendingBackupResult != null) {
                        result.error("busy", "عملية ملف جارية", null)
                        return@setMethodCallHandler
                    }
                    pendingBackupResult = result
                    pendingBackupContent = call.argument<String>("content") ?: ""
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(
                            Intent.EXTRA_TITLE,
                            call.argument<String>("fileName")
                                ?: "iwan-backup.json",
                        )
                    }
                    startActivityForResult(intent, REQUEST_SAVE_BACKUP)
                }
                "open" -> {
                    if (pendingBackupResult != null) {
                        result.error("busy", "عملية ملف جارية", null)
                        return@setMethodCallHandler
                    }
                    pendingBackupResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf("application/json", "text/plain"),
                        )
                    }
                    startActivityForResult(intent, REQUEST_OPEN_BACKUP)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startCompass(events: EventChannel.EventSink) {
        stopCompass()
        val manager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        sensorManager = manager
        val rotation = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val magnetic = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        val accelerometer = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (rotation == null && (magnetic == null || accelerometer == null)) {
            events.error("unavailable", "لا مستشعر بوصلة في هذا الجهاز", null)
            return
        }
        var gravity: FloatArray? = null
        var geomagnetic: FloatArray? = null
        var lastSent = -1
        fun send(azimuthDegrees: Double, accuracy: Int) {
            val rounded = ((azimuthDegrees + 360) % 360).roundToInt() % 360
            // إرسال عند تغيّر الدرجة فقط، حتى لا تُغرق الواجهة.
            if (rounded == lastSent) return
            lastSent = rounded
            events.success(
                mapOf("heading" to rounded.toDouble(), "accuracy" to accuracy),
            )
        }
        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                val rotationMatrix = FloatArray(9)
                val orientation = FloatArray(3)
                when (event.sensor.type) {
                    Sensor.TYPE_ROTATION_VECTOR -> {
                        SensorManager.getRotationMatrixFromVector(
                            rotationMatrix, event.values,
                        )
                        SensorManager.getOrientation(rotationMatrix, orientation)
                        send(
                            Math.toDegrees(orientation[0].toDouble()),
                            event.accuracy,
                        )
                    }
                    Sensor.TYPE_ACCELEROMETER -> gravity = event.values.clone()
                    Sensor.TYPE_MAGNETIC_FIELD -> geomagnetic = event.values.clone()
                }
                val g = gravity
                val m = geomagnetic
                if (rotation == null && g != null && m != null &&
                    SensorManager.getRotationMatrix(rotationMatrix, null, g, m)
                ) {
                    SensorManager.getOrientation(rotationMatrix, orientation)
                    send(Math.toDegrees(orientation[0].toDouble()), event.accuracy)
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }
        compassListener = listener
        val delay = SensorManager.SENSOR_DELAY_UI
        if (rotation != null) {
            manager.registerListener(listener, rotation, delay)
        } else {
            manager.registerListener(listener, magnetic, delay)
            manager.registerListener(listener, accelerometer, delay)
        }
    }

    private fun stopCompass() {
        val listener = compassListener ?: return
        sensorManager?.unregisterListener(listener)
        compassListener = null
    }

    override fun onDestroy() {
        stopCompass()
        super.onDestroy()
    }

    @Deprecated("منتقي ملفات SAF بنتيجة نشاط كلاسيكية")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_SAVE_BACKUP &&
            requestCode != REQUEST_OPEN_BACKUP
        ) {
            return
        }
        val result = pendingBackupResult ?: return
        pendingBackupResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            // ألغى المستخدم الاختيار.
            pendingBackupContent = null
            result.success(if (requestCode == REQUEST_SAVE_BACKUP) false else null)
            return
        }
        try {
            if (requestCode == REQUEST_SAVE_BACKUP) {
                val content = pendingBackupContent ?: ""
                pendingBackupContent = null
                contentResolver.openOutputStream(uri, "wt")?.use { out ->
                    out.write(content.toByteArray(Charsets.UTF_8))
                } ?: throw IllegalStateException("no output stream")
                result.success(true)
            } else {
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val buffer = ByteArray(MAX_BACKUP_BYTES + 1)
                    var total = 0
                    while (total < buffer.size) {
                        val read = input.read(buffer, total, buffer.size - total)
                        if (read < 0) break
                        total += read
                    }
                    if (total > MAX_BACKUP_BYTES) {
                        result.error("too_large", "الملف كبير جدًا", null)
                        return
                    }
                    buffer.copyOf(total)
                } ?: throw IllegalStateException("no input stream")
                result.success(String(bytes, Charsets.UTF_8))
            }
        } catch (e: Exception) {
            pendingBackupContent = null
            result.error("io", e.message, null)
        }
    }

    companion object {
        private const val REQUEST_SAVE_BACKUP = 4101
        private const val REQUEST_OPEN_BACKUP = 4102

        // يوافق maxBackupBytes في جانب Dart.
        private const val MAX_BACKUP_BYTES = 20 * 1024 * 1024
    }
}
