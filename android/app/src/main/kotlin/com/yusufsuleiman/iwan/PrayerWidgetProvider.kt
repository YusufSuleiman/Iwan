package com.yusufsuleiman.iwan

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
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

        val arabicIndic = data.optString("numerals") != "western"
        fun num(text: String) = if (arabicIndic) toArabicIndic(text) else text
        fun clock(ms: Long) = num(
            SimpleDateFormat("HH:mm", Locale.US).format(ms),
        )
        fun remaining(untilMs: Long): String {
            val minutes = ((untilMs - System.currentTimeMillis()) / 60_000)
                .coerceAtLeast(0)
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
                if (snapshot.next != null) {
                    "${PRAYER_NAMES[snapshot.next]} ${clock(snapshot.nextTime!!)}" +
                        " • بعد ${remaining(snapshot.nextTime)}"
                } else {
                    "افتح التطبيق لتحديث المواقيت"
                },
            )
        }

        if (snapshot.current != null && snapshot.next != null) {
            views.setViewVisibility(R.id.widget_next_line, View.VISIBLE)
            views.setTextViewText(
                R.id.widget_next_line,
                "التالية ${PRAYER_NAMES[snapshot.next]} ${clock(snapshot.nextTime!!)}",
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
            "isha" -> Calendar.getInstance().apply {
                timeInMillis = now
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                add(Calendar.DAY_OF_YEAR, 1)
            }.timeInMillis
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
            next = "fajr"
            nextTime = timeOf(tomorrowDay, "fajr")
        }

        val prayed = todayDay.optJSONArray("prayed")
        var currentPrayed = false
        if (current != null && prayed != null) {
            for (i in 0 until prayed.length()) {
                if (prayed.optString(i) == current) currentPrayed = true
            }
        }

        if (current == null && next == null) return null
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
        )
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
