import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants.dart';
import 'quote_service.dart';

typedef PgTapHandler = void Function(String pgId);

/// Handles push notifications (new PG) and the daily quote reminder.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final QuoteService _quotes = QuoteService();

  static const int _dailyBaseId = 1000;
  static const int _dailyDays = 14;

  PgTapHandler? _onPgTap;
  String? _pendingPgId;
  bool _initialised = false;

  /// Call once from main() after Firebase.initializeApp().
  Future<void> init() async {
    if (_initialised) return;
    _initialised = true;

    tzdata.initializeTimeZones();

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _handlePgTap(response.payload);
      },
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      AppConstants.newPgChannelId,
      AppConstants.newPgChannelName,
      description: 'Alerts when a new PG is added',
      importance: Importance.high,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      AppConstants.quoteChannelId,
      AppConstants.quoteChannelName,
      description: 'Your daily motivational quote',
      importance: Importance.defaultImportance,
    ));

    // Push received while the app is open: show it ourselves.
    FirebaseMessaging.onMessage.listen(_showForegroundPush);

    // Push tapped while the app was in the background.
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handlePgTap(message.data['pgId'] as String?);
    });

    // Push tapped while the app was closed.
    final initial = await _fcm.getInitialMessage();
    if (initial != null) {
      _handlePgTap(initial.data['pgId'] as String?);
    }

    // Local notification tapped while the app was closed.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _handlePgTap(launch?.notificationResponse?.payload);
    }
  }

  /// The app registers this once it can navigate (after the first screen).
  void setPgTapHandler(PgTapHandler handler) {
    _onPgTap = handler;
    final pending = _pendingPgId;
    if (pending != null) {
      _pendingPgId = null;
      handler(pending);
    }
  }

  void _handlePgTap(String? pgId) {
    if (pgId == null || pgId.isEmpty) return;
    if (_onPgTap != null) {
      _onPgTap!(pgId);
    } else {
      _pendingPgId = pgId; // app not ready yet; open it once it is
    }
  }

  Future<void> _showForegroundPush(RemoteMessage message) async {
    final n = message.notification;
    if (n == null) return;
    await _plugin.show(
      id: message.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.newPgChannelId,
          AppConstants.newPgChannelName,
          channelDescription: 'Alerts when a new PG is added',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: message.data['pgId'] as String?,
    );
  }

  // ---------------------------------------------------------- permissions

  Future<void> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await _fcm.requestPermission();
  }

  // ------------------------------------------------------------ FCM topic

  /// All registered users (and owners) receive "new PG" pushes.
  Future<void> subscribeToAllUsers() =>
      _fcm.subscribeToTopic(AppConstants.fcmTopic);

  Future<void> unsubscribeFromAllUsers() =>
      _fcm.unsubscribeFromTopic(AppConstants.fcmTopic);

  // --------------------------------------------------- daily quote (local)

  /// Schedules the next 14 days of quote notifications at 8:00 AM.
  /// Works without internet. Call it every time the app opens.
  Future<void> scheduleDailyQuotes() async {
    await cancelDailyQuotes();

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    final mode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final now = DateTime.now();
    for (var i = 0; i < _dailyDays; i++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: i));
      final fireAt = DateTime(day.year, day.month, day.day,
          AppConstants.quoteHour, AppConstants.quoteMinute);
      if (!fireAt.isAfter(now)) continue; // skip times already passed

      await _plugin.zonedSchedule(
        id: _dailyBaseId + i,
        title: 'Quote of the day',
        body: _quotes.quoteForDate(day),
        // Same instant as the phone's local time (stored as UTC).
        scheduledDate: tz.TZDateTime.from(fireAt, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            AppConstants.quoteChannelId,
            AppConstants.quoteChannelName,
            channelDescription: 'Your daily motivational quote',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: mode,
      );
    }
  }

  Future<void> cancelDailyQuotes() async {
    for (var i = 0; i < _dailyDays; i++) {
      await _plugin.cancel(id: _dailyBaseId + i);
    }
  }

  /// Shows today's quote immediately (handy for your demo video).
  Future<void> showQuoteNow() async {
    await _plugin.show(
      id: 999,
      title: 'Quote of the day',
      body: _quotes.todayQuote,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.quoteChannelId,
          AppConstants.quoteChannelName,
          channelDescription: 'Your daily motivational quote',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }
}