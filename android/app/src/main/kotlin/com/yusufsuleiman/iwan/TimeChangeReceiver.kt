package com.yusufsuleiman.iwan

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.GeneratedPluginRegistrant

/**
 * يعيد جدولة تذكيرات الصلاة عند تغيّر المنطقة الزمنية أو ضبط
 * ساعة الجهاز أو تغيّر التاريخ، دون فتح التطبيق.
 *
 * الإشعارات المجدولة لحظات مطلقة محسوبة بالمنطقة القديمة؛
 * إعادة تسجيلها كما هي (كما يفعل مستقبِل الإقلاع) لا تصلحها.
 * لذلك نشغّل محرك Flutter في الخلفية ليعيد التخطيط كاملًا
 * من الإعدادات والمواقيت والسجلات بالوقت الجديد.
 */
class TimeChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        val appContext = context.applicationContext
        val engine = FlutterEngine(appContext)
        var finished = false
        fun finish() {
            if (finished) return
            finished = true
            try {
                engine.destroy()
            } catch (_: Exception) {
            }
            pending.finish()
        }
        // مهلة قصوى حتى لا يعلّق مستقبِل البث إن علّق Dart.
        Handler(Looper.getMainLooper()).postDelayed({ finish() }, TIMEOUT_MS)
        try {
            GeneratedPluginRegistrant.registerWith(engine)
            MethodChannel(
                engine.dartExecutor.binaryMessenger,
                "com.yusufsuleiman.iwan/time_change",
            ).setMethodCallHandler { call, result ->
                if (call.method == "done") {
                    result.success(null)
                    finish()
                } else {
                    result.notImplemented()
                }
            }
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(appContext)
            loader.ensureInitializationComplete(appContext, null)
            val entrypoint = DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "timeChangeRescheduleEntrypoint",
            )
            engine.dartExecutor.executeDartEntrypoint(entrypoint)
        } catch (_: Exception) {
            finish()
        }
    }

    companion object {
        private const val TIMEOUT_MS = 30_000L
    }
}
