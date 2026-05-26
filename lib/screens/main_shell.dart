// lib/screens/main_shell.dart
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import 'auth/login_screen.dart';

// Admin Screens
import 'admin/admin_dashboard_screen.dart';
import 'admin/admin_users_screen.dart';
import 'admin/admin_courses_screen.dart';


// Student Screens
import 'courses/all_courses_screen.dart';
import 'courses/my_courses_screen.dart';
import 'home/home_screen.dart';


class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _onLogout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = AuthService().isAdmin;

    // ─── ADMIN CONFIGURATION ──────────────────────────────────────────
    final List<Widget> adminScreens = [
      const AdminDashboardScreen(),
      const AdminUsersScreen(),
      const AdminCoursesScreen(),
    ];

    final List<BottomNavigationBarItem> adminNavItems = [
      const BottomNavigationBarItem(
        icon: Icon(Icons.dashboard_rounded),
        label: 'Home',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.people_alt_rounded),
        label: 'Students',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.video_library_rounded),
        label: 'Courses',
      ),
    ];

    // ─── STUDENT CONFIGURATION ────────────────────────────────────────
    final List<Widget> studentScreens = [
      const HomeScreen(),
      const AllCoursesScreen(),
      const MyCoursesScreen(),
    ];

    final List<BottomNavigationBarItem> studentNavItems = [
      BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
      BottomNavigationBarItem(icon: Icon(Icons.explore_rounded), label: 'Explore'),
      BottomNavigationBarItem(icon: Icon(Icons.play_lesson_rounded), label: 'My Courses'),
    ];

    final currentScreens = isAdmin ? adminScreens : studentScreens;
    final currentNavItems = isAdmin ? adminNavItems : studentNavItems;

    if (_currentIndex >= currentScreens.length) {
      _currentIndex = 0;
    }

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      // ─── DYNAMIC TOP BAR ─────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: AppTheme.bgCard,
        elevation: 0,
        centerTitle: false,
        title: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAdmin ? 'TradePro Academy' : 'TradePro Academy',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.accent,
                  fontFamily: 'DisplayFont',
                ),
              ),
              if (isAdmin)
                const Text(
                  'system control',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: IconButton(
              onPressed: _onLogout,
              icon: const Icon(Icons.login, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: IndexedStack(
        index: _currentIndex,
        children: currentScreens,
      ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: currentNavItems,
          backgroundColor: AppTheme.bgCard,
          selectedItemColor: AppTheme.accent,
          unselectedItemColor: AppTheme.textSecondary,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        ),
      ),
    );
  }
}