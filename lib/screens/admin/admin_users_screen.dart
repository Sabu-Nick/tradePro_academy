// lib/screens/admin/admin_users_screen.dart
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../models/course_model.dart';
import '../../services/admin_service.dart';
import '../../services/course_service.dart';
import '../../utils/app_theme.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<UserModel> _users = [];
  List<UserModel> _filteredUsers = []; // Search filter er jonno list
  bool _loading = true;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchCtrl.addListener(_onSearchChanged); // Search listener
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final users = await AdminService().getAllUsers();
      // Reverse kora hoyeche jate new students upore thake
      final sortedUsers = users.reversed.toList();
      setState(() {
        _users = sortedUsers;
        _filteredUsers = sortedUsers;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _showError(e.toString());
    }
  }

  void _onSearchChanged() {
    final query = _searchCtrl.text.toLowerCase();
    setState(() {
      _filteredUsers = _users.where((user) {
        return user.name.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.danger),
    );
  }

  Future<void> _createUserDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Create User'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  style: const TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              TextField(controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                  style: const TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              TextField(controller: passCtrl, obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  style: const TextStyle(color: AppTheme.textPrimary)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await AdminService().createUser(
                  name: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  password: passCtrl.text,
                );
                _loadUsers();
              } catch (e) { _showError(e.toString()); }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditUserSheet(UserModel user) async {
    List<CourseModel> allCourses = [];
    try { allCourses = await CourseService().getAllCourses(); } catch (_) {}

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _EditUserForm(
          user: user,
          allCourses: allCourses,
          onSave: (name, email, pass, selectedCourses, resetDev) async {
            Navigator.pop(context);
            try {
              await AdminService().updateUser(
                userId: user.id,
                name: name,
                email: email,
                password: pass,
                assignedCourseIds: selectedCourses,
                resetDevice: resetDev,
              );
              _loadUsers();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('User updated!'), backgroundColor: AppTheme.accent),
              );
            } catch (e) { _showError(e.toString()); }
          },
          onDelete: () async {
            Navigator.pop(context); // bottom sheet বন্ধ করো
            final confirm = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: AppTheme.bgCard,
                title: const Text('Delete User?'),
                content: Text(
                  '\"${user.name}\" কে permanently delete করা হবে।\nএটা undo করা যাবে না।',
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
            if (confirm != true) return;
            try {
              await AdminService().deleteUser(user.id);
              _loadUsers();
            } catch (e) { _showError(e.toString()); }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: const Text('Users Management'),
        // Search Field in bottom of AppBar
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                filled: true,
                fillColor: AppTheme.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadUsers,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createUserDialog,
        backgroundColor: AppTheme.accent,
        foregroundColor: AppTheme.bgDark,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add User'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _filteredUsers.isEmpty
          ? const Center(child: Text('No users found.'))
          : RefreshIndicator(
        onRefresh: _loadUsers,
        color: AppTheme.accent,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: _filteredUsers.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final u = _filteredUsers[i];
            return _UserTile(
              user: u,
              onTap: () => _showEditUserSheet(u),
            );
          },
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;
  const _UserTile({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // এখানে isDeviceBound চেকটি যুক্ত করা হয়েছে
    final bool isDeviceBound = user.deviceId != null && user.deviceId!.isNotEmpty;

    return InkWell(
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
            CircleAvatar(
              backgroundColor: AppTheme.bgSurface,
              radius: 22,
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                style: const TextStyle(
                    color: AppTheme.accent,
                    fontFamily: 'DisplayFont',
                    fontWeight: FontWeight.w700,
                    fontSize: 18),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(user.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      if (user.isAdmin) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.accentSecondary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('Admin',
                              style: TextStyle(
                                  color: AppTheme.accentSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(user.email,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        isDeviceBound
                            ? Icons.phone_android_rounded
                            : Icons.phone_disabled_rounded,
                        size: 12,
                        color: isDeviceBound
                            ? AppTheme.accent
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isDeviceBound ? 'Device bound' : 'No device',
                        style: TextStyle(
                            fontSize: 11,
                            color: isDeviceBound
                                ? AppTheme.accent
                                : AppTheme.textSecondary),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.play_circle_outline,
                          size: 12, color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${user.assignedCourseIds.length} course(s)',
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_rounded, color: AppTheme.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _EditUserForm extends StatefulWidget {
  final UserModel user;
  final List<CourseModel> allCourses;
  final Function(String name, String email, String password, List<String> courses, bool resetDevice) onSave;
  final VoidCallback onDelete;

  const _EditUserForm({
    required this.user,
    required this.allCourses,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<_EditUserForm> createState() => _EditUserFormState();
}

class _EditUserFormState extends State<_EditUserForm> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _passCtrl;

  List<String> _selectedCourses = [];
  bool _resetDevice = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _emailCtrl = TextEditingController(text: widget.user.email);
    _passCtrl = TextEditingController();
    _selectedCourses = List.from(widget.user.assignedCourseIds);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Edit User', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),

          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Name'),
            style: const TextStyle(color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailCtrl,
            decoration: const InputDecoration(labelText: 'Email'),
            style: const TextStyle(color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'New Password (Optional)',
              hintText: 'Leave empty to keep current password',
            ),
            style: const TextStyle(color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 20),

          if (widget.allCourses.isNotEmpty) ...[
            Text('Course Access', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: widget.allCourses.map((course) {
                  final isAssigned = _selectedCourses.contains(course.id);
                  return CheckboxListTile(
                    activeColor: AppTheme.accent,
                    checkColor: AppTheme.bgDark,
                    title: Text(course.title, style: const TextStyle(fontSize: 14)),
                    value: isAssigned,
                    onChanged: (bool? val) {
                      setState(() {
                        if (val == true) {
                          _selectedCourses.add(course.id);
                        } else {
                          _selectedCourses.remove(course.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // এখানেও isNotEmpty চেক করা হয়েছে যাতে নো ডিভাইস অবস্থায় রিসেট বাটন না আসে
          if (widget.user.deviceId != null && widget.user.deviceId!.isNotEmpty) ...[
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppTheme.accentSecondary,
              checkColor: AppTheme.bgDark,
              title: const Text('Reset Device Binding', style: TextStyle(color: AppTheme.accentSecondary)),
              subtitle: const Text('Forces user to log in again on a new device', style: TextStyle(fontSize: 12)),
              value: _resetDevice,
              onChanged: (val) => setState(() => _resetDevice = val ?? false),
            ),
            const SizedBox(height: 20),
          ],

          Row(
            children: [
              IconButton(
                onPressed: widget.onDelete,
                icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.danger),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  widget.onSave(
                    _nameCtrl.text.trim(),
                    _emailCtrl.text.trim(),
                    _passCtrl.text.trim(),
                    _selectedCourses,
                    _resetDevice,
                  );
                },
                child: const Text('Update User'),
              ),
            ],
          )
        ],
      ),
    );
  }
}