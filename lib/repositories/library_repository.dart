import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';

class LibraryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==============================================================
  // 1. STUDENT FEATURE (CRUD)
  // ==============================================================

  // Thêm Student
  Future<void> addStudent(StudentModel student) async {
    await _firestore
        .collection('students')
        .doc(student.studentId)
        .set(student.toMap());
  }

  // Lấy Student theo ID
  Future<StudentModel?> getStudentById(String id) async {
    final doc = await _firestore.collection('students').doc(id).get();
    return doc.exists ? StudentModel.fromMap(doc.data()!, doc.id) : null;
  }

  // Lấy danh sách Real-time
  Stream<List<StudentModel>> getAllStudents() {
    return _firestore.collection('students').snapshots().map((snapshot) =>
        snapshot.docs
            .map((doc) => StudentModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Cập nhật Student
  Future<void> updateStudent(StudentModel student) async {
    await _firestore
        .collection('students')
        .doc(student.studentId)
        .update(student.toMap());
  }

  // Xóa Student (Có kiểm tra ràng buộc)
  Future<void> deleteStudent(String studentId) async {
    // Check: Không được xóa nếu đang có khóa học Active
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
  // 2. COURSE FEATURE (Read, Search, Filter) - ĐÃ CẬP NHẬT ĐẦY ĐỦ
  // ==============================================================

  Future<void> addCourse(CourseModel course) async {
    if (course.courseId.isEmpty) {
      await _firestore.collection('courses').add(course.toMap());
    } else {
      await _firestore
          .collection('courses')
          .doc(course.courseId)
          .set(course.toMap());
    }
  }

  Future<CourseModel?> getCourseById(String id) async {
    final doc = await _firestore.collection('courses').doc(id).get();
    return doc.exists ? CourseModel.fromMap(doc.data()!, doc.id) : null;
  }

  // Hàm Search & Filter ĐẦY ĐỦ (Category, Level, Price, Description)
  Stream<List<CourseModel>> getCoursesStream({
    String? searchQuery,
    String? category,
    String? level, 
    double? minPrice, 
    double? maxPrice, 
  }) {
    Query query = _firestore.collection('courses');

    // 1. Lọc Server-side (Category & Level)
    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }
    if (level != null && level != 'All') {
      query = query.where('level', isEqualTo: level);
    }

    return query.snapshots().map((snapshot) {
      var courses = snapshot.docs
          .map((doc) =>
              CourseModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      // 2. Lọc Client-side (Tìm kiếm & Giá)

      // a. Tìm kiếm (Title, Instructor, Description)
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final queryLower = searchQuery.toLowerCase();
        courses = courses.where((c) {
          return c.title.toLowerCase().contains(queryLower) ||
              c.instructor.toLowerCase().contains(queryLower) ||
              c.description
                  .toLowerCase()
                  .contains(queryLower); // Đã thêm tìm trong mô tả
        }).toList();
      }

      // b. Lọc theo khoảng giá (Min Price)
      if (minPrice != null) {
        courses = courses.where((c) => c.price >= minPrice).toList();
      }

      // c. Lọc theo khoảng giá (Max Price)
      if (maxPrice != null) {
        courses = courses.where((c) => c.price <= maxPrice).toList();
      }

      return courses;
    });
  }

  // ==============================================================
  // 3. ENROLLMENT FEATURE (Transaction & Business Logic)
  // ==============================================================

  // Đăng ký khóa học (Logic an toàn, không cần Index)
  Future<void> enrollCourse(String studentId, String courseId) async {
    if (studentId.isEmpty)
      throw Exception("Lỗi: Chưa xác định danh tính (ID rỗng).");

    // B1: Lấy lịch sử để check trùng
    final history = await _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .where('courseId', isEqualTo: courseId)
        .get();

    // B2: Check logic bằng Dart (Tránh status != dropped gây lỗi Index)
    bool isActive = history.docs.any((doc) => doc['status'] != 'dropped');
    if (isActive)
      throw Exception("Bạn đang học hoặc đã hoàn thành khóa này rồi!");

    // B3: Transaction (Tạo Enroll + Tăng StudentCount)
    await _firestore.runTransaction((transaction) async {
      final courseRef = _firestore.collection('courses').doc(courseId);
      final courseSnap = await transaction.get(courseRef);
      if (!courseSnap.exists) throw Exception("Khóa học không tồn tại!");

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
        lastAccessedAt: DateTime.now(),
      );

      transaction.set(newEnrollRef, enrollment.toMap());
      transaction.update(courseRef, {'studentCount': FieldValue.increment(1)});
    });
  }

  // Cập nhật tiến độ học
  Future<void> updateProgress(
      String enrollmentId, String lessonId, int totalLessons) async {
    final enrollmentRef =
        _firestore.collection('enrollments').doc(enrollmentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(enrollmentRef);
      if (!snapshot.exists) throw Exception("Enrollment không tồn tại");

      List<String> completed =
          List<String>.from(snapshot.get('completedLessons') ?? []);

      if (!completed.contains(lessonId)) {
        completed.add(lessonId);

        int progress = ((completed.length / totalLessons) * 100).toInt();
        if (progress > 100) progress = 100;
        bool isCompleted = progress == 100;

        transaction.update(enrollmentRef, {
          'completedLessons': completed,
          'progress': progress,
          'status': isCompleted ? 'completed' : 'active',
          'certificateIssued': isCompleted,
          'lastAccessedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Stream<List<EnrollmentModel>> getEnrollmentsByStudent(String studentId) {
    return _firestore
        .collection('enrollments')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => EnrollmentModel.fromMap(d.data(), d.id))
            .toList());
  }

  Stream<List<EnrollmentModel>> getEnrollmentsByCourse(String courseId) {
    return _firestore
        .collection('enrollments')
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => EnrollmentModel.fromMap(d.data(), d.id))
            .toList());
  }

  // Hủy đăng ký
  Future<void> dropEnrollment(String enrollmentId, String courseId) async {
    await _firestore.runTransaction((transaction) async {
      final enrollmentRef =
          _firestore.collection('enrollments').doc(enrollmentId);
      final courseRef = _firestore.collection('courses').doc(courseId);

      transaction.update(enrollmentRef, {'status': 'dropped'});
      transaction.update(courseRef, {'studentCount': FieldValue.increment(-1)});
    });
  }
}
