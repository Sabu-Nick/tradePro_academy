// lib/services/admin_service.dart

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/user_model.dart';

class AdminService {
  static final AdminService _instance = AdminService._internal();
  factory AdminService() => _instance;
  AdminService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── Read ─────────────────────────────────────────────────────────────────
  Future<List<UserModel>> getAllUsers() async {
    final query = await _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .get();

    return query.docs
        .map((doc) => UserModel.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  // ─── Create ──────────────────────────────────────────────────────────────
  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    // Duplicate email check in Firestore
    final existing = await _firestore
        .collection('users')
        .where('email', isEqualTo: email.trim())
        .get();

    if (existing.docs.isNotEmpty) throw Exception('This email is already registered.');

    // ─── FIX (Bug 8): Unique Firebase App Name for avoiding Race Condition ───
    final String tempAppName = 'tempAuth_${DateTime.now().microsecondsSinceEpoch}';

    // Secondary Firebase App ব্যবহার করা হচ্ছে, যাতে নতুন একাউন্ট খোলার সময় অ্যাডমিন নিজে লগ-আউট না হয়ে যায়
    FirebaseApp tempApp = await Firebase.initializeApp(
        name: tempAppName, options: Firebase.app().options);

    try {
      UserCredential credential = await FirebaseAuth.instanceFor(app: tempApp)
          .createUserWithEmailAndPassword(
          email: email.trim(), password: password);

      final String newId = credential.user!.uid;

      final newUser = {
        'id': newId,
        '_id': newId,
        'name': name,
        'email': email.trim(),
        'isAdmin': false,
        'deviceId': "", // নতুন স্টুডেন্টের জন্য deviceId ফাঁকা ("") থাকবে, লগইন করলে রিয়েল ডিভাইস বাইন্ড হবে
        'assignedCourses': [],
        'assignedCourseIds': [],
        'createdAt': DateTime.now().toIso8601String(),
      };

      await _firestore.collection('users').doc(newId).set(newUser);
      await tempApp.delete(); // কাজ শেষ, টেম্পোরারি অ্যাপ ডিলিট

      return UserModel.fromJson(newUser);
    } catch (e) {
      await tempApp.delete();
      throw Exception('Failed to create user: $e');
    }
  }

  // ─── Update ──────────────────────────────────────────────────────────────
  Future<void> updateUser({
    required String userId,
    String? name,
    String? email,
    String? password,
    List<String>? assignedCourseIds,
    bool resetDevice = false,
  }) async {
    final Map<String, dynamic> updates = {};

    if (name != null && name.isNotEmpty) updates['name'] = name;
    if (email != null && email.isNotEmpty) updates['email'] = email;

    if (assignedCourseIds != null) {
      // স্টুডেন্টকে কোর্স অ্যাক্সেস দেওয়া বা নেওয়া
      updates['assignedCourses'] = assignedCourseIds;
      updates['assignedCourseIds'] = assignedCourseIds;
    }

    if (resetDevice) {
      // অ্যাডমিন প্যানেল থেকে Device reset করলে ডাটাবেসে এটি ফাঁকা ("") হবে। এরপর স্টুডেন্ট নতুন ডিভাইসে লগইন করতে পারবে।
      updates['deviceId'] = "";
    }

    await _firestore.collection('users').doc(userId).update(updates);
  }

  // ─── Delete ──────────────────────────────────────────────────────────────
  Future<void> deleteUser(String userId) async {
    // ফায়ারস্টোর থেকে ইউজারের ডাটা ডিলিট হবে
    await _firestore.collection('users').doc(userId).delete();
  }

  // ─── Device Binding ───────────────────────────────────────────────────────
  Future<void> bindDevice({
    required String userId,
    required String deviceId,
  }) async {
    await _firestore.collection('users').doc(userId).update({'deviceId': deviceId});
  }
}