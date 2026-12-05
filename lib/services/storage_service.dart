import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class StorageException implements Exception {
  final String message;
  const StorageException(this.message);

  @override
  String toString() => message;
}

/// Image storage using Cloudinary's free plan (no Firebase Blaze needed).
/// Images are uploaded here; the returned URLs are saved in Firestore.
class StorageService {
  // TODO: paste your Cloudinary cloud name from the dashboard.
  static const String _cloudName = 'm9s2knko';
  // Must match the unsigned upload preset you created.
  static const String _uploadPreset = 'pg_app_unsigned';

  Uri get _uploadUrl =>
      Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

  /// Uploads several PG photos and returns their URLs (same order).
  Future<List<String>> uploadPgPhotos({
    required String ownerId,
    required List<File> files,
  }) async {
    final urls = <String>[];
    for (final file in files) {
      urls.add(await _uploadOne(file, 'pg_photos/$ownerId'));
    }
    return urls;
  }

  /// Uploads a single profile photo and returns its URL.
  Future<String> uploadProfilePhoto({
    required String uid,
    required File file,
  }) {
    return _uploadOne(file, 'profile_photos/$uid');
  }

  Future<String> _uploadOne(File file, String folder) async {
    if (_cloudName == 'YOUR_CLOUD_NAME') {
      throw const StorageException(
          'Cloudinary is not set up yet. Add your cloud name in storage_service.dart.');
    }
    try {
      final request = http.MultipartRequest('POST', _uploadUrl)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['folder'] = folder
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamed =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200) {
        final message = (body['error']?['message'] as String?) ?? 'Unknown error';
        throw StorageException('Photo upload failed: $message');
      }
      return _optimise(body['secure_url'] as String);
    } on StorageException {
      rethrow;
    } on SocketException {
      throw const StorageException(
          'No internet connection. Please check your network.');
    } catch (_) {
      throw const StorageException('Photo upload failed. Please try again.');
    }
  }

  /// Asks Cloudinary to serve a smaller, auto-compressed image
  /// (faster loading on phones).
  String _optimise(String url) {
    return url.replaceFirst('/upload/', '/upload/f_auto,q_auto,w_900/');
  }

  /// Deleting needs a secret key, which must never be put inside a mobile app.
  /// So old photos are simply left on Cloudinary (the free plan has plenty of
  /// space). Kept so other code can still call it safely.
  Future<void> deletePhotoByUrl(String url) async {}
}