import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';

class LibraryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==============================================================
  // 3.1. STUDENT REPOSITORY (12 Điểm) [cite: 69]
  // ==============================================================

  // 1. Thêm Student [cite: 70]
  Future<void> addStudent(StudentModel student) async {
    await _firestore.collection('students').doc(student.studentId).set(student.toMap());
  }

  // 2. Lấy Student theo ID [cite: 74]
  Future<StudentModel?> getStudentById(String id) async {
    final doc = await _firestore.collection('students').doc(id).get();
    if (doc.exists) {
      return StudentModel.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  // 3. Lấy tất cả Students (Real-time) [cite: 75]
  Stream<List<StudentModel>> getAllStudents() {
    return _firestore.collection('students').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => StudentModel.fromMap(doc.data(), doc.id)).toList());
  }

  // 4. Cập nhật Student [cite: 76]
  Future<void> updateStudent(StudentModel student) async {
    await _firestore.collection('students').doc(student.studentId).update(student.toMap());
  }

  // 5. Xóa Student - Kiểm tra ràng buộc 
  Future<void> deleteStudent(String studentId) async {
    // Kiểm tra có enrollment đang active không
    final activeEnrollments = await _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .where('status', isEqualTo: 'active')
        .get();

    if (activeEnrollments.docs.isNotEmpty) {
      throw Exception("Không thể xóa: Học viên đang có khóa học Active!");
    }

    await _firestore.collection('students').doc(studentId).delete();
  }

  // ==============================================================
  // 3.2. COURSE REPOSITORY (14 Điểm) [cite: 78]
  // ==============================================================

  // 1. Thêm Course [cite: 79]
  Future<void> addCourse(CourseModel course) async {
    // Dùng .set nếu có ID, dùng .add nếu muốn ID tự động (ở đây giả sử courseId rỗng thì auto)
    if (course.courseId.isEmpty) {
      await _firestore.collection('courses').add(course.toMap());
    } else {
      await _firestore.collection('courses').doc(course.courseId).set(course.toMap());
    }
  }

  // 2. Lấy Course theo ID [cite: 80]
  Future<CourseModel?> getCourseById(String id) async {
    final doc = await _firestore.collection('courses').doc(id).get();
    return doc.exists ? CourseModel.fromMap(doc.data()!, doc.id) : null;
  }

  // 3, 4, 5. Lấy tất cả, Tìm kiếm và Lọc Courses [cite: 81-86]
  // Lưu ý: Firestore không hỗ trợ tìm kiếm text full-text tốt, nên ta xử lý filter ở Client-side (trên App)
  Stream<List<CourseModel>> getCoursesStream({
    String? searchQuery,
    String? category,
    String? level,
    double? minPrice,
    double? maxPrice,
  }) {
    // Bắt đầu với query cơ bản
    Query query = _firestore.collection('courses');

    // Lọc theo Category (Server-side filter)
    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }
    // Lọc theo Level (Server-side filter)
    if (level != null && level != 'All') {
      query = query.where('level', isEqualTo: level);
    }

    return query.snapshots().map((snapshot) {
      // Convert sang List
      var courses = snapshot.docs.map((doc) => CourseModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();

      // LỌC CLIENT-SIDE (Search & Price Range)
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final queryLower = searchQuery.toLowerCase();
        courses = courses.where((c) {
          return c.title.toLowerCase().contains(queryLower) ||
              c.description.toLowerCase().contains(queryLower) || // 
              c.instructor.toLowerCase().contains(queryLower);
        }).toList();
      }

      if (minPrice != null) {
        courses = courses.where((c) => c.price >= minPrice).toList(); // [cite: 86]
      }
      if (maxPrice != null) {
        courses = courses.where((c) => c.price <= maxPrice).toList();
      }

      return courses;
    });
  }

  // ==============================================================
  // 3.3. ENROLLMENT REPOSITORY (14 Điểm) [cite: 87]
  // ==============================================================

  // 1. Đăng ký khóa học [cite: 88-92]
  Future<void> enrollCourse(String studentId, String courseId) async {
    // Bước 1: Kiểm tra student chưa đăng ký (status != "dropped")
    final existing = await _firestore.collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .where('courseId', isEqualTo: courseId)
        .where('status', isNotEqualTo: 'dropped') // [cite: 90]
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception("Học viên đang học hoặc đã hoàn thành khóa này!");
    }

    // Bước 2: Transaction (Tạo enrollment + Tăng studentCount)
    await _firestore.runTransaction((transaction) async {
      // Đọc course để lấy data mới nhất
      final courseRef = _firestore.collection('courses').doc(courseId);
      final courseSnap = await transaction.get(courseRef);
      if (!courseSnap.exists) throw Exception("Khóa học không tồn tại!");

      // Tạo enrollment mới [cite: 91]
      final newEnrollRef = _firestore.collection('enrollments').doc();
      final enrollment = EnrollmentModel(
        enrollmentId: newEnrollRef.id,
        studentId: studentId,
        courseId: courseId,
        enrollmentDate: DateTime.now(),
        progress: 0,
        completedLessons: [],
        status: 'active',
        certificateIssued: false,
      );

      transaction.set(newEnrollRef, enrollment.toMap());

      // Tăng studentCount [cite: 92]
      transaction.update(courseRef, {'studentCount': FieldValue.increment(1)});
    });
  }

  // 2. Cập nhật tiến độ [cite: 93-98]
  Future<void> updateProgress(String enrollmentId, String lessonId, int totalLessons) async {
    final enrollmentRef = _firestore.collection('enrollments').doc(enrollmentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(enrollmentRef);
      if (!snapshot.exists) throw Exception("Enrollment không tồn tại");

      List<String> completed = List<String>.from(snapshot.get('completedLessons') ?? []);

      // Thêm lessonId nếu chưa có [cite: 96]
      if (!completed.contains(lessonId)) {
        completed.add(lessonId);

        // Tính lại progress [cite: 97]
        int progress = ((completed.length / totalLessons) * 100).toInt();
        if (progress > 100) progress = 100;

        bool isCompleted = progress == 100;

        transaction.update(enrollmentRef, {
          'completedLessons': completed,
          'progress': progress,
          'status': isCompleted ? 'completed' : 'active', // [cite: 98]
          'certificateIssued': isCompleted,              // [cite: 98]
          'lastAccessedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // 3. Lấy khóa học của Student [cite: 99-100]
  Stream<List<EnrollmentModel>> getEnrollmentsByStudent(String studentId) {
    return _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) => snap.docs.map((d) => EnrollmentModel.fromMap(d.data(), d.id)).toList());
  }

  // 4. Lấy học viên của Course [cite: 101-103]
  Stream<List<EnrollmentModel>> getEnrollmentsByCourse(String courseId) {
    return _firestore
        .collection('enrollments')
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snap) => snap.docs.map((d) => EnrollmentModel.fromMap(d.data(), d.id)).toList());
  }

  // 5. Hủy đăng ký [cite: 104-107]
  Future<void> dropEnrollment(String enrollmentId, String courseId) async {
    await _firestore.runTransaction((transaction) async {
      final enrollmentRef = _firestore.collection('enrollments').doc(enrollmentId);
      final courseRef = _firestore.collection('courses').doc(courseId);

      // Set status = "dropped" [cite: 106]
      transaction.update(enrollmentRef, {'status': 'dropped'});

      // Giảm studentCount [cite: 107]
      transaction.update(courseRef, {'studentCount': FieldValue.increment(-1)});
    });
  }
}