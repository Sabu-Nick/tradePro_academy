// lib/widgets/course_card.dart
import 'package:flutter/material.dart';
import '../models/course_model.dart';
import '../utils/app_theme.dart';

class CourseCard extends StatelessWidget {
  final CourseModel course;
  final VoidCallback? onTap;
  final bool compact;
  final bool showAccess;

  const CourseCard({
    super.key,
    required this.course,
    this.onTap,
    this.compact = false,
    this.showAccess = false,
  });

  Color get _levelColor {
    switch (course.level.toLowerCase()) {
      case 'advanced': return AppTheme.danger;
      case 'intermediate': return AppTheme.accentSecondary;
      default: return AppTheme.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compact) return _buildCompact(context);
    return _buildFull(context);
  }

  Widget _buildFull(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            // --- Course Thumbnail Image ---
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: course.thumbnailUrl != null && course.thumbnailUrl!.isNotEmpty
                    ? Image.network(
                  course.thumbnailUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.play_circle_filled_rounded,
                      color: AppTheme.accent,
                      size: 32),
                )
                    : const Icon(Icons.play_circle_filled_rounded,
                    color: AppTheme.accent, size: 32),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(course.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _Badge(label: course.level, color: _levelColor),
                      const SizedBox(width: 8),
                      Text('${course.lessonCount} lessons',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                      if (showAccess) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.lock_open_rounded,
                            size: 12, color: AppTheme.accent),
                        const SizedBox(width: 2),
                        const Text('Access',
                            style: TextStyle(
                                fontSize: 11, color: AppTheme.accent)),
                      ],
                    ],
                  ),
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

  Widget _buildCompact(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Compact Thumbnail Image ---
            Container(
              height: 80,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: course.thumbnailUrl != null && course.thumbnailUrl!.isNotEmpty
                    ? Image.network(
                  course.thumbnailUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.play_circle_filled_rounded,
                      color: AppTheme.accent,
                      size: 36),
                )
                    : const Icon(Icons.play_circle_filled_rounded,
                    color: AppTheme.accent, size: 36),
              ),
            ),
            const SizedBox(height: 10),
            Text(course.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontSize: 14)),
            const SizedBox(height: 4),
            Text('${course.lessonCount} lessons',
                style:
                const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
            const Spacer(),
            _Badge(label: course.level, color: _levelColor),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}