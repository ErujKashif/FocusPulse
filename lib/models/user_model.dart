import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an authenticated FocusPulse user and their study stats.
class UserModel {
  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.totalXp,
    required this.totalMinutes,
    required this.totalSessions,
    required this.dailyGoalMinutes,
    required this.currentStreak,
    required this.unlockedBadges,
    this.activeDeviceId,
    this.lastStudyDate,
    this.dailyChallengeClaimedDate,
    this.dailyMinutesMap = const {},
  });

  final String uid;
  final String displayName;
  final String email;
  final int totalXp;
  final int totalMinutes;
  final int totalSessions;
  final int dailyGoalMinutes;
  final int currentStreak;
  final List<String> unlockedBadges;
  final String? activeDeviceId;
  final String? lastStudyDate; // yyyy-MM-dd
  final String? dailyChallengeClaimedDate; // yyyy-MM-dd
  final Map<String, int> dailyMinutesMap; // yyyy-MM-dd -> minutes

  int minutesForDate(String dateKey) => dailyMinutesMap[dateKey] ?? 0;

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawDailyMap = data['dailyMinutesMap'];
    final parsedDailyMap = <String, int>{};
    if (rawDailyMap is Map) {
      rawDailyMap.forEach((key, value) {
        if (key is String && value is num) {
          parsedDailyMap[key] = value.toInt();
        }
      });
    }

    final rawBadges = data['unlockedBadges'];
    final parsedBadges = rawBadges is List
        ? rawBadges.whereType<String>().toList()
        : <String>[];

    return UserModel(
      uid: doc.id,
      displayName: (data['displayName'] as String?)?.trim().isNotEmpty == true
          ? data['displayName'] as String
          : 'Focus Scholar',
      email: (data['email'] as String?) ?? '',
      totalXp: (data['totalXp'] as num?)?.toInt() ?? 0,
      totalMinutes: (data['totalMinutes'] as num?)?.toInt() ?? 0,
      totalSessions: (data['totalSessions'] as num?)?.toInt() ?? 0,
      dailyGoalMinutes: (data['dailyGoalMinutes'] as num?)?.toInt() ?? 120,
      currentStreak: (data['currentStreak'] as num?)?.toInt() ?? 0,
      unlockedBadges: parsedBadges,
      activeDeviceId: data['activeDeviceId'] as String?,
      lastStudyDate: data['lastStudyDate'] as String?,
      dailyChallengeClaimedDate: data['dailyChallengeClaimedDate'] as String?,
      dailyMinutesMap: parsedDailyMap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'totalXp': totalXp,
      'totalMinutes': totalMinutes,
      'totalSessions': totalSessions,
      'dailyGoalMinutes': dailyGoalMinutes,
      'currentStreak': currentStreak,
      'unlockedBadges': unlockedBadges,
      'activeDeviceId': activeDeviceId,
      'lastStudyDate': lastStudyDate,
      'dailyChallengeClaimedDate': dailyChallengeClaimedDate,
      'dailyMinutesMap': dailyMinutesMap,
    };
  }
}
