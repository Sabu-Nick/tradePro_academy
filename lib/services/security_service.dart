// lib/services/security_service.dart
import 'package:flutter/foundation.dart'; // kIsWeb এবং debugPrint এর জন্য
import 'package:screen_protector/screen_protector.dart';

class SecurityService {
  static final SecurityService _instance = SecurityService._internal();
  factory SecurityService() => _instance;
  SecurityService._internal();

  // ─── Enable Screen Protection (Android & iOS) ──────────────────────────
  Future<void> enableScreenProtection() async {
    if (kIsWeb) return; // ওয়েবে সিকিউরিটি ফিচার স্কিপ করবে
    try {
      await ScreenProtector.preventScreenshotOn();
    } catch (e) {
      debugPrint('Screen Protection Enable Error: $e');
    }
  }

  // ─── Disable Screen Protection ─────────────────────────────────────────
  Future<void> disableScreenProtection() async {
    if (kIsWeb) return;
    try {
      await ScreenProtector.preventScreenshotOff();
    } catch (e) {
      debugPrint('Screen Protection Disable Error: $e');
    }
  }

  /// Call this when entering any video player screen
  Future<void> onEnterVideoPlayer() => enableScreenProtection();

  /// Call this when leaving any video player screen
  Future<void> onLeaveVideoPlayer() => disableScreenProtection();
}