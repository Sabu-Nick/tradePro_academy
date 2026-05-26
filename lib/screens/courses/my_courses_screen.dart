// lib/screens/courses/my_courses_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/course_model.dart';
import '../../services/auth_service.dart';
import '../../services/course_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/course_card.dart';
import '../../widgets/loading_shimmer.dart';
import 'course_detail_screen.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});
  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  List<CourseModel> _myCourses = [];
  List<CourseModel> _allCourses = [];
  List<String> _myIds = [];
  bool _loading = true;

  // রিয়েল-টাইম আপডেটের জন্য স্ট্রীম সাবস্ক্রিপশন
  StreamSubscription? _coursesSub;
  StreamSubscription? _myIdsSub;

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  void _initStreams() {
    setState(() => _loading = true);

    // ১. সব পাবলিশড কোর্সের রিয়েল-টাইম আপডেট শোনা
    _coursesSub = CourseService().streamAllCourses().listen((courses) {
      _allCourses = courses;
      _processData();
    });

    // ২. স্টুডেন্টের অ্যাসাইন করা কোর্স আইডির রিয়েল-টাইম আপডেট শোনা
    _myIdsSub = CourseService().streamMyCourseIds().listen((ids) {
      _myIds = ids;
      _processData();
    });
  }

  void _processData() {
    if (!mounted) return;

    final user = AuthService().currentUser;
    final isAdmin = user?.isAdmin ?? false;

    // Admin হলে সব কোর্স দেখাবে, Student হলে শুধু Assigned গুলো
    final myCourses = isAdmin
        ? _allCourses
        : _allCourses.where((c) => _myIds.contains(c.id)).toList();

    setState(() {
      _myCourses = myCourses;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _coursesSub?.cancel();
    _myIdsSub?.cancel();
    super.dispose();
  }

  Future<void> _manualRefresh() async {
    _processData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(title: const Text('My Courses')),
      body: _loading
          ? const LoadingShimmer()
          : _myCourses.isEmpty
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline,
                color: AppTheme.textSecondary, size: 56),
            const SizedBox(height: 16),
            Text('No courses assigned yet',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Please contact your Admin to get access.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _manualRefresh,
        color: AppTheme.accent,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _myCourses.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => CourseCard(
            course: _myCourses[i],
            showAccess: true, // এখানে Access Granted দেখাবে
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CourseDetailScreen(
                    courseId: _myCourses[i].id),
              ),
            ),
          ),
        ),
      ),
    );
  }
}