import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';

/// DEMO ONLY: sends the "new PG" push from the app itself using a
/// service-account key bundled in assets.
/// In production this must be a Cloud Function, never a key in the app.
class PushSender {
  PushSender._();
  static final PushSender instance = PushSender._();

  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/firebase.messaging',
  ];

  /// Returns true only if FCM accepted the message.
  Future<bool> sendNewPg({
    required String pgId,
    required String pgName,
    required String rentText,
  }) async {
    AuthClient? client;
    try {
      final raw = await rootBundle.loadString('assets/service_account.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final projectId = json['project_id'] as String;

      client = await clientViaServiceAccount(
        ServiceAccountCredentials.fromJson(json),
        _scopes,
      );

      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
      );

      final body = jsonEncode({
        'message': {
          'topic': 'all_users',
          'notification': {
            'title': 'New PG added',
            'body': '$pgName - $rentText',
          },
          'data': {'pgId': pgId},
          'android': {
            'priority': 'HIGH',
            'notification': {
              'channel_id': 'new_pg_channel',
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            },
          },
        },
      });

      final res = await client.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (res.statusCode == 200) return true;
      debugPrint('Push failed: ${res.statusCode} ${res.body}');
      return false;
    } catch (e) {
      debugPrint('Push error: $e');
      return false;
    } finally {
      client?.close();
    }
  }
}