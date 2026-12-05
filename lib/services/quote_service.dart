import '../core/constants.dart';

class QuoteService {
  /// The quote for a given date (defaults to today).
  /// Same date -> same quote, for every user and every owner.
  String quoteForDate([DateTime? date]) {
    final d = date ?? DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final daysSinceStart = day.difference(DateTime(2024, 1, 1)).inDays;
    final index = daysSinceStart % kQuotes.length;
    return kQuotes[index];
  }

  String get todayQuote => quoteForDate();

  /// Tomorrow's quote (handy when scheduling the next notification).
  String get tomorrowQuote =>
      quoteForDate(DateTime.now().add(const Duration(days: 1)));
}