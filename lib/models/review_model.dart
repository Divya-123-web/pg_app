import 'package:cloud_firestore/cloud_firestore.dart';

/// A user's review of a PG.
/// Stored at: pgs/{pgId}/reviews/{userId}  (one review per user per PG)
class ReviewModel {
  final String userId;
  final String userName; // display name only (no email / phone)
  final double rating; // 1 to 5
  final String comment;
  final DateTime? createdAt;

  const ReviewModel({
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map, String userId) {
    return ReviewModel(
      userId: userId,
      userName: map['userName'] ?? 'User',
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      comment: map['comment'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userName': userName,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}