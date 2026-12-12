import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a verified focus session recorded in Firestore.
class SessionModel {
  const SessionModel({
    required this.sessionId,
    required this.uid,
    required this.targetMinutes,
    required this.actualSeconds,
    required this.xpEarned,
    required this.dateKey,
    required this.deviceId,
    required this.verified,
    this.completedAt,
  });

  final String sessionId;
  final String uid;
  final int targetMinutes;
  final int actualSeconds;
  final int xpEarned;
  final String dateKey;
  final String deviceId;
  final bool verified;
  final DateTime? completedAt;

  factory SessionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final ts = data['completedAt'];
    return SessionModel(
      sessionId: (data['sessionId'] as String?) ?? doc.id,
      uid: (data['uid'] as String?) ?? '',
      targetMinutes: (data['targetMinutes'] as num?)?.toInt() ?? 25,
      actualSeconds: (data['actualSeconds'] as num?)?.toInt() ?? 0,
      xpEarned: (data['xpEarned'] as num?)?.toInt() ?? 0,
      dateKey: (data['dateKey'] as String?) ?? '',
      deviceId: (data['deviceId'] as String?) ?? '',
      verified: (data['verified'] as bool?) ?? true,
      completedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'uid': uid,
      'targetMinutes': targetMinutes,
      'actualSeconds': actualSeconds,
      'xpEarned': xpEarned,
      'dateKey': dateKey,
      'deviceId': deviceId,
      'verified': verified,
      'completedAt': FieldValue.serverTimestamp(),
    };
  }
}
