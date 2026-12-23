package com.example.finlix

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max

/**
 * Widget layar utama "Aman dipakai hari ini".
 *
 * Aplikasi mengirim angka mentah lewat [save]; jatah hari ini dihitung di sini supaya tetap benar
 * saat hari berganti tanpa aplikasi dibuka. Rumusnya sama dengan `DailyAllowance` di sisi Dart.
 */
class FinlixWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = build(context)
        for (id in ids) manager.updateAppWidget(id, views)
    }

    companion object {
        private const val PREFS = "finlix_widget"

        fun save(context: Context, data: Map<*, *>) {
            val editor = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            for ((key, value) in data) editor.putString(key.toString(), value?.toString())
            editor.apply()

            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, FinlixWidget::class.java))
            if (ids.isEmpty()) return
            val views = build(context)
            for (id in ids) manager.updateAppWidget(id, views)
        }

        private fun build(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.finlix_widget)
            views.setOnClickPendingIntent(R.id.widget_root, open(context, null))
            views.setOnClickPendingIntent(R.id.widget_add, open(context, "add"))

            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            fun text(key: String, fallback: Int) = p.getString(key, null) ?: context.getString(fallback)
            fun number(key: String) = p.getString(key, null)?.toDoubleOrNull() ?: 0.0
            fun date(key: String): LocalDate? =
                try {
                    LocalDate.parse(p.getString(key, null) ?: "")
                } catch (e: Exception) {
                    null
                }
            fun show(title: String, amount: String, note: String, shiba: Int, bad: Boolean) {
                views.setTextViewText(R.id.widget_title, title)
                views.setTextViewText(if (bad) R.id.widget_amount_bad else R.id.widget_amount, amount)
                views.setViewVisibility(R.id.widget_amount, if (bad) View.GONE else View.VISIBLE)
                views.setViewVisibility(R.id.widget_amount_bad, if (bad) View.VISIBLE else View.GONE)
                views.setTextViewText(R.id.widget_note, note)
                views.setImageViewResource(R.id.widget_shiba, shiba)
            }

            val today = LocalDate.now()
            val end = date("periodEnd")
            val safe = text("labelSafe", R.string.widget_safe)
            if (end == null || !today.isBefore(end)) {
                show(safe, "–", text("labelStale", R.string.widget_stale), R.drawable.widget_shiba_calm, false)
                return views
            }
            if (p.getString("hide", null) == "true") {
                show(safe, "•••••", text("labelHidden", R.string.widget_hidden), R.drawable.widget_shiba_calm, false)
                return views
            }

            val budget = number("budget")
            val spent = number("spentInPeriod")
            val spentToday = if (date("day") == today) number("spentToday") else 0.0
            val daysLeft = max(1L, ChronoUnit.DAYS.between(today, end))
            val atStartOfDay = budget - number("reserved") - (spent - spentToday)
            val left = max(0.0, atStartOfDay) / daysLeft - spentToday
            val overBudget = spent > budget
            val overToday = !overBudget && left < 0

            val idr = p.getString("idr", null) != "false"
            val note =
                if (daysLeft == 1L) {
                    text("labelLastDay", R.string.widget_last_day)
                } else {
                    text("labelDays", R.string.widget_days).replace("{n}", daysLeft.toString())
                }
            when {
                overBudget -> show(
                    text("labelOverBudget", R.string.widget_over_budget),
                    money(spent - budget, idr), note, R.drawable.widget_shiba_worried, true,
                )
                overToday -> show(
                    text("labelOverToday", R.string.widget_over_today),
                    money(abs(left), idr), note, R.drawable.widget_shiba_worried, true,
                )
                else -> show(
                    safe, money(left, idr), note,
                    if (spentToday == 0.0) R.drawable.widget_shiba_happy else R.drawable.widget_shiba_calm,
                    false,
                )
            }
            return views
        }

        private fun open(context: Context, action: String?): PendingIntent {
            val intent = Intent(context, MainActivity::class.java)
                .setAction(if (action == null) Intent.ACTION_MAIN else "com.example.finlix.$action")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (action != null) intent.putExtra(MainActivity.EXTRA_ACTION, action)
            return PendingIntent.getActivity(
                context,
                if (action == null) 0 else 1,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        /** Sama dengan `AppFormatters.formatCurrency`. */
        private fun money(value: Double, idr: Boolean): String =
            if (idr) {
                "Rp " + DecimalFormat("#,##0", DecimalFormatSymbols(Locale.forLanguageTag("id-ID"))).format(value)
            } else {
                "$" + DecimalFormat("#,##0.00", DecimalFormatSymbols(Locale.US)).format(value)
            }
    }
}
