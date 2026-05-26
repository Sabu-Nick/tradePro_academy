// lib/screens/admin/admin_courses_screen.dart
import 'package:flutter/material.dart';
import '../../models/course_model.dart';
import '../../services/course_service.dart';
import '../../utils/app_theme.dart';

class AdminCoursesScreen extends StatefulWidget {
  const AdminCoursesScreen({super.key});
  @override
  State<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends State<AdminCoursesScreen> {
  List<CourseModel> _courses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  // ডিলিট করার আগে কনফার্মেশন অ্যালার্ট ডায়ালগ
  Future<void> _confirmDeleteDialog({
    required String title,
    required String content,
    required VoidCallback onConfirm,
  }) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(color: AppTheme.textPrimary)),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: Text(content, style: const TextStyle(color: AppTheme.textSecondary)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('Delete', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
  }

  // লেসন ডিলিট করার হ্যান্ডেলার
  Future<void> _handleDeleteLesson(String courseId, String lessonId) async {
    try {
      await CourseService().deleteLesson(courseId, lessonId);
      _loadCourses();
      _showSnack('Lesson deleted successfully!');
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _loadCourses() async {
    setState(() => _loading = true);
    try {
      // এখানে getAllCourses() এর বদলে getAdminAllCourses() ব্যবহার করা হলো
      // যাতে অ্যাডমিন হাইড করা কোর্সগুলোও দেখতে পারে।
      final courses = await CourseService().getAdminAllCourses();
      setState(() { _courses = courses; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppTheme.danger : AppTheme.accent,
    ));
  }

  Future<void> _editCourseDialog(CourseModel course) async {
    final titleCtrl = TextEditingController(text: course.title);
    final descCtrl = TextEditingController(text: course.description);
    final thumbCtrl = TextEditingController(text: course.thumbnailUrl ?? '');
    final levelCtrl = TextEditingController(text: course.level);

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Course Details'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 12),
                TextField(controller: thumbCtrl, decoration: const InputDecoration(labelText: 'Thumbnail URL')),
                const SizedBox(height: 12),
                TextField(controller: levelCtrl, decoration: const InputDecoration(labelText: 'Level')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await CourseService().updateCourse(course.id, {
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'thumbnailUrl': thumbCtrl.text.trim(),
                  'level': levelCtrl.text.trim(),
                });
                _loadCourses();
                _showSnack('Course updated!');
              } catch (e) { _showSnack(e.toString(), isError: true); }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  Future<void> _createCourseDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final thumbCtrl = TextEditingController();
    final levelCtrl = TextEditingController(text: 'Beginner');

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('New Course'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Course Title')),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 12),
                TextField(controller: thumbCtrl, decoration: const InputDecoration(labelText: 'Thumbnail URL')),
                const SizedBox(height: 12),
                TextField(controller: levelCtrl, decoration: const InputDecoration(labelText: 'Level')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await CourseService().createCourse({
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'thumbnailUrl': thumbCtrl.text.trim(),
                  'level': levelCtrl.text.trim(),
                });
                _loadCourses();
                _showSnack('Course created!');
              } catch (e) { _showSnack(e.toString(), isError: true); }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _addLessonDialog(CourseModel course) async {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final durCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Add Lesson to\n${course.title}', style: const TextStyle(fontSize: 16)),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Lesson Title')),
                const SizedBox(height: 12),
                TextField(controller: urlCtrl, decoration: const InputDecoration(labelText: 'YouTube URL / Video ID')),
                const SizedBox(height: 12),
                TextField(controller: durCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duration (min)')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await CourseService().addLesson(course.id, {
                  'title': titleCtrl.text.trim(),
                  'youtubeUrl': urlCtrl.text.trim(),
                  'durationMinutes': int.tryParse(durCtrl.text.trim()) ?? 0,
                  'order': course.lessonCount + 1,
                  'isPublished': true,
                });
                _loadCourses();
                _showSnack('Lesson added!');
              } catch (e) { _showSnack(e.toString(), isError: true); }
            },
            child: const Text('Add Lesson'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: const Text('Manage Courses'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadCourses)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCourseDialog,
        backgroundColor: AppTheme.accent,
        foregroundColor: AppTheme.bgDark,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Course', style: TextStyle(fontFamily: 'DisplayFont', fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _courses.isEmpty
          ? const Center(child: Text('No courses yet.'))
          : RefreshIndicator(
        onRefresh: _loadCourses,
        color: AppTheme.accent,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: _courses.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _AdminCourseTile(
            course: _courses[i],
            onEdit: () => _editCourseDialog(_courses[i]),
            onAddLesson: () => _addLessonDialog(_courses[i]),
            onTogglePublish: (val) async {
              await CourseService().togglePublish(_courses[i].id, val);
              _loadCourses();
            },
            onDelete: () {
              // কোর্স ডিলিট করার আগে অ্যালার্ট
              _confirmDeleteDialog(
                title: 'Delete Course',
                content: 'Are you sure you want to delete the entire course "${_courses[i].title}"?',
                onConfirm: () async {
                  await CourseService().deleteCourse(_courses[i].id);
                  _loadCourses();
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AdminCourseTile extends StatelessWidget {
  final CourseModel course;
  final VoidCallback onEdit;
  final VoidCallback onAddLesson;
  final Function(bool) onTogglePublish;
  final VoidCallback onDelete;

  const _AdminCourseTile({
    required this.course,
    required this.onEdit,
    required this.onAddLesson,
    required this.onTogglePublish,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(color: AppTheme.bgSurface, borderRadius: BorderRadius.circular(8)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: course.thumbnailUrl != null ? Image.network(course.thumbnailUrl!, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.image)) : const Icon(Icons.image),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: Theme.of(context).textTheme.titleMedium),
                    Text('${course.lessonCount} lessons · ${course.level}', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              Switch(value: course.isPublished, onChanged: onTogglePublish, activeColor: AppTheme.accent),
            ],
          ),
          const SizedBox(height: 12),

          if (course.lessons.isNotEmpty)
            ...course.lessons.map((l) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.play_circle_outline, size: 14, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.title, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))),

                  // লেসন ডিলিট বাটন এবং কনফার্মেশন অ্যালার্ট
                  GestureDetector(
                    onTap: () {
                      final state = context.findAncestorStateOfType<_AdminCoursesScreenState>();
                      state?._confirmDeleteDialog(
                        title: 'Delete Lesson',
                        content: 'Are you sure you want to remove "${l.title}"?',
                        onConfirm: () => state._handleDeleteLesson(course.id, l.id),
                      );
                    },
                    child: const Icon(Icons.close, size: 16, color: AppTheme.danger),
                  ),
                ],
              ),
            )),

          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit, size: 16), label: const Text('Edit')),
              const SizedBox(width: 8),
              TextButton.icon(onPressed: onAddLesson, icon: const Icon(Icons.add, size: 16), label: const Text('Add Lesson')),
              const Spacer(),
              IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline, color: AppTheme.danger, size: 20)),
            ],
          ),
        ],
      ),
    );
  }
}