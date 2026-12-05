import 'package:cloud_firestore/cloud_firestore.dart';

/// A registered person: either a normal User or a PG Owner.
/// Stored at: users/{uid}
class UserModel {
  final String uid;
  final String role; // 'user' or 'owner'
  final String name;
  final String email;
  final String phone;

  // User-only fields (empty for owners)
  final DateTime? dob;
  final String address;
  final String gender;
  final String occupation; // 'Studying' or 'Employee'
  final String college;
  final String course;
  final String yearOfStudy;
  final String experience; // years of experience
  final String company;

  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    this.dob,
    this.address = '',
    this.gender = '',
    this.occupation = '',
    this.college = '',
    this.course = '',
    this.yearOfStudy = '',
    this.experience = '',
    this.company = '',
    this.createdAt,
  });

  bool get isOwner => role == 'owner';
  bool get isStudying => occupation == 'Studying';

  /// Build from a Firestore document.
  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      role: map['role'] ?? 'user',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      dob: (map['dob'] as Timestamp?)?.toDate(),
      address: map['address'] ?? '',
      gender: map['gender'] ?? '',
      occupation: map['occupation'] ?? '',
      college: map['college'] ?? '',
      course: map['course'] ?? '',
      yearOfStudy: map['yearOfStudy'] ?? '',
      experience: map['experience'] ?? '',
      company: map['company'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Convert to a Firestore map.
  Map<String, dynamic> toMap() {
    return {
      'role': role,
      'name': name,
      'email': email,
      'phone': phone,
      'dob': dob == null ? null : Timestamp.fromDate(dob!),
      'address': address,
      'gender': gender,
      'occupation': occupation,
      'college': college,
      'course': course,
      'yearOfStudy': yearOfStudy,
      'experience': experience,
      'company': company,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  UserModel copyWith({
    String? name,
    String? phone,
    DateTime? dob,
    String? address,
    String? gender,
    String? occupation,
    String? college,
    String? course,
    String? yearOfStudy,
    String? experience,
    String? company,
  }) {
    return UserModel(
      uid: uid,
      role: role,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      dob: dob ?? this.dob,
      address: address ?? this.address,
      gender: gender ?? this.gender,
      occupation: occupation ?? this.occupation,
      college: college ?? this.college,
      course: course ?? this.course,
      yearOfStudy: yearOfStudy ?? this.yearOfStudy,
      experience: experience ?? this.experience,
      company: company ?? this.company,
      createdAt: createdAt,
    );
  }
}