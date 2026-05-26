// lib/screens/courses/course_detail_screen.dart
import 'dart:async'; // StreamSubscription এর জন্য
import 'package:flutter/material.dart';
import '../../models/course_model.dart';
import '../../services/course_service.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/loading_shimmer.dart';
import 'video_player_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});
  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  CourseModel? _course;
  bool _loading = true;

  // রিয়েল-টাইম অ্যাক্সেস ট্র্যাকিং
  List<String> _myIds = [];
  StreamSubscription<List<String>>? _myIdsSub;

  @override
  void initState() {
    super.initState();
    // ইনিশিয়ালি কারেন্ট ইউজারের ডাটা সেট করে নেওয়া
    _myIds = AuthService().currentUser?.assignedCourseIds ?? [];
    _loadCourse();
    _initAccessStream();
  }

  void _initAccessStream() {
    // ফায়ারবেস থেকে রিয়েল-টাইম আপডেট শোনা
    _myIdsSub = CourseService().streamMyCourseIds().listen((ids) {
      if (mounted) {
        // ─── FIX (Bug 11): Unnecessary Rebuild (Double Rebuild) রোধ করা হলো ───
        // যদি স্ট্রিমের নতুন ডাটা এবং লোকাল ডাটা হুবহু মিলে যায়, তাহলে setState স্কিপ করবে
        if (_myIds.join(',') != ids.join(',')) {
          setState(() {
            _myIds = ids;
          });
        }
      }
    });
  }

  Future<void> _loadCourse() async {
    try {
      final course = await CourseService().getCourseById(widget.courseId);
      if (mounted) {
        setState(() {
          _course = course;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    _myIdsSub?.cancel(); // স্ক্রিন থেকে বের হলে লিসেনার বন্ধ
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppTheme.bgDark,
        appBar: AppBar(),
        body: const LoadingShimmer(),
      );
    }

    if (_course == null) {
      return Scaffold(
        backgroundColor: AppTheme.bgDark,
        appBar: AppBar(),
        body: const Center(child: Text('Course not found')),
      );
    }

    final c = _course!;

    // ডাইনামিক অ্যাক্সেস চেক
    final bool hasAccess = AuthService().isAdmin || _myIds.contains(c.id);

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: CustomScrollView(
        slivers: [
          // ── Course Header ─────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppTheme.bgDark,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // --- Course Thumbnail Image ---
                  c.thumbnailUrl != null && c.thumbnailUrl!.isNotEmpty
                      ? Image.network(
                    c.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppTheme.bgSurface,
                      child: const Icon(Icons.broken_image, color: AppTheme.textSecondary),
                    ),
                  )
                      : Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF001F3F), AppTheme.bgDark],
                      ),
                    ),
                  ),

                  // Dark Overlay for text readability
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.3),
                          AppTheme.bgDark.withOpacity(0.8),
                        ],
                      ),
                    ),
                  ),

                  // Center Play Icon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_circle_filled_rounded,
                          color: AppTheme.accent, size: 48),
                    ),
                  ),
                ],
              ),
              title: Text(c.title,
                  style: const TextStyle(
                      fontFamily: 'DisplayFont', fontSize: 16)),
            ),
          ),

          // ── Course Info ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Access badge
                  Row(
                    children: [
                      _LevelBadge(label: c.level),
                      const SizedBox(width: 8),
                      _LevelBadge(
                        label: hasAccess ? '✓ Access Granted' : '🔒 No Access',
                        color: hasAccess
                            ? AppTheme.accent
                            : AppTheme.danger,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(c.description,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 16),

                  // Stats row (Updated to use totalDurationLabel)
                  Row(
                    children: [
                      _InfoPill(
                          icon: Icons.video_library_outlined,
                          label: '${c.lessonCount} Lessons'),
                      const SizedBox(width: 12),
                      _InfoPill(
                          icon: Icons.timer_outlined,
                          label: c.totalDurationLabel), // এখানে পরিবর্তন করা হয়েছে
                    ],
                  ),

                  const SizedBox(height: 28),
                  Text('Lessons',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // ── Lesson List ───────────────────────────────────────────────
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, i) {
                final lesson = c.lessons
                    .where((l) => l.isPublished)
                    .toList()[i];
                return _LessonTile(
                  lesson: lesson,
                  index: i + 1,
                  hasAccess: hasAccess,
                  onTap: () {
                    if (!hasAccess) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'You do not have access to this course. Contact Admin.'),
                          backgroundColor: AppTheme.danger,
                        ),
                      );
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VideoPlayerScreen(lesson: lesson, courseTitle: c.title, courseId: c.id),
                      ),
                    );
                  },
                );
              },
              childCount:
              c.lessons.where((l) => l.isPublished).length,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _LevelBadge({required this.label, this.color = AppTheme.accentSecondary});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.4)),
    ),
    child: Text(label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
  );
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoPill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: AppTheme.textSecondary, size: 16),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}

class _LessonTile extends StatelessWidget {
  final LessonModel lesson;
  final int index;
  final bool hasAccess;
  final VoidCallback onTap;

  const _LessonTile({
    required this.lesson,
    required this.index,
    required this.hasAccess,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: hasAccess
                      ? AppTheme.accent.withOpacity(0.15)
                      : AppTheme.bgSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: hasAccess
                      ? Text('$index',
                      style: const TextStyle(
                          color: AppTheme.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 14))
                      : const Icon(Icons.lock_outline,
                      color: AppTheme.textSecondary, size: 16),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lesson.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 14)),
                    if (lesson.durationMinutes > 0)
                      Text('${lesson.durationMinutes} min',
                          style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              Icon(
                hasAccess ? Icons.play_circle_outline : Icons.lock_rounded,
                color: hasAccess ? AppTheme.accent : AppTheme.textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}