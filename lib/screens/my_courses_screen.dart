import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../models/enrollment_model.dart';
import '../models/course_model.dart';
import '../repositories/library_repository.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  final _repo = LibraryRepository();
  String _studentId = "";

  @override
  void initState() {
    super.initState();
    _loadId();
  }

  Future<void> _loadId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _studentId = prefs.getString('studentId') ?? "");
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Khóa học của tôi"),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.book), text: "Đang học"),
            Tab(icon: Icon(Icons.workspace_premium), text: "Chứng chỉ")
          ]),
        ),
        body: _studentId.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildLearningList(), // Tab 1: Danh sách đang học
                  _buildCertificateList() // Tab 2: Danh sách chứng chỉ
                ],
              ),
      ),
    );
  }

  // Widget hiển thị danh sách đang học
  Widget _buildLearningList() {
    return StreamBuilder<List<EnrollmentModel>>(
      stream: _repo.getEnrollmentsByStudent(_studentId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty)
          return const Center(child: Text("Bạn chưa đăng ký khóa học nào"));

        // Lọc bỏ các khóa đã Drop
        final enrollments =
            snapshot.data!.where((e) => e.status != 'dropped').toList();

        return ListView.builder(
          itemCount: enrollments.length,
          itemBuilder: (context, index) {
            final enroll = enrollments[index];

            return FutureBuilder<CourseModel?>(
              future: _repo.getCourseById(enroll.courseId),
              builder: (context, courseSnap) {
                if (!courseSnap.hasData)
                  return const SizedBox(); // Loading nhẹ hoặc ẩn
                final course = courseSnap.data!;

                return Card(
                  margin: const EdgeInsets.all(8),
                  child: ExpansionTile(
                    leading: CircularProgressIndicator(
                      value: enroll.progress / 100,
                      backgroundColor: Colors.grey[200],
                      color:
                          enroll.progress == 100 ? Colors.green : Colors.blue,
                    ),
                    title: Text(course.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        "Tiến độ: ${enroll.progress}% | ${enroll.status.toUpperCase()}"),
                    children: [
                      Container(
                        color: Colors.grey[50],
                        height: 200, // Giới hạn chiều cao danh sách bài học
                        child: ListView.separated(
                          padding: const EdgeInsets.all(10),
                          itemCount: course.lessonCount,
                          separatorBuilder: (ctx, i) => const Divider(),
                          itemBuilder: (context, lessonIndex) {
                            String lessonId = "lesson_${lessonIndex + 1}";
                            bool isCompleted =
                                enroll.completedLessons.contains(lessonId);

                            return ListTile(
                              dense: true,
                              leading: Icon(
                                  isCompleted
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  color:
                                      isCompleted ? Colors.green : Colors.grey),
                              title: Text("Bài học ${lessonIndex + 1}"),
                              trailing: isCompleted
                                  ? const Text("Đã xong",
                                      style: TextStyle(
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold))
                                  : ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                          visualDensity: VisualDensity.compact),
                                      onPressed: () {
                                        // Update Progress
                                        _repo.updateProgress(
                                            enroll.enrollmentId,
                                            lessonId,
                                            course.lessonCount);
                                      },
                                      child: const Text("Hoàn thành"),
                                    ),
                            );
                          },
                        ),
                      ),
                      // Nút Hủy đăng ký (Optional - để test chức năng drop)
                      if (enroll.status != 'completed')
                        TextButton.icon(
                          onPressed: () => _repo.dropEnrollment(
                              enroll.enrollmentId, course.courseId),
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: const Text("Hủy đăng ký khóa học này",
                              style: TextStyle(color: Colors.red)),
                        )
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Widget hiển thị chứng chỉ
  Widget _buildCertificateList() {
    return StreamBuilder<List<EnrollmentModel>>(
      stream: _repo.getEnrollmentsByStudent(_studentId),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: Text("Chưa có dữ liệu"));

        // Lọc chỉ lấy khóa đã hoàn thành (100% progress)
        final completed = snapshot.data!
            .where((e) => e.progress == 100 || e.certificateIssued)
            .toList();

        if (completed.isEmpty)
          return const Center(
              child:
                  Text("Bạn chưa hoàn thành khóa học nào để nhận chứng chỉ."));

        return ListView.builder(
          itemCount: completed.length,
          itemBuilder: (context, index) {
            final enroll = completed[index];
            return FutureBuilder<CourseModel?>(
                future: _repo.getCourseById(enroll.courseId),
                builder: (context, courseSnap) {
                  if (!courseSnap.hasData) return const SizedBox();
                  final course = courseSnap.data!;

                  return Container(
                    margin: const EdgeInsets.all(15),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.amber, width: 2),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.grey.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 5))
                        ]),
                    child: Column(
                      children: [
                        const Icon(Icons.workspace_premium,
                            size: 60, color: Colors.amber),
                        const SizedBox(height: 10),
                        const Text("CHỨNG NHẬN HOÀN THÀNH",
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 1.5),
                            textAlign: TextAlign.center),
                        const Divider(color: Colors.amber),
                        const SizedBox(height: 10),
                        const Text("Chứng nhận học viên:",
                            style: TextStyle(color: Colors.grey)),
                        Text(_studentId,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight
                                    .bold)), // Có thể thay bằng tên thật nếu fetch Student
                        const SizedBox(height: 10),
                        const Text("Đã hoàn thành xuất sắc khóa học:",
                            style: TextStyle(color: Colors.grey)),
                        Text(course.title,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        Text(
                            "Ngày cấp: ${DateFormat('dd/MM/yyyy').format(enroll.lastAccessedAt ?? DateTime.now())}",
                            style:
                                const TextStyle(fontStyle: FontStyle.italic)),
                      ],
                    ),
                  );
                });
          },
        );
      },
    );
  }
}
