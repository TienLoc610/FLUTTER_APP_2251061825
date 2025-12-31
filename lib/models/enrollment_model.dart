import 'package:cloud_firestore/cloud_firestore.dart';

class EnrollmentModel {
  final String enrollmentId;
  final String studentId;
  final String courseId;
  final DateTime enrollmentDate;
  final int progress;
  final List<String> completedLessons; // Mảng chứa ID bài học
  final String status; // "active", "completed", "dropped"
  final DateTime? lastAccessedAt; // Nullable
  final bool certificateIssued;
  final String? notes; // Nullable

  EnrollmentModel({
    required this.enrollmentId,
    required this.studentId,
    required this.courseId,
    required this.enrollmentDate,
    required this.progress,
    required this.completedLessons,
    required this.status,
    this.lastAccessedAt,
    required this.certificateIssued,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'courseId': courseId,
      'enrollmentDate': Timestamp.fromDate(enrollmentDate),
      'progress': progress,
      'completedLessons': completedLessons,
      'status': status,
      'lastAccessedAt': lastAccessedAt != null ? Timestamp.fromDate(lastAccessedAt!) : null,
      'certificateIssued': certificateIssued,
      'notes': notes,
    };
  }

  factory EnrollmentModel.fromMap(Map<String, dynamic> map, String id) {
    return EnrollmentModel(
      enrollmentId: id,
      studentId: map['studentId'] ?? '',
      courseId: map['courseId'] ?? '',
      enrollmentDate: (map['enrollmentDate'] as Timestamp).toDate(),
      progress: map['progress'] ?? 0,
      // Chuyển đổi an toàn từ mảng dynamic sang List<String>
      completedLessons: List<String>.from(map['completedLessons'] ?? []),
      status: map['status'] ?? 'active',
      lastAccessedAt: map['lastAccessedAt'] != null 
          ? (map['lastAccessedAt'] as Timestamp).toDate() 
          : null,
      certificateIssued: map['certificateIssued'] ?? false,
      notes: map['notes'],
    );
  }
}