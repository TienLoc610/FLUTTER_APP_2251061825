import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';

class DataSeeder {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Hàm chạy chính
  Future<void> seedData(BuildContext context) async {
    // Hiển thị loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await _seedStudents();
      await _seedCourses();
      await _seedEnrollments();

      if (context.mounted) {
        Navigator.pop(context); // Tắt loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Đã tạo xong: 5 SV, 12 Khóa, 10 Đăng ký!")),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Lỗi: $e")),
        );
      }
    }
  }

  // 1. TẠO 5 STUDENTS
  Future<void> _seedStudents() async {
    print("Creating Students...");
    List<StudentModel> students = List.generate(5, (index) {
      return StudentModel(
        studentId: 'student_test_$index', // ID cố định để dễ test
        email: 'student$index@test.com',
        fullName: 'Học Viên Demo ${index + 1}',
        phoneNumber: '090123456$index',
        dateOfBirth: DateTime(1995 + index, 1, 1),
        gender: index % 2 == 0 ? 'male' : 'female',
        createdAt: DateTime.now(),
        isActive: true,
      );
    });

    WriteBatch batch = _firestore.batch();
    for (var s in students) {
      batch.set(_firestore.collection('students').doc(s.studentId), s.toMap());
    }
    await batch.commit();
  }

  // 2. TẠO 12 COURSES (Phân bổ Category & Level)
  Future<void> _seedCourses() async {
    print("Creating Courses...");
    List<String> categories = ["Programming", "Design", "Business", "Language"];
    List<String> levels = ["Beginner", "Intermediate", "Advanced"];

    List<CourseModel> courses = List.generate(12, (index) {
      return CourseModel(
        courseId: 'course_test_$index',
        title: 'Khóa học Online Pro ${index + 1}',
        description: 'Học kỹ năng mới từ cơ bản đến nâng cao. Khóa học số ${index + 1}.',
        instructor: 'Giảng viên ${String.fromCharCode(65 + (index % 5))}', // GV A, B, C...
        category: categories[index % categories.length], // Xoay vòng 4 category
        level: levels[index % levels.length],            // Xoay vòng 3 level
        duration: 10 + (index * 2),
        price: (index + 1) * 100000.0,
        imageUrl: '',
        rating: 4.0 + (index % 10) / 10, // 4.0 -> 4.9
        studentCount: 0, // Sẽ được update lại ở bước enroll
        lessonCount: 10,
        isPublished: true,
        createdAt: DateTime.now(),
      );
    });

    WriteBatch batch = _firestore.batch();
    for (var c in courses) {
      batch.set(_firestore.collection('courses').doc(c.courseId), c.toMap());
    }
    await batch.commit();
  }

  // 3. TẠO 10 ENROLLMENTS (Đa dạng trạng thái)
  Future<void> _seedEnrollments() async {
    print("Creating Enrollments...");
    List<EnrollmentModel> enrollments = [];
    
    // Reset studentCount về 0 trước khi seed enrollment để tránh cộng dồn sai
    // (Bước này tùy chọn, làm kỹ thì nên có)

    for (int i = 0; i < 10; i++) {
      // Logic phân bổ trạng thái:
      // - i = 0..4: Active (Đang học dở dang)
      // - i = 5..7: Completed (Đã xong, có chứng chỉ)
      // - i = 8..9: Dropped (Đã hủy)
      
      String status = 'active';
      int progress = (i + 1) * 10; // 10%, 20%...
      bool cert = false;
      List<String> completedLessons = [];

      if (i >= 5 && i <= 7) {
        status = 'completed';
        progress = 100;
        cert = true;
        completedLessons = List.generate(10, (idx) => 'lesson_$idx'); // Full lessons
      } else if (i >= 8) {
        status = 'dropped';
      }

      String sId = 'student_test_${i % 5}'; // User 0 -> 4
      String cId = 'course_test_$i';        // Course 0 -> 9

      enrollments.add(EnrollmentModel(
        enrollmentId: 'enroll_test_$i',
        studentId: sId,
        courseId: cId,
        enrollmentDate: DateTime.now().subtract(Duration(days: i * 2)),
        progress: progress,
        completedLessons: completedLessons,
        status: status,
        certificateIssued: cert,
        lastAccessedAt: DateTime.now(),
      ));

      // Update StudentCount cho Course (Chỉ tăng nếu không phải dropped)
      if (status != 'dropped') {
        await _firestore.collection('courses').doc(cId).update({
          'studentCount': FieldValue.increment(1)
        });
      }
    }

    WriteBatch batch = _firestore.batch();
    for (var e in enrollments) {
      batch.set(_firestore.collection('enrollments').doc(e.enrollmentId), e.toMap());
    }
    await batch.commit();
  }
}