package com.yusufsuleiman.iwan

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * ودجت الشاشة الرئيسية: الصلاة الحالية/التالية والعدّاد.
 *
 * البيانات تأتي من Flutter JSON في SharedPreferences (جدول حتى
 * ١٤ يومًا + حالة التسجيل + نظام الأرقام)، وهنا يُحسب العرض
 * لحظيًا عند كل تحديث. التحديث كل دقيقة بمنبّه يعيد تسليح نفسه
 * (دقيق إن مُنح إذن الجدولة الدقيقة، وإلا غير دقيق يسمح به
 * النظام أثناء السكون)، إضافة لتحديث النظام كل ٣٠ دقيقة
 * وتحديث فوري عند تغيّر الحالة داخل التطبيق.
 */
class PrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
        scheduleNextTick(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TICK || intent.action == ACTION_REFRESH) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, PrayerWidgetProvider::class.java),
            )
            if (ids.isNotEmpty()) {
                onUpdate(context, manager, ids)
            }
        }
    }

    override fun onDisabled(context: Context) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.cancel(tickPendingIntent(context))
    }

    private fun scheduleNextTick(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(
            ComponentName(context, PrayerWidgetProvider::class.java),
        )
        if (ids.isEmpty()) return
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // بداية الدقيقة التالية + ثانية، حتى يتغيّر العدّاد فعلًا.
        val now = System.currentTimeMillis()
        val trigger = (now / 60_000 + 1) * 60_000 + 1_000
        val pending = tickPendingIntent(context)
        val exactAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarm.canScheduleExactAlarms()
        try {
            if (exactAllowed) {
                alarm.setExactAndAllowWhileIdle(AlarmManager.RTC, trigger, pending)
            } else {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC, trigger, pending)
            }
        } catch (_: SecurityException) {
            alarm.setAndAllowWhileIdle(AlarmManager.RTC, trigger, pending)
        }
    }

    private fun tickPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, PrayerWidgetProvider::class.java)
            .setAction(ACTION_TICK)
        return PendingIntent.getBroadcast(
            context, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildViews(context: Context): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_prayer)
        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        views.setOnClickPendingIntent(
            R.id.widget_root,
            PendingIntent.getActivity(
                context, 0, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ),
        )

        val data = readData(context)
        val snapshot = data?.let { computeSnapshot(it, System.currentTimeMillis()) }
        if (data == null || snapshot == null) {
            // لا تاريخين بعد: اسم التطبيق وحده في ركن البداية.
            views.setTextViewText(R.id.widget_gregorian, "إيوان")
            views.setTextViewText(R.id.widget_label, "")
            views.setTextViewText(R.id.widget_prayer_name, "افتح التطبيق")
            views.setTextViewText(
                R.id.widget_detail,
                "لتحميل مواقيت الصلاة وعرضها هنا",
            )
            views.setViewVisibility(R.id.widget_gregorian, View.VISIBLE)
            views.setViewVisibility(R.id.widget_progress, View.GONE)
            views.setViewVisibility(R.id.widget_next_line, View.GONE)
            return views
        }

        applySkyAndTheme(views, data, snapshot)
        val arabicIndic = data.optString("numerals") != "western"
        fun num(text: String) = if (arabicIndic) toArabicIndic(text) else text
        fun clock(ms: Long) = num(
            SimpleDateFormat("HH:mm", Locale.US).format(ms),
        )
        fun remaining(untilMs: Long): String {
            val diffMs = (untilMs - System.currentTimeMillis())
                .coerceAtLeast(0)
            // أقل من دقيقة لا تُعرض «٠ دقيقة».
            if (diffMs < 60_000) return "أقل من دقيقة"
            val minutes = diffMs / 60_000
            return if (minutes >= 60) {
                num("%d:%02d".format(minutes / 60, minutes % 60))
            } else {
                num(minutes.toString()) + " دقيقة"
            }
        }

        views.setTextViewText(
            R.id.widget_label,
            snapshot.hijri?.let { num(it) } ?: "إيوان",
        )
        // الميلادي في الركن المقابل للهجري؛ بيانات قديمة بلا
        // الحقل تخفيه حتى يفتح التطبيق ويكتب البيانات من جديد.
        if (snapshot.gregorian != null) {
            views.setViewVisibility(R.id.widget_gregorian, View.VISIBLE)
            views.setTextViewText(
                R.id.widget_gregorian,
                num(snapshot.gregorian),
            )
        } else {
            views.setViewVisibility(R.id.widget_gregorian, View.GONE)
        }

        if (snapshot.current != null) {
            val name = PRAYER_NAMES[snapshot.current] ?: snapshot.current
            views.setTextViewText(
                R.id.widget_prayer_name,
                if (snapshot.currentPrayed) "$name صُلّيت ✓" else "وقت صلاة $name",
            )
            views.setTextViewText(
                R.id.widget_detail,
                if (snapshot.currentPrayed) {
                    "تقبّل الله • ينتهي وقتها ${clock(snapshot.windowEnd!!)}"
                } else {
                    "متبقٍّ من وقتها ${remaining(snapshot.windowEnd!!)}" +
                        " • ينتهي ${clock(snapshot.windowEnd)}"
                },
            )
            val total = snapshot.windowEnd - snapshot.windowStart!!
            val elapsed = System.currentTimeMillis() - snapshot.windowStart
            val percent = if (total > 0) {
                (elapsed * 100 / total).toInt().coerceIn(0, 100)
            } else {
                0
            }
            views.setViewVisibility(R.id.widget_progress, View.VISIBLE)
            views.setProgressBar(R.id.widget_progress, 100, percent, false)
        } else {
            views.setTextViewText(R.id.widget_prayer_name, "الصلاة التالية")
            views.setViewVisibility(R.id.widget_progress, View.GONE)
            views.setTextViewText(
                R.id.widget_detail,
                if (snapshot.next != null && snapshot.nextTime != null) {
                    "${PRAYER_NAMES[snapshot.next]} ${clock(snapshot.nextTime)}" +
                        " • بعد ${remaining(snapshot.nextTime)}"
                } else {
                    "افتح التطبيق لتحديث المواقيت"
                },
            )
        }

        if (snapshot.current != null && snapshot.next != null &&
            snapshot.nextTime != null
        ) {
            views.setViewVisibility(R.id.widget_next_line, View.VISIBLE)
            views.setTextViewText(
                R.id.widget_next_line,
                "التالية ${PRAYER_NAMES[snapshot.next]} ${clock(snapshot.nextTime)}",
            )
        } else {
            views.setViewVisibility(R.id.widget_next_line, View.GONE)
        }
        return views
    }

    private fun readData(context: Context): JSONObject? {
        return try {
            val prefs = context.getSharedPreferences(
                "FlutterSharedPreferences", Context.MODE_PRIVATE,
            )
            val raw = prefs.getString("flutter.home_widget_data_v1", null)
                ?: return null
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    private data class Snapshot(
        val current: String?,
        val currentPrayed: Boolean,
        val windowStart: Long?,
        val windowEnd: Long?,
        val next: String?,
        val nextTime: Long?,
        val hijri: String?,
        val gregorian: String?,
        val skyPrayer: String,
        val skyProgress: Double,
    )

    private fun computeSnapshot(data: JSONObject, now: Long): Snapshot? {
        val days = data.optJSONArray("days") ?: return null
        val todayKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
        val tomorrow = Calendar.getInstance().apply {
            timeInMillis = now
            add(Calendar.DAY_OF_YEAR, 1)
        }
        val tomorrowKey =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(tomorrow.time)

        var today: JSONObject? = null
        var tomorrowDay: JSONObject? = null
        for (i in 0 until days.length()) {
            val day = days.optJSONObject(i) ?: continue
            when (day.optString("dateKey")) {
                todayKey -> today = day
                tomorrowKey -> tomorrowDay = day
            }
        }
        val todayDay = today ?: return null
        val times = todayDay.optJSONObject("times") ?: return null
        fun timeOf(day: JSONObject, prayer: String): Long? {
            val t = day.optJSONObject("times") ?: return null
            return if (t.has(prayer)) t.optLong(prayer) else null
        }
        fun windowEnd(prayer: String): Long? = when (prayer) {
            "fajr" -> timeOf(todayDay, "sunrise")
            "dhuhr" -> timeOf(todayDay, "asr")
            "asr" -> timeOf(todayDay, "maghrib")
            "maghrib" -> timeOf(todayDay, "isha")
            // العشاء نافذتها حتى فجر الغد (وقت الضرورة).
            // بعد منتصف الليل يتبدل تاريخ اليوم فتظهر التالية
            // فجرًا، وهو حدّ عرض عملي لا حدّ فوات. غياب يوم
            // الغد من الجدول: فجر اليوم +٢٤ ساعة تقديرًا.
            "isha" -> {
                val nextFajr = tomorrowDay?.let { timeOf(it, "fajr") }
                nextFajr ?: timeOf(todayDay, "fajr")?.plus(24L * 60 * 60 * 1000)
            }
            else -> null
        }

        var current: String? = null
        var windowStart: Long? = null
        var windowEndMs: Long? = null
        for (prayer in OBLIGATORY) {
            val start = timeOf(todayDay, prayer) ?: continue
            val end = windowEnd(prayer) ?: continue
            if (now >= start && now < end) {
                current = prayer
                windowStart = start
                windowEndMs = end
                break
            }
        }

        var next: String? = null
        var nextTime: Long? = null
        for (prayer in OBLIGATORY) {
            val t = times.optLong(prayer, -1)
            if (t > now) {
                next = prayer
                nextTime = t
                break
            }
        }
        if (next == null && tomorrowDay != null) {
            // يوم غد بلا فجر في الجدول: لا تالية بلا وقت،
            // فلا يسقط البناء على nextTime!!.
            val fajr = timeOf(tomorrowDay, "fajr")
            if (fajr != null) {
                next = "fajr"
                nextTime = fajr
            }
        }

        val prayed = todayDay.optJSONArray("prayed")
        var currentPrayed = false
        if (current != null && prayed != null) {
            for (i in 0 until prayed.length()) {
                if (prayed.optString(i) == current) currentPrayed = true
            }
        }

        if (current == null && next == null) return null
        // سماء القوس: الحالية بتقدّم نافذتها، وقبل الفجر معاينة
        // خيطه، وبين الشروق والظهر معاينة نهار الظهر.
        val fajrMs = timeOf(todayDay, "fajr")
        val sunriseMs = timeOf(todayDay, "sunrise")
        val dhuhrMs = timeOf(todayDay, "dhuhr")
        val (skyPrayer, skyProgress) = when {
            current != null && windowStart != null && windowEndMs != null -> {
                val total = (windowEndMs - windowStart).toDouble()
                current to if (total > 0) {
                    ((now - windowStart) / total).coerceIn(0.0, 1.0)
                } else {
                    0.0
                }
            }
            fajrMs != null && now < fajrMs -> {
                val approach =
                    (1.0 - (fajrMs - now) / 7_200_000.0).coerceIn(0.0, 1.0)
                "fajr" to approach * 0.18
            }
            sunriseMs != null && dhuhrMs != null && now < dhuhrMs -> {
                val total = (dhuhrMs - sunriseMs).toDouble()
                val t = if (total > 0) {
                    ((now - sunriseMs) / total).coerceIn(0.0, 1.0)
                } else {
                    0.0
                }
                "dhuhr" to t * 0.22
            }
            else -> "isha" to 0.5
        }
        return Snapshot(
            current = current,
            currentPrayed = currentPrayed,
            windowStart = windowStart,
            windowEnd = windowEndMs,
            next = next,
            nextTime = nextTime,
            hijri = todayDay.optString("hijri").takeIf { it.isNotEmpty() && it != "null" },
            gregorian = todayDay.optString("gregorian")
                .takeIf { it.isNotEmpty() && it != "null" },
            skyPrayer = skyPrayer,
            skyProgress = skyProgress,
        )
    }

    /** ثيم الودجت: لمسة وإطار من لوحة الثيم الداكنة (الودجت ليلية دائمًا). */
    private data class WidgetTheme(val accent: Int, val accentSoft: Int)

    private fun widgetTheme(data: JSONObject): WidgetTheme =
        when (data.optString("themeId")) {
            "andalusi" -> WidgetTheme(0xFFE07A4A.toInt(), 0xFFF0A37E.toInt())
            "layli" -> WidgetTheme(0xFFD9B36A.toInt(), 0xFFF2D492.toInt())
            "manuscript" -> WidgetTheme(0xFFB5523F.toInt(), 0xFFE3C07A.toInt())
            "violet" -> WidgetTheme(0xFFE8A2C8.toInt(), 0xFFF3B8D4.toInt())
            else -> WidgetTheme(0xFFC9A24B.toInt(), 0xFFE8C877.toInt())
        }

    private data class SkyKeyframe(
        val top: Int, val mid: Int, val horizon: Int,
        val sunX: Double, val sunY: Double, val sunOpacity: Double,
        val moonX: Double, val moonY: Double, val moonOpacity: Double,
        val stars: Double, val thread: Double, val skyline: Int,
    )

    private fun skyKeyframes(prayer: String): Pair<SkyKeyframe, SkyKeyframe> =
        when (prayer) {
            "fajr" -> SkyKeyframe(
                0xFF060D2B.toInt(), 0xFF14245A.toInt(), 0xFF43306B.toInt(),
                0.76, 0.99, 0.0, 0.30, 0.20, 0.55, 0.95, 0.07, 0xFF0A1230.toInt(),
            ) to SkyKeyframe(
                0xFF2C4F96.toInt(), 0xFF8D7BB4.toInt(), 0xFFFFB37A.toInt(),
                0.72, 0.76, 1.0, 0.26, 0.14, 0.0, 0.04, 0.34, 0xFF2A2A52.toInt(),
            )
            "dhuhr" -> SkyKeyframe(
                0xFF1F6FD0.toInt(), 0xFF55B2F2.toInt(), 0xFFCFEEFF.toInt(),
                0.56, 0.17, 1.0, 0.30, 0.20, 0.0, 0.0, 0.0, 0xFF3D6B8F.toInt(),
            ) to SkyKeyframe(
                0xFF2A63B8.toInt(), 0xFF5EA4E6.toInt(), 0xFFFFE9BB.toInt(),
                0.40, 0.27, 1.0, 0.30, 0.20, 0.0, 0.0, 0.0, 0xFF45648A.toInt(),
            )
            "asr" -> SkyKeyframe(
                0xFF3568B4.toInt(), 0xFF8FC3E8.toInt(), 0xFFFFE3A3.toInt(),
                0.36, 0.36, 1.0, 0.30, 0.20, 0.0, 0.0, 0.0, 0xFF4A5D84.toInt(),
            ) to SkyKeyframe(
                0xFF4A55A4.toInt(), 0xFFD98A63.toInt(), 0xFFFFB347.toInt(),
                0.22, 0.66, 1.0, 0.30, 0.20, 0.0, 0.02, 0.0, 0xFF3C3464.toInt(),
            )
            "maghrib" -> SkyKeyframe(
                0xFF232C63.toInt(), 0xFF8A3F70.toInt(), 0xFFFF7A3C.toInt(),
                0.21, 0.74, 1.0, 0.72, 0.22, 0.25, 0.06, 0.0, 0xFF241A44.toInt(),
            ) to SkyKeyframe(
                0xFF060D2B.toInt(), 0xFF1A2350.toInt(), 0xFF7C3550.toInt(),
                0.18, 0.99, 0.12, 0.68, 0.18, 0.8, 0.72, 0.0, 0xFF0A1230.toInt(),
            )
            else -> SkyKeyframe(
                0xFF0A1436.toInt(), 0xFF16265C.toInt(), 0xFF2C3D74.toInt(),
                0.18, 1.10, 0.0, 0.66, 0.26, 0.9, 0.8, 0.0, 0xFF070F2A.toInt(),
            ) to SkyKeyframe(
                0xFF02051A.toInt(), 0xFF080F2C.toInt(), 0xFF121C40.toInt(),
                0.18, 1.10, 0.0, 0.34, 0.16, 1.0, 1.0, 0.0, 0xFF04081E.toInt(),
            )
        }

    private fun mixColor(a: Int, b: Int, t: Double): Int {
        fun ch(shift: Int): Int {
            val av = (a shr shift) and 0xFF
            val bv = (b shr shift) and 0xFF
            return (av + (bv - av) * t).toInt().coerceIn(0, 255)
        }
        return Color.argb(ch(24), ch(16), ch(8), ch(0))
    }

    private fun lerp(a: Double, b: Double, t: Double) = a + (b - a) * t

    /** يرسم سماء الصلاة خلفيةً للودجت ويلوّن لمساتها بلون الثيم. */
    private fun applySkyAndTheme(
        views: RemoteViews,
        data: JSONObject,
        snapshot: Snapshot,
    ) {
        val theme = widgetTheme(data)
        views.setTextColor(R.id.widget_gregorian, theme.accentSoft)
        views.setTextColor(R.id.widget_label, theme.accentSoft)
        views.setInt(R.id.widget_arch, "setColorFilter", theme.accentSoft)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(
                R.id.widget_progress,
                "setProgressTintList",
                ColorStateList.valueOf(theme.accentSoft),
            )
        }
        val bitmap = renderSkyBitmap(snapshot, theme)
        views.setImageViewBitmap(R.id.widget_sky, bitmap)
    }

    private fun renderSkyBitmap(snapshot: Snapshot, theme: WidgetTheme): Bitmap {
        val w = 800
        val h = 450
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val (a, b) = skyKeyframes(snapshot.skyPrayer)
        val t = snapshot.skyProgress.coerceIn(0.0, 1.0)
        val top = mixColor(a.top, b.top, t)
        val mid = mixColor(a.mid, b.mid, t)
        val horizon = mixColor(a.horizon, b.horizon, t)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        // قصّ بزوايا مستديرة كخلفية الودجت الأصلية.
        val clip = Path().apply {
            addRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), 56f, 56f, Path.Direction.CW)
        }
        canvas.clipPath(clip)
        paint.shader = LinearGradient(
            0f, 0f, 0f, h.toFloat(),
            intArrayOf(top, mid, horizon),
            floatArrayOf(0f, 0.55f, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), paint)
        paint.shader = null

        // خيط الفجر عند الأفق.
        val thread = lerp(a.thread, b.thread, t)
        if (thread > 0.01) {
            val threadH = (thread * h).toFloat()
            paint.shader = LinearGradient(
                0f, h.toFloat(), 0f, h - threadH,
                intArrayOf(0xF2FF966E.toInt(), 0x8CFF7896.toInt(), 0x00FF7896),
                floatArrayOf(0f, 0.45f, 1f),
                Shader.TileMode.CLAMP,
            )
            canvas.drawRect(0f, h - threadH, w.toFloat(), h.toFloat(), paint)
            paint.shader = null
        }

        // نجوم حتمية المواضع.
        val stars = lerp(a.stars, b.stars, t)
        if (stars > 0.01) {
            var seed = 1234567L
            fun rnd(): Double {
                seed = (seed * 16807) % 2147483647
                return seed / 2147483647.0
            }
            for (i in 0 until 90) {
                val x = ((rnd() * 0.96 + 0.02) * w).toFloat()
                val y = ((rnd() * 0.62 + 0.03) * h).toFloat()
                val r = (1.4 + rnd() * 2.6).toFloat()
                val alpha = (stars * (0.45 + rnd() * 0.55) * 255).toInt()
                paint.color = Color.argb(alpha, 255, 255, 255)
                canvas.drawCircle(x, y, r, paint)
            }
        }

        // الشمس بتوهّجها.
        val sunOpacity = lerp(a.sunOpacity, b.sunOpacity, t)
        if (sunOpacity > 0.01) {
            val cx = (lerp(a.sunX, b.sunX, t) * w).toFloat()
            val cy = (lerp(a.sunY, b.sunY, t) * h).toFloat()
            val glowR = w * 0.34f
            paint.shader = RadialGradient(
                cx, cy, glowR,
                intArrayOf(
                    Color.argb((150 * sunOpacity).toInt(), 255, 190, 110),
                    Color.argb(0, 255, 190, 110),
                ),
                null, Shader.TileMode.CLAMP,
            )
            canvas.drawCircle(cx, cy, glowR, paint)
            paint.shader = null
            paint.color = Color.argb((255 * sunOpacity).toInt(), 255, 240, 200)
            canvas.drawCircle(cx, cy, 34f, paint)
        }

        // الهلال.
        val moonOpacity = lerp(a.moonOpacity, b.moonOpacity, t)
        if (moonOpacity > 0.01) {
            val cx = (lerp(a.moonX, b.moonX, t) * w).toFloat()
            val cy = (lerp(a.moonY, b.moonY, t) * h).toFloat()
            paint.color = Color.argb((255 * moonOpacity).toInt(), 246, 227, 172)
            canvas.drawCircle(cx, cy, 26f, paint)
            paint.color = Color.argb((255 * moonOpacity).toInt(),
                Color.red(top), Color.green(top), Color.blue(top))
            canvas.drawCircle(cx + 12f, cy - 8f, 23f, paint)
        }

        // أفق قباب ومآذن كظلال.
        paint.color = mixColor(a.skyline, b.skyline, t)
        val base = h.toFloat()
        val skyline = Path().apply {
            moveTo(0f, base)
            fun block(x0: Double, x1: Double, topY: Float) {
                lineTo((x0 * w).toFloat(), base)
                lineTo((x0 * w).toFloat(), topY)
                lineTo((x1 * w).toFloat(), topY)
                lineTo((x1 * w).toFloat(), base)
            }
            fun dome(cx: Double, half: Double, topY: Float, springY: Float) {
                lineTo(((cx - half) * w).toFloat(), base)
                lineTo(((cx - half) * w).toFloat(), springY)
                quadTo((cx * w).toFloat(), topY, ((cx + half) * w).toFloat(), springY)
                lineTo(((cx + half) * w).toFloat(), base)
            }
            fun minaret(cx: Double, topY: Float) {
                val half = 0.012f * w
                lineTo(cx.toFloat() * w - half, base)
                lineTo(cx.toFloat() * w - half, topY + 30f)
                lineTo(cx.toFloat() * w, topY)
                lineTo(cx.toFloat() * w + half, topY + 30f)
                lineTo(cx.toFloat() * w + half, base)
            }
            block(0.0, 0.10, base - 48f)
            dome(0.17, 0.07, base - 96f, base - 44f)
            block(0.24, 0.34, base - 38f)
            minaret(0.40, base - 144f)
            dome(0.52, 0.10, base - 118f, base - 48f)
            block(0.62, 0.70, base - 40f)
            minaret(0.76, base - 144f)
            dome(0.86, 0.065, base - 88f, base - 40f)
            block(0.93, 1.0, base - 44f)
            lineTo(w.toFloat(), base)
            close()
        }
        canvas.drawPath(skyline, paint)

        // حجاب تعتيم خلف النص.
        paint.shader = RadialGradient(
            w / 2f, h * 0.46f, w * 0.62f,
            intArrayOf(0x75040E24, 0x1F040E24, 0x00040E24),
            floatArrayOf(0f, 0.62f, 0.9f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), paint)
        paint.shader = null

        // إطار الثيم.
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 3f
        paint.color = theme.accent
        canvas.drawRoundRect(
            RectF(1.5f, 1.5f, w - 1.5f, h - 1.5f), 56f, 56f, paint,
        )
        return bitmap
    }


    companion object {
        const val ACTION_TICK = "com.yusufsuleiman.iwan.WIDGET_TICK"
        const val ACTION_REFRESH = "com.yusufsuleiman.iwan.WIDGET_REFRESH"

        private val OBLIGATORY = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")
        private val PRAYER_NAMES = mapOf(
            "fajr" to "الفجر",
            "sunrise" to "الشروق",
            "dhuhr" to "الظهر",
            "asr" to "العصر",
            "maghrib" to "المغرب",
            "isha" to "العشاء",
        )

        private fun toArabicIndic(text: String): String {
            val digits = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
            return text.map { if (it in '0'..'9') digits[it - '0'] else it }
                .joinToString("")
        }

        /** طلب تحديث فوري لكل الودجتات (من قناة Flutter). */
        fun requestRefresh(context: Context) {
            context.sendBroadcast(
                Intent(context, PrayerWidgetProvider::class.java)
                    .setAction(ACTION_REFRESH),
            )
        }
    }
}
