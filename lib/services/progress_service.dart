// lib/services/progress_service.dart
//
// Lesson progress locally SharedPreferences-এ save করে।
// Firebase migration-এ:
//   - _getKey() same থাকবে
//   - markLessonComplete() → Firestore-এ write করো
//   - getCompletedLessons() → Firestore থেকে read করো
//   - getCourseProgress() → same থাকবে (calculation local)

import 'package:flutter/foundation.dart'; // debugPrint এর জন্য
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressService {
  static final ProgressService _instance = ProgressService._internal();
  factory ProgressService() => _instance;
  ProgressService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Key format: progress_{userId}_{courseId} → comma-separated lessonIds
  String _getKey(String userId, String courseId) =>
      'progress_${userId}_$courseId';

  // ─── Lesson টা complete mark করো ─────────────────────────────────────────
  // video_player_screen.dart থেকে call হবে যখন video শেষ হবে
  Future<void> markLessonComplete({
    required String userId,
    required String courseId,
    required String lessonId,
  }) async {
    // ১. Local-e save (Instant UI update)
    final prefs = await SharedPreferences.getInstance();
    final key = _getKey(userId, courseId);
    final existing = prefs.getString(key) ?? '';
    final completed = existing.isEmpty ? <String>[] : existing.split(',');

    if (!completed.contains(lessonId)) {
      completed.add(lessonId);
      await prefs.setString(key, completed.join(','));

      // ২. Firestore-e save (Permanent persistence)
      try {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('progress')
            .doc(courseId)
            .set({
          'completedLessons': FieldValue.arrayUnion([lessonId]),
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Firestore Progress Save Error: $e");
      }
    }
  }

  // ─── একটা course-এর completed lesson IDs আনো ─────────────────────────────
  Future<Set<String>> getCompletedLessons({
    required String userId,
    required String courseId,
  }) async {
    try {
      // Prothome Firestore theke data anar chesta koro
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('progress')
          .doc(courseId)
          .get();

      if (doc.exists) {
        final List<dynamic> data = doc.data()?['completedLessons'] ?? [];
        final set = data.map((e) => e.toString()).toSet();

        // Local cache update koro jate offline-eo kaj kore
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_getKey(userId, courseId), set.toList().join(','));

        return set;
      }
    } catch (e) {
      debugPrint("Firestore Progress Fetch Error: $e");
    }

    // Firestore theke na pele ba internet na thakle local theke anbe
    final prefs = await SharedPreferences.getInstance();
    final key = _getKey(userId, courseId);
    final raw = prefs.getString(key) ?? '';
    if (raw.isEmpty) return {};
    return raw.split(',').toSet();
  }

  // ─── Progress percentage (0.0 → 1.0) ─────────────────────────────────────
  Future<double> getCourseProgress({
    required String userId,
    required String courseId,
    required int totalLessons,
  }) async {
    if (totalLessons == 0) return 0.0;
    final completed = await getCompletedLessons(
      userId: userId,
      courseId: courseId,
    );
    return (completed.length / totalLessons).clamp(0.0, 1.0);
  }

  // ─── Multiple courses-এর progress একসাথে আনো (HomeScreen-এর জন্য) ────────
  Future<Map<String, double>> getBulkProgress({
    required String userId,
    required Map<String, int> courseLessonCounts, // courseId → totalLessons
  }) async {
    final result = <String, double>{};

    // ─── FIX (Bug 7): Future.wait() দিয়ে Parallel Network Calls ───
    final futures = courseLessonCounts.entries.map((entry) async {
      final progress = await getCourseProgress(
        userId: userId,
        courseId: entry.key,
        totalLessons: entry.value,
      );
      return MapEntry(entry.key, progress);
    });

    // সবগুলো request একসাথে সার্ভারে পাঠানো হচ্ছে এবং একবারে result রিসিভ করা হচ্ছে
    final completedEntries = await Future.wait(futures);
    result.addEntries(completedEntries);

    return result;
  }

  // ─── Progress reset (admin use / testing) ────────────────────────────────
  Future<void> resetCourseProgress({
    required String userId,
    required String courseId,
  }) async {
    // ১. Local storage clear koro
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_getKey(userId, courseId));

    // ২. Firestore theke delete koro
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('progress')
          .doc(courseId)
          .delete();
    } catch (e) {
      debugPrint("Firestore Progress Reset Error: $e");
    }
  }
}