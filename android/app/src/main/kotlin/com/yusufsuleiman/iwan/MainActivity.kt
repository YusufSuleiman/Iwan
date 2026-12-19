package com.yusufsuleiman.iwan

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
    }
}
