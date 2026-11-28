package io.github.rahulsh21.calculator

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class CalculatorWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, widgetIds: IntArray) {
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val launch = PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        for (id in widgetIds) {
            val views = RemoteViews(context.packageName, R.layout.calculator_widget)
            views.setOnClickPendingIntent(R.id.calculator_widget, launch)
            manager.updateAppWidget(id, views)
        }
    }
}
