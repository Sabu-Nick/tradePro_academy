// lib/screens/home/home_screen.dart
import 'dart:async'; // StreamSubscription এর জন্য
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/course_service.dart';
import '../../services/progress_service.dart';
import '../../models/course_model.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_constants.dart';
import '../courses/course_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<CourseModel> _myCourses = [];   // assigned courses
  List<CourseModel> _allCourses = [];  // সব courses
  Map<String, double> _progressMap = {}; // courseId → 0.0~1.0
  bool _loading = true;

  // রিয়েল-টাইম আপডেটের জন্য
  StreamSubscription? _coursesSub;
  StreamSubscription? _myIdsSub;
  List<String> _myIds = [];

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

  Future<void> _processData() async {
    if (!mounted) return;

    final user = AuthService().currentUser;
    final userId = user?.id ?? '';
    final isAdmin = user?.isAdmin ?? false;

    // Admin হলে সব কোর্স দেখাবে, Student হলে শুধু Assigned গুলো
    final myCourses = isAdmin
        ? _allCourses
        : _allCourses.where((c) => _myIds.contains(c.id)).toList();

    // Assigned courses-এর progress bulk load করো
    final lessonCounts = {
      for (final c in myCourses) c.id: c.lessonCount,
    };

    final progressMap = await ProgressService().getBulkProgress(
      userId: userId,
      courseLessonCounts: lessonCounts,
    );

    if (mounted) {
      setState(() {
        _myCourses = myCourses;
        _progressMap = progressMap;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    // স্ক্রিন থেকে বের হলে Stream বন্ধ করে দেওয়া
    _coursesSub?.cancel();
    _myIdsSub?.cancel();
    super.dispose();
  }

  void _goToCourse(String courseId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(courseId: courseId),
      ),
    ).then((_) => _processData()); // screen থেকে ফিরলে progress refresh
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final firstName = user?.name.split(' ').first ?? 'Trader';

    // Explore Courses-এ এখন ডাটাবেসের সবগুলো কোর্স দেখাবে
    final exploreCourses = _allCourses;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: SafeArea(
        child: _loading
            ? const Center(
            child: CircularProgressIndicator(color: AppTheme.accent))
            : RefreshIndicator(
          onRefresh: _processData,
          color: AppTheme.accent,
          child: CustomScrollView(
            slivers: [
              // ── Greeting ──────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good day, $firstName 👋',
                              style:
                              Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppConstants.appTagline,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppTheme.accent),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        backgroundColor: AppTheme.bgSurface,
                        radius: 22,
                        child: Text(
                          firstName[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.accent,
                            fontFamily: 'DisplayFont',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Promo Slider ──────────────────────────────────
              const SliverToBoxAdapter(
                child: _PromoSlider(),
              ),

              // ── Assigned Courses with Progress ─────────────────
              if (_myCourses.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: Row(
                      children: [
                        Text(
                          'My Courses',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.accent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_myCourses.length}',
                            style: const TextStyle(
                              color: AppTheme.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, i) {
                      final course = _myCourses[i];
                      final progress = _progressMap[course.id] ?? 0.0;
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: _AssignedCourseCard(
                          course: course,
                          progress: progress,
                          onTap: () => _goToCourse(course.id),
                        ),
                      );
                    },
                    childCount: _myCourses.length,
                  ),
                ),
              ] else ...[
                // Assigned course নেই
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.lock_outline,
                              color: AppTheme.textSecondary, size: 36),
                          const SizedBox(height: 12),
                          Text(
                            'No courses assigned yet',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Contact admin to get access to courses.',
                            style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              // ── All Courses (Explore Courses - Grid View) ──────────────
              if (exploreCourses.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Text(
                      'Explore Courses',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, // এক সারিতে ২টা করে কোর্স
                      crossAxisSpacing: 16, // ডানে-বামে গ্যাপ
                      mainAxisSpacing: 16, // উপরে-নিচে গ্যাপ
                      childAspectRatio: 0.85, // কার্ডের হাইট এবং ওয়েইথ এর অনুপাত
                    ),
                    delegate: SliverChildBuilderDelegate(
                          (context, i) => _GridCourseCard(
                        course: exploreCourses[i],
                        onTap: () => _goToCourse(exploreCourses[i].id),
                      ),
                      childCount: exploreCourses.length,
                    ),
                  ),
                ),
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Promo Slider Widget ──────────────────────────────────────────────────────
class _PromoSlider extends StatefulWidget {
  const _PromoSlider();

  @override
  State<_PromoSlider> createState() => _PromoSliderState();
}

class _PromoSliderState extends State<_PromoSlider> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  final List<Map<String, String>> _slides = [
    {
      'image': 'https://images.unsplash.com/photo-1744782211816-c5224434614f?q=80&w=1170&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
      'quote': 'Master the markets with patience and discipline.',
    },
    {
      'image': 'https://images.unsplash.com/photo-1629339941379-da30348cdba6?q=80&w=1172&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
      'quote': 'Consistency is the ultimate key to trading success.',
    },
    {
      'image': 'https://plus.unsplash.com/premium_photo-1661725036006-f8766c0174b6?q=80&w=1169&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
      'quote': 'Elevate your skills. Every expert was once a beginner.',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Auto-scroll timer setup (প্রতি ৪ সেকেন্ডে স্লাইড চেঞ্জ হবে)
    _timer = Timer.periodic(const Duration(seconds: 4), (Timer timer) {
      if (_currentPage < _slides.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeIn,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() {
                _currentPage = page;
              });
            },
            itemCount: _slides.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Background Image
                      Image.network(
                        _slides[index]['image']!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: AppTheme.bgSurface,
                          child: const Icon(Icons.image_not_supported, color: AppTheme.textSecondary),
                        ),
                      ),
                      // Dark Gradient Overlay (যেন টেক্সট পড়া যায়)
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.8),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      // Motivational Text
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Text(
                          _slides[index]['quote']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                            shadows: [
                              Shadow(
                                color: Colors.black87,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Dot Indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _slides.length,
                (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: _currentPage == index ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: _currentPage == index ? AppTheme.accent : AppTheme.textSecondary.withOpacity(0.5),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Explore Course Grid Card ────────────────────────────────────────────────
class _GridCourseCard extends StatelessWidget {
  final CourseModel course;
  final VoidCallback onTap;

  const _GridCourseCard({required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail Image
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppTheme.bgSurface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  child: course.thumbnailUrl != null && course.thumbnailUrl!.isNotEmpty
                      ? Image.network(
                    course.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.play_circle_filled_rounded,
                        color: AppTheme.accent,
                        size: 32),
                  )
                      : const Icon(Icons.play_circle_filled_rounded,
                      color: AppTheme.accent, size: 32),
                ),
              ),
            ),
            // Course Details
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 13, height: 1.2),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.play_circle_outline, size: 14, color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          // এখানে লেসন সংখ্যার সাথে মোট সময় যুক্ত করা হয়েছে
                          '${course.lessonCount} lessons • ${course.totalDurationLabel}',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Assigned Course Card with Progress Bar ────────────────────────────────────
class _AssignedCourseCard extends StatelessWidget {
  final CourseModel course;
  final double progress; // 0.0 → 1.0
  final VoidCallback onTap;

  const _AssignedCourseCard({
    required this.course,
    required this.progress,
    required this.onTap,
  });

  String get _progressLabel {
    if (progress == 0.0) return 'Not started';
    if (progress >= 1.0) return 'Completed ✓';
    final done = (progress * course.lessonCount).round();
    return '$done / ${course.lessonCount} lessons';
  }

  Color get _progressColor {
    if (progress >= 1.0) return AppTheme.accent;
    if (progress > 0) return AppTheme.accentSecondary;
    return AppTheme.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: progress > 0
                ? AppTheme.accent.withOpacity(0.3)
                : AppTheme.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Thumbnail
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.bgSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: course.thumbnailUrl != null &&
                        course.thumbnailUrl!.isNotEmpty
                        ? Image.network(
                      course.thumbnailUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.play_circle_filled_rounded,
                          color: AppTheme.accent,
                          size: 28),
                    )
                        : const Icon(Icons.play_circle_filled_rounded,
                        color: AppTheme.accent, size: 28),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 12, color: AppTheme.accent),
                          const SizedBox(width: 4),
                          const Text(
                            'Access Granted',
                            style: TextStyle(
                                color: AppTheme.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.textSecondary),
              ],
            ),

            const SizedBox(height: 14),

            // Progress bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _progressLabel,
                  style: TextStyle(
                    color: _progressColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(
                    color: _progressColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppTheme.bgSurface,
                valueColor: AlwaysStoppedAnimation<Color>(_progressColor),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}