// lib/models/user_model.dart
class UserModel {
  final String id;
  final String name;
  final String email;
  final String? deviceId;
  final bool isAdmin;
  final List<String> assignedCourseIds;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.deviceId,
    this.isAdmin = false,
    this.assignedCourseIds = const [],
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      // ফায়ারবেস থেকে আসা আইডি হ্যান্ডেল করা
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      deviceId: json['deviceId'],
      isAdmin: json['isAdmin'] ?? false,
      // ফায়ারবেসের 'assignedCourseIds' ফিল্ডের সাথে মিল রাখা
      assignedCourseIds: List<String>.from(json['assignedCourseIds'] ?? json['assignedCourses'] ?? []),
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'deviceId': deviceId,
    'isAdmin': isAdmin,
    'assignedCourseIds': assignedCourseIds,
    'createdAt': createdAt.toIso8601String(),
  };
}