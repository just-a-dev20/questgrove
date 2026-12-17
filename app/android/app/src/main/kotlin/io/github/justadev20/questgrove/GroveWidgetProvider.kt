package io.github.justadev20.questgrove

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Shows what the app saved last. A new day without a visit shows a hint, not yesterday's quests. */
class GroveWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        fun text(key: String) = widgetData.getString(key, null).orEmpty()

        val day = text("day")
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val message =
            when (day) {
                "" -> context.getString(R.string.widget_empty)
                today -> ""
                else -> text("stale")
            }

        val views = RemoteViews(context.packageName, R.layout.grove_widget)
        val showsQuests = message.isEmpty()
        views.setViewVisibility(R.id.quests, if (showsQuests) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.message, if (showsQuests) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.message, message)
        views.setTextViewText(
            R.id.streak,
            if (showsQuests) "${text("streak")} ${text("streakLabel")}"
            else context.getString(R.string.app_name),
        )
        views.setTextViewText(R.id.progress, if (showsQuests) text("progress") else "")
        views.setTextViewText(
            R.id.footer,
            listOf(text("level"), text("league")).filter { it.isNotEmpty() }.joinToString(" · "),
        )
        for ((i, ids) in rows.withIndex()) {
            val (row, check, label) = ids
            val quest = text("quest$i")
            val done = text("done$i").isNotEmpty()
            views.setViewVisibility(row, if (quest.isEmpty()) View.GONE else View.VISIBLE)
            views.setImageViewResource(
                check,
                if (done) R.drawable.quest_done else R.drawable.quest_open,
            )
            views.setTextViewText(label, quest)
            val color = if (done) R.color.dim else R.color.ink
            if (Build.VERSION.SDK_INT >= 31) {
                // Follows the dark theme without waiting for the next update.
                views.setColor(label, "setTextColor", color)
            } else {
                views.setTextColor(label, context.getColor(color))
            }
            views.setContentDescription(
                label,
                if (done) "$quest, ${context.getString(R.string.done)}" else quest,
            )
        }
        views.setOnClickPendingIntent(
            android.R.id.background,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
        )
        appWidgetManager.updateAppWidget(appWidgetIds, views)
    }

    private companion object {
        val rows =
            listOf(
                Triple(R.id.quest0, R.id.check0, R.id.text0),
                Triple(R.id.quest1, R.id.check1, R.id.text1),
                Triple(R.id.quest2, R.id.check2, R.id.text2),
            )
    }
}
