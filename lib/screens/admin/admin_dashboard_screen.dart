// lib/screens/admin/admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../services/course_service.dart';
import '../../utils/app_theme.dart';
import 'admin_users_screen.dart';
import 'admin_courses_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<UserModel> _allUsers = [];
  List<CourseModel> _allCourses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    try {
      final users = await AdminService().getAllUsers();
      final courses = await CourseService().getAdminAllCourses();
      if (mounted) {
        setState(() {
          _allUsers = users;
          _allCourses = courses;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _getStudentCountForCourse(String courseId) {
    return _allUsers
        .where((user) => user.assignedCourseIds.contains(courseId))
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.accentSecondary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('ADMIN',
                style: TextStyle(
                    color: AppTheme.accentSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchStats,
        color: AppTheme.accent,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Welcome ───────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A1200), Color(0xFF0A0E1A)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppTheme.accentSecondary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.admin_panel_settings_rounded,
                      color: AppTheme.accentSecondary, size: 40),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Control Center',
                            style: Theme.of(context).textTheme.titleLarge),
                        Text('Manage users, courses & access',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Platform Overview Section ──────────────────────────────
            Text('Platform Overview',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.group_rounded, color: AppTheme.accent),
                  const SizedBox(width: 12),
                  const Text('Total Students:',
                      style: TextStyle(color: AppTheme.textSecondary)),
                  const Spacer(),
                  _isLoading
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(
                          '${_allUsers.where((u) => !u.isAdmin).length}',
                          style: const TextStyle(
                              color: AppTheme.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                        ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Text('Course Enrollment',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),

            _isLoading
                ? const Center(
                    child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: CircularProgressIndicator(color: AppTheme.accent),
                  ))
                : _allCourses.isEmpty
                    ? const Center(child: Text('No courses found'))
                    : GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _allCourses.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent:
                              170, // Thumbnails এর জন্য হাইট ফিক্সড করা হয়েছে
                        ),
                        itemBuilder: (context, index) {
                          final course = _allCourses[index];
                          final count = _getStudentCountForCourse(course.id);

                          return Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // --- Thumbnail ---
                                Expanded(
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: AppTheme.bgSurface,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: course.thumbnailUrl != null &&
                                              course.thumbnailUrl!.isNotEmpty
                                          ? Image.network(
                                              course.thumbnailUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error,
                                                      stackTrace) =>
                                                  const Icon(
                                                      Icons.play_circle_fill,
                                                      color: AppTheme.accent),
                                            )
                                          : const Icon(Icons.play_circle_fill,
                                              color: AppTheme.accent),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // --- Title ---
                                Text(
                                  course.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 4),
                                // --- Student Count ---
                                Row(
                                  children: [
                                    const Icon(Icons.people_alt_outlined,
                                        size: 12, color: AppTheme.accent),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$count Students',
                                      style: const TextStyle(
                                          color: AppTheme.accent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),

            const SizedBox(height: 28),

            Text('Management', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),

            _AdminCard(
              icon: Icons.people_outline_rounded,
              title: 'User Management',
              subtitle: 'Create users, assign courses, reset device bindings',
              color: AppTheme.accent,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
              ),
            ),
            const SizedBox(height: 12),

            _AdminCard(
              icon: Icons.video_library_outlined,
              title: 'Course Management',
              subtitle:
                  'Add courses, upload lessons, publish/unpublish content',
              color: AppTheme.accentSecondary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminCoursesScreen()),
              ),
            ),
            const SizedBox(height: 28),

            // ── Quick Stats ────────────────────────────────────────────────
            Text('Quick Info', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  _QuickInfoRow(
                      icon: Icons.security_rounded,
                      label: 'Device Binding',
                      value: 'Enforced'),
                  const Divider(color: AppTheme.border),
                  _QuickInfoRow(
                      icon: Icons.screen_lock_portrait_rounded,
                      label: 'Screen Protection',
                      value: 'Active'),
                  const Divider(color: AppTheme.border),
                  _QuickInfoRow(
                      label: 'Watermarking',
                      icon: Icons.branding_watermark,
                      value: 'Email-based'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AdminCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 3),
                  Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _QuickInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _QuickInfoRow(
      {required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.accent, size: 18),
            const SizedBox(width: 10),
            Expanded(
                child:
                    Text(label, style: Theme.of(context).textTheme.bodyMedium)),
            Text(value,
                style: const TextStyle(
                    color: AppTheme.accent,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ],
        ),
      );
}
