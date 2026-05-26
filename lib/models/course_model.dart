// lib/models/course_model.dart

class LessonModel {
  final String id;
  final String title;
  final String description;
  final String youtubeUrl;     // Full YouTube URL or video ID
  final int durationMinutes;
  final String? thumbnailUrl;  // এটি String? (nullable) করা হয়েছে
  final int order;
  final bool isPublished;

  LessonModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.youtubeUrl,
    this.durationMinutes = 0,
    this.thumbnailUrl,         // ডিফল্ট ভ্যালু সরিয়ে নাল সাপোর্ট দেয়া হয়েছে
    required this.order,
    this.isPublished = true,
  });

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      id: json['_id'] ?? json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      youtubeUrl: json['youtubeUrl'] ?? '',
      durationMinutes: json['durationMinutes'] ?? 0,
      // ডাটা থেকে নাল আসলে সেটি এখন আর String টাইপ এরর দিবে না
      thumbnailUrl: json['thumbnailUrl'] as String?,
      order: json['order'] ?? 0,
      isPublished: json['isPublished'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    '_id': id,
    'title': title,
    'description': description,
    'youtubeUrl': youtubeUrl,
    'durationMinutes': durationMinutes,
    'thumbnailUrl': thumbnailUrl,
    'order': order,
    'isPublished': isPublished,
  };

  /// Extract YouTube video ID from full URL or return as-is if already an ID
  String get videoId {
    final uri = Uri.tryParse(youtubeUrl);
    if (uri != null) {
      if (uri.host.contains('youtu.be')) return uri.pathSegments.first;
      if (uri.queryParameters.containsKey('v')) return uri.queryParameters['v']!;
    }
    return youtubeUrl; // Treat raw string as video ID
  }
}

class CourseModel {
  final String id;
  final String title;
  final String description;
  final String? thumbnailUrl;  // এটি ইতিমধ্যে String? হিসেবে আছে
  final String category;
  final String level;          // Beginner / Intermediate / Advanced
  final List<LessonModel> lessons;
  final bool isPublished;
  final DateTime createdAt;

  CourseModel({
    required this.id,
    required this.title,
    this.description = '',
    this.thumbnailUrl,
    this.category = 'Trading',
    this.level = 'Beginner',
    this.lessons = const [],
    this.isPublished = true,
    required this.createdAt,
  });

  int get totalDuration =>
      lessons.fold(0, (sum, l) => sum + l.durationMinutes);

  int get lessonCount => lessons.where((l) => l.isPublished).length;

  // ─── NEW: Total Duration Label (Hours and Minutes) ───
  String get totalDurationLabel {
    int totalMinutes = lessons.fold(0, (sum, lesson) => sum + lesson.durationMinutes);

    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;

    if (hours > 0) {
      return "${hours}h ${minutes}m";
    } else {
      return "${minutes}m";
    }
  }

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: json['_id'] ?? json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String?, // Explicit casting
      category: json['category'] ?? 'Trading',
      level: json['level'] ?? 'Beginner',
      lessons: (json['lessons'] as List<dynamic>? ?? [])
          .map((l) => LessonModel.fromJson(l))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order)),
      isPublished: json['isPublished'] ?? true,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    '_id': id,
    'title': title,
    'description': description,
    'thumbnailUrl': thumbnailUrl,
    'category': category,
    'level': level,
    'lessons': lessons.map((l) => l.toJson()).toList(),
    'isPublished': isPublished,
    'createdAt': createdAt.toIso8601String(),
  };
}