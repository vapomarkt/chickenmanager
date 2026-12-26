package com.vapomarkt.chickenmanager

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class EggCounterWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_ADD_EGG = "com.vapomarkt.chickenmanager.ACTION_ADD_EGG"
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_ADD_EGG) {
            val prefs = context.getSharedPreferences(MainActivity.PREFS_NAME, Context.MODE_PRIVATE)
            val todayIso = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
            val storedDate = prefs.getString("dateIso", "")
            val currentEggs = if (storedDate == todayIso) prefs.getInt("eggsToday", 0) else 0
            val pendingDate = prefs.getString("pendingEggsDate", "")
            val pending = if (pendingDate == todayIso) prefs.getInt("pendingEggs", 0) else 0

            prefs.edit()
                .putString("dateIso", todayIso)
                .putInt("eggsToday", currentEggs + 1)
                .putString("pendingEggsDate", todayIso)
                .putInt("pendingEggs", pending + 1)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, EggCounterWidgetProvider::class.java)
            )
            onUpdate(context, manager, ids)
        }
    }

    private fun updateAppWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int
    ) {
        val prefs = context.getSharedPreferences(MainActivity.PREFS_NAME, Context.MODE_PRIVATE)
        val todayIso = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val storedDate = prefs.getString("dateIso", "")
        val eggsToday = if (storedDate == todayIso) prefs.getInt("eggsToday", 0) else 0
        val activeFlock = prefs.getInt("activeFlock", 0)
        val dueTasks = prefs.getInt("dueTasks", 0)
        val withdrawal = prefs.getBoolean("withdrawalActive", false)

        val views = RemoteViews(context.packageName, R.layout.widget_egg_counter)
        views.setTextViewText(R.id.widget_eggs_count, "$eggsToday Eier heute")
        val sub = if (withdrawal) {
            "ACHTUNG: Eier-Wartezeit aktiv!"
        } else {
            "$activeFlock Tiere • $dueTasks Aufgaben fällig"
        }
        views.setTextViewText(R.id.widget_subtitle, sub)

        // Tap "+1 Ei" button increments directly offline without opening the app
        val addIntent = Intent(context, EggCounterWidgetProvider::class.java).apply {
            action = ACTION_ADD_EGG
        }
        val addPending = PendingIntent.getBroadcast(
            context,
            101,
            addIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_add_egg_btn, addPending)

        // Tap widget body opens ChickenManager app
        val openIntent = Intent(context, MainActivity::class.java)
        val openPending = PendingIntent.getActivity(
            context,
            102,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, openPending)

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }
}
