package com.vapomarkt.chickenmanager

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL = "com.vapomarkt.chickenmanager/widget"
        const val PREFS_NAME = "chickenmanager_widget_prefs"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                when (call.method) {
                    "updateWidget" -> {
                        val eggsToday = call.argument<Int>("eggsToday") ?: 0
                        val activeFlock = call.argument<Int>("activeFlock") ?: 0
                        val dueTasks = call.argument<Int>("dueTasks") ?: 0
                        val withdrawalActive = call.argument<Boolean>("withdrawalActive") ?: false
                        val dateIso = call.argument<String>("dateIso") ?: ""

                        prefs.edit()
                            .putInt("eggsToday", eggsToday)
                            .putInt("activeFlock", activeFlock)
                            .putInt("dueTasks", dueTasks)
                            .putBoolean("withdrawalActive", withdrawalActive)
                            .putString("dateIso", dateIso)
                            .apply()

                        val intent = Intent(this, EggCounterWidgetProvider::class.java).apply {
                            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            val ids = AppWidgetManager.getInstance(application)
                                .getAppWidgetIds(
                                    ComponentName(application, EggCounterWidgetProvider::class.java)
                                )
                            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                        }
                        sendBroadcast(intent)
                        result.success(null)
                    }

                    "consumePendingEggs" -> {
                        val todayIso = call.argument<String>("dateIso") ?: ""
                        val savedDate = prefs.getString("pendingEggsDate", "") ?: ""
                        val pending = if (savedDate == todayIso) {
                            prefs.getInt("pendingEggs", 0)
                        } else {
                            0
                        }
                        prefs.edit()
                            .putInt("pendingEggs", 0)
                            .putString("pendingEggsDate", todayIso)
                            .apply()
                        result.success(pending)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
