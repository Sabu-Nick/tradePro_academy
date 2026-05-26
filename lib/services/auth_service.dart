// lib/services/auth_service.dart

import 'dart:async'; // StreamSubscription এর জন্য
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart'; // debugPrint এর জন্য
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../utils/app_constants.dart';

class AuthResult {
  final bool success;
  final String? message;
  final UserModel? user;
  final String? token;

  AuthResult({required this.success, this.message, this.user, this.token});
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  UserModel? _currentUser;
  String? _token;
  StreamSubscription<DocumentSnapshot>? _userDocSub; // রিয়েল-টাইম আপডেটের জন্য

  UserModel? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoggedIn => _token != null && _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  // ─── Real-time User Sync ──────────────────────────────────────────────────
  void startUserSync(String userId) {
    _userDocSub?.cancel(); // আগের কোনো কানেকশন থাকলে বন্ধ করো

    _userDocSub = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .snapshots()
        .listen((doc) async { // এখানে async যুক্ত করা হলো
      if (doc.exists) {
        final updatedData = doc.data() as Map<String, dynamic>;
        updatedData['id'] = doc.id;
        _currentUser = UserModel.fromJson(updatedData);

        // লোকাল স্টোরেজেও আপডেট করে রাখা হচ্ছে
        if (_token != null && _currentUser != null) {
          _saveSession(_currentUser!, _token!);
        }
        debugPrint("User Profile Synced: ${_currentUser?.assignedCourseIds}");
      } else {
        // ─── NEW: ডাটাবেসে ইউজার না থাকলে (অ্যাডমিন ডিলিট করলে) সাথে সাথে লগআউট ───
        debugPrint("User document deleted by Admin. Logging out.");
        await logout();
      }
    });
  }

