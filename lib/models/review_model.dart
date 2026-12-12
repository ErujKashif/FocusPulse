import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a user-submitted review for a study place.
class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.placeId,
    required this.uid,
    required this.authorName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  final String id;
  final String placeId;
  final String uid;
  final String authorName;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  factory ReviewModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    return ReviewModel(
      id: doc.id,
      placeId: (data['placeId'] as String?) ?? '',
      uid: (data['uid'] as String?) ?? '',
      authorName: (data['authorName'] as String?) ?? 'Anonymous Student',
      rating: (data['rating'] as num?)?.toInt() ?? 5,
      comment: (data['comment'] as String?) ?? '',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'placeId': placeId,
      'uid': uid,
      'authorName': authorName,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
