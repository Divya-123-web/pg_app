import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:pg_app/models/pg_model.dart';

import 'quote_service.dart';

/// Sends data to the Android home-screen widget.
class WidgetService {
  // Must match the Kotlin class name we create in the widget step.
  static const String _androidWidgetName = 'PgWidgetProvider';

  static const String _quoteKey = 'widget_quote';
  static const String _latestPgKey = 'widget_latest_pg';

  final QuoteService _quotes = QuoteService();

  /// Saves today's quote (and the latest PG, if any) and refreshes the widget.
  /// Never throws: a widget problem must not break the app.
  Future<void> refresh({PgModel? latestPg}) async {
    try {
      await HomeWidget.saveWidgetData<String>(_quoteKey, _quotes.todayQuote);

      final pgText = latestPg == null
          ? ''
          : 'Latest PG: ${latestPg.name} - ${latestPg.rentText}';
      await HomeWidget.saveWidgetData<String>(_latestPgKey, pgText);

      await HomeWidget.updateWidget(androidName: _androidWidgetName);
    } catch (e) {
      debugPrint('Widget update skipped: $e');
    }
  }
}