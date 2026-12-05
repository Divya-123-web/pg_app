import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// A PG hostel listing. Stored at: pgs/{pgId}
class PgModel {
  final String id;
  final String ownerId;
  final String name;
  final String contact;
  final String email;
  final String address;
  final String city; // area/city text used for location search
  final double lat;
  final double lng;
  final int rentMin;
  final int rentMax;
  final String genderType; // Boys / Girls / Unisex
  final List<int> sharing; // e.g. [2, 3]
  final String roomType; // AC / Non-AC
  final String food; // With Food / Without Food
  final List<String> features;
  final List<String> photos; // image URLs
  final int favCount; // how many users favourited (count only)
  final double avgRating;
  final int ratingCount;
  final DateTime? createdAt;

  const PgModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.contact,
    required this.email,
    required this.address,
    this.city = '',
    required this.lat,
    required this.lng,
    required this.rentMin,
    required this.rentMax,
    required this.genderType,
    required this.sharing,
    required this.roomType,
    required this.food,
    required this.features,
    required this.photos,
    this.favCount = 0,
    this.avgRating = 0,
    this.ratingCount = 0,
    this.createdAt,
  });

  bool get isAc => roomType == 'AC';
  bool get hasFood => food == 'With Food';
  bool get hasWashingMachine => features.contains('Washing Machine');
  bool get hasWifi => features.contains('Wi-Fi');
  bool get hasParking => features.contains('Parking');
  String? get firstPhoto => photos.isEmpty ? null : photos.first;

  static String _money(int amount) =>
      NumberFormat.decimalPattern('en_IN').format(amount);

  /// Example: Rs. 8,000 - Rs. 10,000
  String get rentText => 'Rs. ${_money(rentMin)} - Rs. ${_money(rentMax)}';

  /// Example: Rs. 8,000 to Rs. 10,000 (used in the push notification)
  String get rentTextTo => 'Rs. ${_money(rentMin)} to Rs. ${_money(rentMax)}';

  /// Example: 2, 3 Sharing
  String get sharingText {
    final sorted = [...sharing]..sort();
    return '${sorted.join(', ')} Sharing';
  }

  /// Used by search boxes.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        address.toLowerCase().contains(q) ||
        city.toLowerCase().contains(q);
  }

  /// NEW: returns a copy with some fields changed.
  /// id, ownerId, email, favCount, ratings and createdAt stay the same.
  PgModel copyWith({
    String? name,
    String? contact,
    String? address,
    String? city,
    double? lat,
    double? lng,
    int? rentMin,
    int? rentMax,
    String? genderType,
    List<int>? sharing,
    String? roomType,
    String? food,
    List<String>? features,
    List<String>? photos,
  }) {
    return PgModel(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      contact: contact ?? this.contact,
      email: email,
      address: address ?? this.address,
      city: city ?? this.city,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      rentMin: rentMin ?? this.rentMin,
      rentMax: rentMax ?? this.rentMax,
      genderType: genderType ?? this.genderType,
      sharing: sharing ?? this.sharing,
      roomType: roomType ?? this.roomType,
      food: food ?? this.food,
      features: features ?? this.features,
      photos: photos ?? this.photos,
      favCount: favCount,
      avgRating: avgRating,
      ratingCount: ratingCount,
      createdAt: createdAt,
    );
  }

  factory PgModel.fromMap(Map<String, dynamic> map, String id) {
    return PgModel(
      id: id,
      ownerId: map['ownerId'] ?? '',
      name: map['name'] ?? '',
      contact: map['contact'] ?? '',
      email: map['email'] ?? '',
      address: map['address'] ?? '',
      city: map['city'] ?? '',
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
      rentMin: (map['rentMin'] as num?)?.toInt() ?? 0,
      rentMax: (map['rentMax'] as num?)?.toInt() ?? 0,
      genderType: map['genderType'] ?? 'Unisex',
      sharing: List<int>.from(
          (map['sharing'] as List? ?? []).map((e) => (e as num).toInt())),
      roomType: map['roomType'] ?? 'Non-AC',
      food: map['food'] ?? 'Without Food',
      features: List<String>.from(map['features'] ?? []),
      photos: List<String>.from(map['photos'] ?? []),
      favCount: (map['favCount'] as num?)?.toInt() ?? 0,
      avgRating: (map['avgRating'] as num?)?.toDouble() ?? 0,
      ratingCount: (map['ratingCount'] as num?)?.toInt() ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Fields the owner edits. favCount / ratings are NOT included here,
  /// so editing a PG never resets them.
  Map<String, dynamic> toEditableMap() {
    return {
      'ownerId': ownerId,
      'name': name,
      'contact': contact,
      'email': email,
      'address': address,
      'city': city,
      'lat': lat,
      'lng': lng,
      'rentMin': rentMin,
      'rentMax': rentMax,
      'genderType': genderType,
      'sharing': sharing,
      'roomType': roomType,
      'food': food,
      'features': features,
      'photos': photos,
    };
  }
}