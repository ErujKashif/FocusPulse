import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/place_model.dart';
import '../models/review_model.dart';
import '../models/session_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class AntiCheatException implements Exception {
  const AntiCheatException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Manages all Cloud Firestore operations with offline persistence,
/// strict user isolation, and transactional anti-cheat enforcement.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static void enableOfflinePersistence() {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _sessionsRef(String uid) =>
      _userRef(uid).collection('sessions');

  CollectionReference<Map<String, dynamic>> _favouritesRef(String uid) =>
      _userRef(uid).collection('favourites');

  CollectionReference<Map<String, dynamic>> _reviewsRef(String placeId) =>
      _db.collection('places').doc(placeId).collection('reviews');

  static String formatDateKey(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  /// Creates or updates the user's profile document and claims [deviceId].
  Future<void> ensureUserDocument({
    required String uid,
    required String displayName,
    required String email,
    required String deviceId,
  }) async {
    final docRef = _userRef(uid);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      await docRef.set({
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'totalXp': 0,
        'totalMinutes': 0,
        'totalSessions': 0,
        'dailyGoalMinutes': AppConstants.defaultDailyGoalMinutes,
        'currentStreak': 0,
        'unlockedBadges': <String>[],
        'activeDeviceId': deviceId,
        'dailyMinutesMap': <String, int>{},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await docRef.update({
        'activeDeviceId': deviceId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Claims the active focus lock for [deviceId] on timer start.
  Future<void> claimActiveDevice({
    required String uid,
    required String deviceId,
  }) async {
    await _userRef(uid).set({
      'activeDeviceId': deviceId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<UserModel?> streamUser(String uid) {
    return _userRef(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  Future<void> updateDailyGoal({
    required String uid,
    required int minutes,
  }) async {
    await _userRef(uid).update({
      'dailyGoalMinutes': minutes.clamp(15, 720),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Atomically completes a focus session inside a Firestore transaction:
  /// - Enforces unique `sessionId` (No Repeated XP)
  /// - Verifies `activeDeviceId` matches [deviceId] (No Multi-Device Cheating)
  /// - Verifies monotonic `actualSeconds >= targetSeconds` (No Clock Manipulation)
  /// - Uses `FieldValue.serverTimestamp()`
  Future<int> completeFocusSession({
    required String uid,
    required String sessionId,
    required int targetMinutes,
    required int actualSeconds,
    required String deviceId,
  }) async {
    final targetSeconds = targetMinutes * 60;
    if (actualSeconds < targetSeconds) {
      throw const AntiCheatException(
        'Session duration not reached. Keep focusing until the timer ends.',
      );
    }

    final now = DateTime.now();
    final todayKey = formatDateKey(now);
    final yesterdayKey = formatDateKey(now.subtract(const Duration(days: 1)));
    final xpEarned = targetMinutes * AppConstants.xpPerMinute;

    final userDocRef = _userRef(uid);
    final sessionDocRef = _sessionsRef(uid).doc(sessionId);

    await _db.runTransaction((transaction) async {
      final sessionSnap = await transaction.get(sessionDocRef);
      if (sessionSnap.exists) {
        throw const AntiCheatException(
          'Duplicate session detected. XP has already been awarded for this session.',
        );
      }

      final userSnap = await transaction.get(userDocRef);
      if (!userSnap.exists) {
        throw const AntiCheatException('User profile not found.');
      }

      final userData = userSnap.data() ?? {};
      final remoteDeviceId = userData['activeDeviceId'] as String?;
      if (remoteDeviceId != null &&
          remoteDeviceId.isNotEmpty &&
          remoteDeviceId != deviceId) {
        throw const AntiCheatException(
          'Session active on another device. Claim focus control on this device before starting.',
        );
      }

      final prevXp = (userData['totalXp'] as num?)?.toInt() ?? 0;
      final prevMinutes = (userData['totalMinutes'] as num?)?.toInt() ?? 0;
      final prevSessions = (userData['totalSessions'] as num?)?.toInt() ?? 0;
      final prevStreak = (userData['currentStreak'] as num?)?.toInt() ?? 0;
      final dailyGoal = (userData['dailyGoalMinutes'] as num?)?.toInt() ??
          AppConstants.defaultDailyGoalMinutes;
      final lastStudyDate = userData['lastStudyDate'] as String?;

      final rawDailyMap = userData['dailyMinutesMap'];
      final dailyMap = <String, int>{};
      if (rawDailyMap is Map) {
        rawDailyMap.forEach((k, v) {
          if (k is String && v is num) dailyMap[k] = v.toInt();
        });
      }

      final newTodayMinutes = (dailyMap[todayKey] ?? 0) + targetMinutes;
      dailyMap[todayKey] = newTodayMinutes;

      int newStreak;
      if (lastStudyDate == todayKey) {
        newStreak = prevStreak == 0 ? 1 : prevStreak;
      } else if (lastStudyDate == yesterdayKey) {
        newStreak = prevStreak + 1;
      } else {
        newStreak = 1;
      }

      final newTotalXp = prevXp + xpEarned;
      final newTotalMinutes = prevMinutes + targetMinutes;
      final newTotalSessions = prevSessions + 1;

      final existingBadges = (userData['unlockedBadges'] is List)
          ? List<String>.from(
              (userData['unlockedBadges'] as List).whereType<String>(),
            )
          : <String>[];
      final badgeSet = existingBadges.toSet();
      if (newTotalSessions >= 1) badgeSet.add('first_focus');
      if (newStreak >= 3) badgeSet.add('streak_3');
      if (newTotalMinutes >= 60) badgeSet.add('hour_hero');
      if (newTotalMinutes >= 300) badgeSet.add('scholar_300');
      if (newTotalXp >= 500) badgeSet.add('xp_500');
      if (newTodayMinutes >= dailyGoal) badgeSet.add('daily_goal');

      final session = SessionModel(
        sessionId: sessionId,
        uid: uid,
        targetMinutes: targetMinutes,
        actualSeconds: actualSeconds,
        xpEarned: xpEarned,
        dateKey: todayKey,
        deviceId: deviceId,
        verified: true,
      );

      transaction.set(sessionDocRef, session.toMap());
      transaction.update(userDocRef, {
        'totalXp': newTotalXp,
        'totalMinutes': newTotalMinutes,
        'totalSessions': newTotalSessions,
        'currentStreak': newStreak,
        'lastStudyDate': todayKey,
        'dailyMinutesMap': dailyMap,
        'unlockedBadges': badgeSet.toList(),
        'activeDeviceId': deviceId,
        'lastCompletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return xpEarned;
  }

  /// Claims the +50 XP Daily Challenge bonus once per day if >= 45 mins studied.
  Future<void> claimDailyChallengeBonus(String uid) async {
    final todayKey = formatDateKey(DateTime.now());
    final userDocRef = _userRef(uid);

    await _db.runTransaction((transaction) async {
      final snap = await transaction.get(userDocRef);
      if (!snap.exists) {
        throw const AntiCheatException('User profile missing.');
      }
      final data = snap.data() ?? {};
      final claimedDate = data['dailyChallengeClaimedDate'] as String?;
      if (claimedDate == todayKey) {
        throw const AntiCheatException(
          'Daily challenge bonus already claimed today!',
        );
      }

      final rawDailyMap = data['dailyMinutesMap'];
      final todayMinutes = (rawDailyMap is Map && rawDailyMap[todayKey] is num)
          ? (rawDailyMap[todayKey] as num).toInt()
          : 0;
      if (todayMinutes < AppConstants.dailyChallengeTargetMinutes) {
        throw AntiCheatException(
          'Complete ${AppConstants.dailyChallengeTargetMinutes} focus minutes today to unlock this bonus.',
        );
      }

      final prevXp = (data['totalXp'] as num?)?.toInt() ?? 0;
      final newXp = prevXp + AppConstants.dailyChallengeBonusXp;

      final existingBadges = (data['unlockedBadges'] is List)
          ? List<String>.from(
              (data['unlockedBadges'] as List).whereType<String>(),
            )
          : <String>[];
      if (newXp >= 500 && !existingBadges.contains('xp_500')) {
        existingBadges.add('xp_500');
      }

      transaction.update(userDocRef, {
        'totalXp': newXp,
        'dailyChallengeClaimedDate': todayKey,
        'unlockedBadges': existingBadges,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<List<SessionModel>> streamRecentSessions(String uid) {
    return _sessionsRef(uid)
        .orderBy('completedAt', descending: true)
        .limit(10)
        .snapshots()
        .map((snap) => snap.docs.map(SessionModel.fromFirestore).toList());
  }

  Stream<List<PlaceModel>> streamFavourites(String uid) {
    return _favouritesRef(uid)
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PlaceModel.fromFirestore).toList());
  }

  Future<bool> toggleFavourite({
    required String uid,
    required PlaceModel place,
  }) async {
    final docRef = _favouritesRef(uid).doc(place.id);
    final existing = await docRef.get();
    if (existing.exists) {
      await docRef.delete();
      return false;
    } else {
      await docRef.set(place.toMap());
      return true;
    }
  }

  Stream<List<ReviewModel>> streamReviews(String placeId) {
    return _reviewsRef(placeId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ReviewModel.fromFirestore).toList());
  }

  Future<void> addReview({
    required PlaceModel place,
    required String uid,
    required String authorName,
    required int rating,
    required String comment,
  }) async {
    final trimmed = comment.trim();
    if (rating < 1 || rating > 5) {
      throw const FormatException('Rating must be between 1 and 5 stars.');
    }
    if (trimmed.length < 5) {
      throw const FormatException(
        'Please write a comment of at least 5 characters.',
      );
    }

    await _db.collection('places').doc(place.id).set({
      'id': place.id,
      'name': place.name,
      'address': place.address,
      'category': place.category.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final review = ReviewModel(
      id: '',
      placeId: place.id,
      uid: uid,
      authorName: authorName,
      rating: rating,
      comment: trimmed,
    );
    await _reviewsRef(place.id).add(review.toMap());
  }

  Stream<List<UserModel>> streamLeaderboard() {
    return _db
        .collection('users')
        .orderBy('totalXp', descending: true)
        .limit(15)
        .snapshots()
        .map((snap) => snap.docs.map(UserModel.fromFirestore).toList());
  }
}
