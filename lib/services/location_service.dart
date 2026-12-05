import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  final String message;
  final bool openSettings; // true when the user must change phone settings
  const LocationException(this.message, {this.openSettings = false});

  @override
  String toString() => message;
}

/// A place with coordinates and a readable name.
class PlaceResult {
  final double lat;
  final double lng;
  final String name;
  const PlaceResult({required this.lat, required this.lng, required this.name});
}

class LocationService {
  // geocoding 5.x: calls are made on an instance of Geocoding.
  final Geocoding _geocoding = Geocoding();

  /// Asks for permission if needed, then returns the current GPS position.
  Future<PlaceResult> getCurrentPlace() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    if (!serviceOn) {
      throw const LocationException(
        'Location is turned off. Please turn on GPS.',
        openSettings: true,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
          'Location permission denied. You can still search a place manually.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is blocked. Enable it in app settings.',
        openSettings: true,
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final name = await reverseGeocode(position.latitude, position.longitude);
      return PlaceResult(
        lat: position.latitude,
        lng: position.longitude,
        name: name,
      );
    } catch (_) {
      throw const LocationException(
          'Could not get your location. Please try again or search a place.');
    }
  }

  /// Coordinates -> readable area name (e.g. "Pallavaram, Chennai").
  Future<String> reverseGeocode(double lat, double lng) async {
    try {
      final marks = await _geocoding.placemarkFromCoordinates(lat, lng);
      if (marks.isEmpty) return 'Current location';
      final p = marks.first;
      final parts = <String>[
        if ((p.subLocality ?? '').isNotEmpty) p.subLocality!,
        if ((p.locality ?? '').isNotEmpty) p.locality!,
      ];
      if (parts.isEmpty && (p.administrativeArea ?? '').isNotEmpty) {
        parts.add(p.administrativeArea!);
      }
      return parts.isEmpty ? 'Current location' : parts.join(', ');
    } catch (_) {
      return 'Current location';
    }
  }

  /// Text (area, address, city) -> coordinates. Used by Change Location
  /// and by the owner's "find my PG on the map" step.
  Future<PlaceResult> searchPlace(String query) async {
    final text = query.trim();
    if (text.isEmpty) {
      throw const LocationException('Please type a place to search.');
    }
    try {
      final results = await _geocoding.locationFromAddress(text);
      if (results.isEmpty) {
        throw const LocationException('Place not found. Try another name.');
      }
      final first = results.first;
      final name = await reverseGeocode(first.latitude, first.longitude);
      return PlaceResult(
        lat: first.latitude,
        lng: first.longitude,
        name: name == 'Current location' ? text : name,
      );
    } on LocationException {
      rethrow;
    } catch (_) {
      throw const LocationException(
          'Place not found. Check your internet and try again.');
    }
  }

  /// Straight-line distance in kilometres.
  double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2) / 1000;
  }

  Future<void> openSettings() async {
    await Geolocator.openLocationSettings();
    await Geolocator.openAppSettings();
  }
}