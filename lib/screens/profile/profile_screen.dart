// lib/screens/profile/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _deviceId = '';

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
    final id = await AuthService().getDeviceId();
    if (mounted) setState(() => _deviceId = id);
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log Out',
                style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await AuthService().logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) return const SizedBox();

    // নতুন লজিক: ডিভাইস আইডি null নয় এবং ফাঁকাও নয়, সেটা চেক করা হচ্ছে
    final bool isDeviceBound = user.deviceId != null && user.deviceId!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Avatar & Name ─────────────────────────────────────────────
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppTheme.bgSurface,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: AppTheme.accent,
                      fontSize: 36,
                      fontFamily: 'DisplayFont',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(user.name,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(user.email,
                    style: Theme.of(context).textTheme.bodyMedium),
                if (user.isAdmin)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.accentSecondary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppTheme.accentSecondary.withOpacity(0.4)),
                      ),
                      child: const Text('Administrator',
                          style: TextStyle(
                              color: AppTheme.accentSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ── Account Info ──────────────────────────────────────────────
          _SectionHeader(title: 'Account'),
          _InfoTile(label: 'Full Name', value: user.name),
          _InfoTile(label: 'Email', value: user.email),
          // অ্যাডমিনদের জন্য কোর্স সংখ্যা না দেখালেও চলে
          if (!user.isAdmin)
            _InfoTile(
              label: 'Courses Assigned',
              value: '${user.assignedCourseIds.length}',
            ),
          const SizedBox(height: 20),

          // ── Security ──────────────────────────────────────────────────
          _SectionHeader(title: 'Device Security'),
          _InfoTile(
            label: 'Current Device ID',
            value: _deviceId.isNotEmpty ? _deviceId : 'Loading...',
            canCopy: true,
          ),
          _InfoTile(
            label: 'Device Binding',
            // এখানে isDeviceBound ভ্যারিয়েবলটি ব্যবহার করা হলো
            value: user.isAdmin
                ? 'Disabled for Admin'
                : (isDeviceBound ? 'Bound to this device' : 'Not bound yet'),
            valueColor: user.isAdmin
                ? AppTheme.textSecondary
                : (isDeviceBound ? AppTheme.accent : AppTheme.accentSecondary),
          ),
          _InfoTile(
            label: 'Screen Protection',
            value: 'Active on video playback',
            valueColor: AppTheme.accent,
          ),
          const SizedBox(height: 32),

          // ── Logout ────────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded, color: AppTheme.danger),
              label: const Text('Log Out',
                  style: TextStyle(color: AppTheme.danger)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.danger.withOpacity(0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: AppTheme.textSecondary, letterSpacing: 0.8)),
  );
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool canCopy;
  const _InfoTile({
    required this.label,
    required this.value,
    this.valueColor,
    this.canCopy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor ?? AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (canCopy)
            IconButton(
              icon: const Icon(Icons.copy, size: 16,
                  color: AppTheme.textSecondary),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Device ID copied'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}