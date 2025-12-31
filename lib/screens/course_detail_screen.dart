import 'package:flutter/material.dart';
import '../models/course_model.dart';
import '../repositories/library_repository.dart';

class CourseDetailScreen extends StatefulWidget {
  final CourseModel course;
  final String studentId;

  const CourseDetailScreen(
      {super.key, required this.course, required this.studentId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _repo = LibraryRepository();
  bool _isEnrolling = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.course.title)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
                height: 150,
                color: Colors.blue[50],
                width: double.infinity,
                child: const Icon(Icons.image, size: 80, color: Colors.blue)),
            const SizedBox(height: 16),
            Text(widget.course.title,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text("Giảng viên: ${widget.course.instructor}",
                style: const TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 10),
            Row(
              children: [
                Chip(label: Text(widget.course.category)),
                const SizedBox(width: 10),
                Text("\$${widget.course.price}",
                    style: const TextStyle(
                        fontSize: 20,
                        color: Colors.green,
                        fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 30),
            const Text("Mô tả:", style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(child: Text(widget.course.description)),

            // Nút Đăng ký
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: _isEnrolling
                    ? null
                    : () async {
                        // Error Handling: Kiểm tra Login
                        if (widget.studentId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text("⚠️ Lỗi: Vui lòng đăng nhập lại!")));
                          return;
                        }

                        setState(() => _isEnrolling = true);
                        try {
                          await _repo.enrollCourse(
                              widget.studentId, widget.course.courseId);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text("✅ Đăng ký thành công!")));
                            Navigator.pop(context);
                          }
                        } catch (e) {
                          if (mounted)
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text("❌ $e")));
                        } finally {
                          if (mounted) setState(() => _isEnrolling = false);
                        }
                      },
                child: _isEnrolling
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("ĐĂNG KÝ NGAY",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
