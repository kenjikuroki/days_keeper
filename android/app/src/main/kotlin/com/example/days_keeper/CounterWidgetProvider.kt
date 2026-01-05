package com.example.days_keeper

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class CounterWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                // Flutterから送られたデータを取り出す
                val title = widgetData.getString("title", "No Data")
                val days = widgetData.getString("days", "0")
                val label = widgetData.getString("label", "DAYS")

                // XMLのIDにセットする
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_days, days)
                setTextViewText(R.id.widget_label, label)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
