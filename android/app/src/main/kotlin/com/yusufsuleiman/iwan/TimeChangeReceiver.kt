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
import java.io.File
import java.io.RandomAccessFile
import java.nio.channels.FileChannel
import java.nio.channels.FileLock
import java.nio.channels.OverlappingFileLockException

/**
 * يعيد جدولة تذكيرات الصلاة عند تغيّر المنطقة الزمنية أو ضبط
 * ساعة الجهاز أو تغيّر التاريخ أو إقلاع الجهاز أو استبدال
 * الحزمة، دون فتح التطبيق. الإقلاع بعد إطفاء أطول من أفق
 * التخطيط (سبعة أيام) لا يترك مجدولًا صالحًا يعيد مستقبِل
 * الإضافة تسجيله، فإعادة التخطيط الكاملة وحدها تعيد
 * التذكيرات.
 *
 * الإشعارات المجدولة لحظات مطلقة محسوبة بالمنطقة القديمة؛
 * إعادة تسجيلها كما هي (كما يفعل مستقبِل الإقلاع) لا تصلحها.
 * لذلك نشغّل محرك Flutter في الخلفية ليعيد التخطيط كاملًا
 * من الإعدادات والمواقيت والسجلات بالوقت الجديد.
 *
 * التسلسل: بثّان متقاربان (منطقة زمنية ثم ضبط ساعة مثلًا)
 * لا يشغّلان محركين معًا فتتداخل إعادة جدولة كلٍّ منهما
 * إلغاءً وجدولةً وحفظًا. داخل العملية تحرس حالة ساكنة
 * التشغيل الواحد وتُجمَّع البثوث الواصلة أثناءه في إعادة
 * تشغيل واحدة بعده بالبيانات الأحدث، وبين العمليات يحرس
 * قفل ملف (FileChannel) التشغيل كله. وجانب Dart يسلّسل
 * الجدولة نفسها بقفل ملف يشمل واجهة التطبيق أيضًا
 * (reschedule_lock.dart).
 */
class TimeChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        val appContext = context.applicationContext
        synchronized(stateLock) {
            if (running) {
                // تشغيل جارٍ قد يكون بدأ قبل هذا البث فلا يرى
                // وقته الجديد؛ نُبقي البث منتظرًا لإعادة تشغيل
                // واحدة بعده بدل محرك ثانٍ متزامن.
                queued.add(pending)
                queuedContext = appContext
                return
            }
            running = true
        }
        startRun(appContext, listOf(pending))
    }

    /**
     * تشغيل واحد: انتظار قفل الملف (دون حجب الخيط الرئيسي)
     * ثم محرك Flutter، وتحرير مضمون للقفل وإنهاء كل البثوث
     * المنتظرة عند الاكتمال أو المهلة أو أي استثناء.
     */
    private fun startRun(
        appContext: Context,
        pendings: List<BroadcastReceiver.PendingResult>,
    ) {
        val handler = Handler(Looper.getMainLooper())
        var finished = false
        var engine: FlutterEngine? = null
        var lockFile: RandomAccessFile? = null
        var fileLock: FileLock? = null
        var timeoutRunnable: Runnable? = null
        var lockRetryRunnable: Runnable? = null

        fun releaseFileLock() {
            try {
                fileLock?.release()
            } catch (_: Exception) {
            }
            fileLock = null
            try {
                lockFile?.close()
            } catch (_: Exception) {
            }
            lockFile = null
        }

        fun finish() {
            if (finished) return
            finished = true
            timeoutRunnable?.let { handler.removeCallbacks(it) }
            lockRetryRunnable?.let { handler.removeCallbacks(it) }
            try {
                engine?.destroy()
            } catch (_: Exception) {
            }
            engine = null
            releaseFileLock()
            for (pending in pendings) {
                try {
                    pending.finish()
                } catch (_: Exception) {
                }
            }
            // بثوث وصلت أثناء التشغيل تستحق إعادة واحدة
            // بالبيانات الأحدث؛ وإلا انتهت السلسلة.
            val nextPendings: List<BroadcastReceiver.PendingResult>
            val nextContext: Context?
            synchronized(stateLock) {
                if (queued.isEmpty()) {
                    running = false
                    nextPendings = emptyList()
                    nextContext = null
                } else {
                    nextPendings = queued.toList()
                    queued.clear()
                    nextContext = queuedContext
                    queuedContext = null
                }
            }
            if (nextContext != null && nextPendings.isNotEmpty()) {
                startRun(nextContext, nextPendings)
            } else if (nextPendings.isNotEmpty()) {
                // لا سياق (لا يحدث عمليًا): لا نعلّق البثوث.
                synchronized(stateLock) { running = false }
                for (pending in nextPendings) {
                    try {
                        pending.finish()
                    } catch (_: Exception) {
                    }
                }
            }
        }

        fun startEngine() {
            try {
                val created = FlutterEngine(appContext)
                engine = created
                GeneratedPluginRegistrant.registerWith(created)
                MethodChannel(
                    created.dartExecutor.binaryMessenger,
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
                created.dartExecutor.executeDartEntrypoint(entrypoint)
            } catch (_: Exception) {
                finish()
            }
        }

        // مهلة قصوى للتشغيل كله (انتظار القفل + المحرك) حتى
        // لا يعلّق مستقبِل البث إن علّق Dart أو حامل القفل.
        timeoutRunnable = Runnable { finish() }
        handler.postDelayed(timeoutRunnable!!, TIMEOUT_MS)

        // محاولة قفل غير حاجبة تُعاد دوريًا: tryLock على
        // الخيط الرئيسي لحظي، والانتظار بين المحاولات عبر
        // Handler فلا تجميد للواجهة إن كان التطبيق مفتوحًا.
        val lockDeadline = System.currentTimeMillis() + LOCK_WAIT_MS
        fun tryAcquireAndStart() {
            if (finished) return
            val acquired = try {
                val file = File(appContext.filesDir, LOCK_FILE_NAME)
                val raf = RandomAccessFile(file, "rw")
                val channel: FileChannel = raf.channel
                val lock = try {
                    channel.tryLock()
                } catch (_: OverlappingFileLockException) {
                    // حامل في العملية نفسها (قفل لم يُحرَّر من
                    // تشغيل سابق شاذ): نعامله كحامل آخر وننتظر.
                    null
                }
                if (lock == null) {
                    raf.close()
                    false
                } else {
                    lockFile = raf
                    fileLock = lock
                    true
                }
            } catch (_: Exception) {
                // تعذّر فتح ملف القفل أصلًا: نكمل دون قفل بدل
                // إلغاء إعادة جدولة يحتاجها تغيّر الوقت،
                // والتسلسل داخل العملية وقفل Dart قائمان.
                true
            }
            if (acquired) {
                startEngine()
            } else if (System.currentTimeMillis() < lockDeadline) {
                lockRetryRunnable = Runnable { tryAcquireAndStart() }
                handler.postDelayed(lockRetryRunnable!!, LOCK_RETRY_MS)
            } else {
                // حامل آخر لم يحرّر خلال المهلة: إكمال دون قفل
                // خير من فقدان إعادة الجدولة، وقفل Dart ما زال
                // يسلّسل الجدولة نفسها بين المحركين.
                startEngine()
            }
        }
        try {
            tryAcquireAndStart()
        } catch (_: Exception) {
            finish()
        }
    }

    companion object {
        private const val TIMEOUT_MS = 30_000L
        private const val LOCK_WAIT_MS = 20_000L
        private const val LOCK_RETRY_MS = 250L
        private const val LOCK_FILE_NAME = "time_change_reschedule.lock"

        // حالة التسلسل داخل العملية؛ كل وصول إليها تحت
        // stateLock لأن onReceive وfinish قد يأتيان من
        // خيوط مختلفة (قناة المنصة تنادي على الرئيسي عادة،
        // لكن لا نعتمد على ذلك).
        private val stateLock = Any()
        private var running = false
        private val queued = mutableListOf<BroadcastReceiver.PendingResult>()
        private var queuedContext: Context? = null
    }
}
