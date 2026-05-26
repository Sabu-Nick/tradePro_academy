// lib/services/course_service.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart'; // ফায়ারবেস ইমপোর্ট করা হলো
import '../models/course_model.dart';
import 'auth_service.dart';

class CourseService {
  static final CourseService _instance = CourseService._internal();
  factory CourseService() => _instance;
  CourseService._internal();

  final AuthService _auth = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // ফায়ারস্টোর ইন্সট্যান্স

  // ─── Real-time Streams (রিয়েল-টাইম আপডেটের জন্য) ─────────────────

  // সব পাবলিশড কোর্সের রিয়েল-টাইম স্ট্রীম (স্টুডেন্টদের জন্য)
  Stream<List<CourseModel>> streamAllCourses() {
    return _firestore
        .collection('courses')
        .where('isPublished', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => CourseModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // লগইন করা ইউজারের assigned course IDs এর রিয়েল-টাইম স্ট্রীম
  Stream<List<String>> streamMyCourseIds() {
    final userId = _auth.currentUser?.id;
    if (userId == null) return Stream.value([]);

    return _firestore.collection('users').doc(userId).snapshots().map((snapshot) {
      return List<String>.from(snapshot.data()?['assignedCourseIds'] ?? []);
    });
  }


  // ─── Service Methods (Firebase Implementation) ─────────────────────────

  // স্টুডেন্টদের জন্য (শুধুমাত্র পাবলিশড কোর্স দেখাবে)
  Future<List<CourseModel>> getAllCourses() async {
    final query = await _firestore
        .collection('courses')
        .where('isPublished', isEqualTo: true)
        .get();

    final list = query.docs
        .map((doc) => CourseModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // অ্যাডমিনদের জন্য (পাবলিশড এবং হিডেন সব কোর্স দেখাবে)
  Future<List<CourseModel>> getAdminAllCourses() async {
    final query = await _firestore
        .collection('courses')
        .orderBy('createdAt', descending: true)
        .get();

    return query.docs
        .map((doc) => CourseModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  Future<List<CourseModel>> getMyCourses() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    // Admin হলে সব course দেখাবে (getAdminAllCourses কল করা হলো)
    if (user.isAdmin) {
      return getAdminAllCourses();
    }

    // Student হলে ফায়ারস্টোর থেকে তার লেটেস্ট assignedCourseIds আনো
    final userDoc = await _firestore.collection('users').doc(user.id).get();
    final assignedIds = List<String>.from(userDoc.data()?['assignedCourseIds'] ?? []);

    if (assignedIds.isEmpty) return [];

    // শুধুমাত্র পাবলিশড কোর্সগুলো ফিল্টার করে আনা
    final query = await _firestore
        .collection('courses')
        .where('isPublished', isEqualTo: true)
        .get();

    final list = query.docs
        .map((doc) => CourseModel.fromJson({...doc.data(), 'id': doc.id}))
        .where((c) => assignedIds.contains(c.id))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<CourseModel> getCourseById(String courseId) async {
    final doc = await _firestore.collection('courses').doc(courseId).get();

    if (!doc.exists) {
      throw Exception('Course not found');
    }

    return CourseModel.fromJson({...doc.data()!, 'id': doc.id});
  }

  Future<CourseModel> createCourse(Map<String, dynamic> data) async {
    final docRef = _firestore.collection('courses').doc(); // নতুন অটো-আইডি জেনারেট

    final newCourse = CourseModel(
      id: docRef.id,
      title: data['title'] ?? 'New Course',
      description: data['description'] ?? '',
      level: data['level'] ?? 'Beginner',
      thumbnailUrl: data['thumbnailUrl'] ?? 'https://images.unsplash.com/photo-1611974714851-eb60523744f8?q=80&w=500',
      isPublished: true,
      createdAt: DateTime.now(),
      lessons: [],
    );

    await docRef.set(newCourse.toJson());
    return newCourse;
  }

  Future<void> updateCourse(String courseId, Map<String, dynamic> data) async {
    await _firestore.collection('courses').doc(courseId).update(data);
  }

  Future<void> deleteCourse(String courseId) async {
    await _firestore.collection('courses').doc(courseId).delete();
  }

  Future<void> addLesson(String courseId, Map<String, dynamic> lessonData) async {
    final String newLessonId = 'lesson_${DateTime.now().millisecondsSinceEpoch}';

    final newLesson = LessonModel(
      id: newLessonId,
      title: lessonData['title'] ?? 'New Lesson',
      youtubeUrl: lessonData['youtubeUrl'] ?? 'dQw4w9WgXcQ',
      durationMinutes: lessonData['durationMinutes'] ?? 0,
      order: lessonData['order'] ?? 99, // ডিফল্ট অর্ডার
      isPublished: true,
    );

    // ফায়ারস্টোরের arrayUnion ব্যবহার করে লেসন যোগ করা হলো
    await _firestore.collection('courses').doc(courseId).update({
      'lessons': FieldValue.arrayUnion([newLesson.toJson()])
    });
  }

  // ─── FIX (Bug 5): Silent Failure / Match Error Fix ───────────────────────
  Future<void> deleteLesson(String courseId, String lessonId) async {
    final doc = await _firestore.collection('courses').doc(courseId).get();

    if (!doc.exists) throw Exception('Course not found');

    // ─── সরাসরি ডাটাবেসের Raw Map ধরে কাজ করা হচ্ছে ───
    final Map<String, dynamic> rawData = doc.data()!;
    final List<dynamic> rawLessons = rawData['lessons'] ?? [];

    // Exact database object খুঁজে বের করা হচ্ছে, যাতে null vs missing field এর সমস্যা না হয়
    final rawLessonToRemove = rawLessons.firstWhere(
          (l) => l is Map && l['id'] == lessonId,
      orElse: () => null,
    );

    if (rawLessonToRemove != null) {
      // Exact raw object দিয়ে arrayRemove করলে কোনো Silent failure হবে না
      await _firestore.collection('courses').doc(courseId).update({
        'lessons': FieldValue.arrayRemove([rawLessonToRemove])
      });
    } else {
      throw Exception('Failed to delete lesson: Not found in database');
    }
  }

  Future<void> togglePublish(String courseId, bool publish) async {
    await _firestore.collection('courses').doc(courseId).update({'isPublished': publish});
  }
}