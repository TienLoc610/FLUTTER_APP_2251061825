import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';

class CourseRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- STUDENT ---
  Future<void> addStudent(StudentModel student) async {
    await _firestore.collection('students').doc(student.studentId).set(student.toMap());
  }

  // --- COURSE ---
  Stream<List<CourseModel>> getCoursesStream() {
    return _firestore.collection('courses').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => CourseModel.fromMap(doc.data(), doc.id)).toList());
  }

  // --- ENROLLMENT (Logic chính) ---
  
  // 1. Đăng ký khóa học [cite: 367-371]
  Future<void> enrollCourse(String studentId, String courseId) async {
    // Check nếu đã đăng ký
    final check = await _firestore.collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .where('courseId', isEqualTo: courseId)
        .where('status', isNotEqualTo: 'dropped')
        .get();

    if (check.docs.isNotEmpty) throw Exception("Bạn đã đăng ký khóa học này rồi!");

    // Tạo Enrollment mới
    await _firestore.collection('enrollments').add({
      'studentId': studentId,
      'courseId': courseId,
      'enrollmentDate': Timestamp.now(),
      'progress': 0,
      'completedLessons': [],
      'status': 'active',
      'certificateIssued': false,
    });

    // Tăng studentCount của course
    await _firestore.collection('courses').doc(courseId).update({
      'studentCount': FieldValue.increment(1)
    });
  }

  // 2. Cập nhật tiến độ học [cite: 372-377]
  Future<void> updateLessonProgress(String enrollmentId, String lessonId, int totalLessons) async {
    final docRef = _firestore.collection('enrollments').doc(enrollmentId);
    final doc = await docRef.get();
    List<String> completed = List<String>.from(doc['completedLessons'] ?? []);

    if (!completed.contains(lessonId)) {
      completed.add(lessonId);
      
      // Tính % tiến độ
      int newProgress = ((completed.length / totalLessons) * 100).toInt();
      bool isCompleted = newProgress >= 100;

      await docRef.update({
        'completedLessons': completed,
        'progress': newProgress,
        'status': isCompleted ? 'completed' : 'active',
        'certificateIssued': isCompleted, // Cấp chứng chỉ nếu 100%
      });
    }
  }

  // 3. Lấy khóa học của tôi
  Stream<List<EnrollmentModel>> getMyEnrollments(String studentId) {
    return _firestore.collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) => snap.docs.map((d) => EnrollmentModel.fromMap(d.data(), d.id)).toList());
  }
}