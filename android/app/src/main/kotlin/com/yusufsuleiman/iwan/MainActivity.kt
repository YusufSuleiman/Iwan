package com.yusufsuleiman.iwan

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