  // ─── Real Device ID ──────────────────────────────────────────────────────
  Future<String> getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await deviceInfo.androidInfo.timeout(const Duration(seconds: 5));
        return info.id;
      } else if (Platform.isIOS) {
        final info = await deviceInfo.iosInfo.timeout(const Duration(seconds: 5));
        return info.identifierForVendor ?? 'ios_unknown_${DateTime.now().millisecondsSinceEpoch}';
      }
    } catch (e) {
      // ─── FIX (Bug 3): Timestamp এর বদলে একটি কনস্ট্যান্ট স্ট্রিং, যা বাইপাস করা সম্ভব নয় ───
      return 'device_id_error';
    }
    return 'unsupported_platform';
  }

  // ─── Session Management ──────────────────────────────────────────────────
  Future<void> _saveSession(UserModel user, String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.keyToken, token);
      await prefs.setBool(AppConstants.keyIsAdmin, user.isAdmin);
      await prefs.setString('user_json', jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<bool> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString(AppConstants.keyToken);
      final userJson = prefs.getString('user_json');
      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (token == null || userJson == null || firebaseUser == null) return false;

      // ─── FIX (Bug 4): Token Validation & User Reload ───
      try {
        await firebaseUser.reload(); // ইউজার ডিজেবল বা ডিলিট হলে এখানে এরর দিবে
        final freshToken = await firebaseUser.getIdToken(true); // টোকেন রিফ্রেশ করবে
        if (freshToken == null) throw Exception("Token invalid");
        token = freshToken;
      } catch (e) {
        debugPrint("Auth Session Expired or User Disabled: $e");
        await logout();
        return false;
      }

      // ─── NEW: Restore session এর সময়ও চেক করা হচ্ছে ইউজার ডাটাবেসে আছে কি না ───
      final doc = await FirebaseFirestore.instance.collection('users').doc(firebaseUser.uid).get();
      if (!doc.exists) {
        await logout(); // অ্যাডমিন ডিলিট করে থাকলে লগআউট করে দাও
        return false;
      }

      final userMap = jsonDecode(userJson) as Map<String, dynamic>;
      final savedUser = UserModel.fromJson(userMap);

      // শুধুমাত্র স্টুডেন্টদের জন্য ডিভাইস চেক হবে
      if (!savedUser.isAdmin &&
          savedUser.deviceId != null &&
          savedUser.deviceId!.isNotEmpty) {
        final currentDeviceId = await getDeviceId();
        // ─── FIX: ডিভাইস আইডি এরর আসলেও বাইপাস করতে পারবে না ───
        if (currentDeviceId == 'device_id_error' || savedUser.deviceId != currentDeviceId) {
          await logout();
          return false;
        }
      }

      _currentUser = savedUser;
      _token = token;
      startUserSync(savedUser.id); // রিয়েল-টাইম সিঙ্ক চালু
      return true;
    } catch (e) {
      debugPrint('restoreSession error: $e');
      await logout();
      return false;
    }
  }

  // ─── Login Logic ─────────────────────────────────────────────────────────
  Future<AuthResult> login(String email, String password) async {
    try {
      // ── Step 1: Firebase Auth ─────────────────────────────────────────
      UserCredential credential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final String userId = credential.user!.uid;

      // ── Step 2: Firestore থেকে user doc আনো ──────────────────────────
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      // ─── NEW: ডাটাবেসে ইউজার না থাকলে লগআউট করে এরর দেওয়া হচ্ছে ───
      if (!doc.exists) {
        await FirebaseAuth.instance.signOut();
        return AuthResult(
          success: false,
          message: 'Your account has been deleted by the Admin.',
        );
      }

      Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;
      userData['id'] = doc.id;
      UserModel userMatch = UserModel.fromJson(userData);

      // ── Step 3: Token নাও ─────────────────────────────────────────────
      final String jwtToken = await credential.user!.getIdToken(true) ?? credential.user!.uid;

      // ── Step 4: Admin হলে সরাসরি login ──────────────────────────────
      if (userMatch.isAdmin) {
        _currentUser = userMatch;
        _token = jwtToken;
        await _saveSession(_currentUser!, _token!);
        startUserSync(userId); // রিয়েল-টাইম সিঙ্ক চালু
        return AuthResult(success: true, user: _currentUser, token: _token);
      }

      // ── Step 5: Student — Device Binding Logic ────────────────────────
      final currentDeviceId = await getDeviceId();

      // ─── FIX (Bug 3): ডিভাইস আইডি এরর দিলে লগইন ব্লক ───
      if (currentDeviceId == 'device_id_error') {
        await FirebaseAuth.instance.signOut();
        return AuthResult(success: false, message: 'Security risk: Could not verify device identity.');
      }

      if (userMatch.deviceId == null || userMatch.deviceId!.isEmpty) {
        // 1st login — device bind
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({'deviceId': currentDeviceId});
        userData['deviceId'] = currentDeviceId;
        _currentUser = UserModel.fromJson(userData);
      } else if (userMatch.deviceId != currentDeviceId) {
        // Others device login try
        await FirebaseAuth.instance.signOut();
        return AuthResult(
          success: false,
          message: 'Account linked to another device. Contact Admin.',
        );
      } else {
        _currentUser = userMatch;
      }

      _token = jwtToken;
      await _saveSession(_currentUser!, _token!);
      startUserSync(userId); // রিয়েল-টাইম সিঙ্ক চালু
      return AuthResult(success: true, user: _currentUser, token: _token);

    } catch (e) {
      debugPrint('LOGIN ERROR TYPE: ${e.runtimeType}');
      debugPrint('LOGIN ERROR: $e');

      // FirebaseAuthException — Web এবং Android দুটোতেই কাজ করবে
      if (e is FirebaseAuthException) {
        return AuthResult(
          success: false,
          message: _friendlyAuthError(e.code),
        );
      }

      // অন্য যেকোনো error
      final msg = e.toString();
      if (msg.contains('FirebaseAuthException') || msg.contains('firebase_auth')) {
        return AuthResult(
          success: false,
          message: 'Email বা Password ভুল। আবার চেষ্টা করো।',
        );
      }

      return AuthResult(success: false, message: msg);
    }
  }

  // ─── Firebase error alert ────────────────────
  String _friendlyAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'এই email দিয়ে কোনো account নেই।';
      case 'wrong-password':
        return 'Password ভুল। আবার চেষ্টা করো।';
      case 'invalid-email':
        return 'Email address সঠিক না।';
      case 'user-disabled':
        return 'এই account disabled। Admin-এর সাথে যোগাযোগ করো।';
      case 'too-many-requests':
        return 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পরে আবার চেষ্টা করো।';
      case 'network-request-failed':
        return 'Internet connection চেক করো।';
      case 'invalid-credential':
        return 'Email বা Password ভুল।';
      default:
        return 'Login failed ($code). আবার চেষ্টা করো।';
    }
  }

  // ─── Logout ──────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    _userDocSub?.cancel(); // লগআউট করার সময় লিসেনার বন্ধ করে দেওয়া হচ্ছে
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}