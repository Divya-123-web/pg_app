package com.example.pg_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class PgWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.pg_widget).apply {

                // Tapping anywhere on the widget opens the app.
                val openApp = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java
                )
                setOnClickPendingIntent(R.id.widget_root, openApp)

                // Values saved by Flutter (WidgetService.refresh).
                val quote = widgetData.getString("widget_quote", null)
                    ?: "Open PG Finder to see today's quote."
                val latestPg = widgetData.getString("widget_latest_pg", null)
                    ?: "No PG added yet"

                setTextViewText(R.id.widget_quote, quote)
                setTextViewText(R.id.widget_latest_pg, latestPg)
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}