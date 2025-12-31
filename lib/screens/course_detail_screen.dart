import 'package:flutter/material.dart';
import '../models/course_model.dart';
import '../repositories/library_repository.dart';

class CourseDetailScreen extends StatefulWidget {
  final CourseModel course;
  final String studentId;

  const CourseDetailScreen({super.key, required this.course, required this.studentId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _repo = LibraryRepository();
  bool _isEnrolling = false; // Thêm trạng thái loading khi đăng ký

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
              height: 180, 
              width: double.infinity, 
              color: Colors.blue[50], 
              child: const Icon(Icons.school, size: 100, color: Colors.blue)
            ),
            const SizedBox(height: 16),
            Text(widget.course.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Giảng viên: ${widget.course.instructor}", style: const TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 12),
            Row(
              children: [
                Chip(label: Text(widget.course.category), backgroundColor: Colors.blue[100]),
                const SizedBox(width: 8),
                Chip(label: Text(widget.course.level), backgroundColor: Colors.orange[100]),
                const Spacer(),
                Text("\$${widget.course.price}", style: const TextStyle(fontSize: 20, color: Colors.green, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 30),
            const Text("Mô tả khóa học:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(child: SingleChildScrollView(child: Text(widget.course.description, style: const TextStyle(fontSize: 16)))),
            
            // Nút Đăng ký
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: _isEnrolling ? null : () async { // Disable nút khi đang xử lý
                  setState(() => _isEnrolling = true);
                  try {
                    // Gọi hàm đăng ký từ Repository
                    await _repo.enrollCourse(widget.studentId, widget.course.courseId);
                    
                    if(mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Đăng ký thành công!")));
                      Navigator.pop(context); // Quay lại trang chủ
                    }
                  } catch (e) {
                    // Error Handling
                    if(mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ Lỗi: $e")));
                    }
                  } finally {
                    if(mounted) setState(() => _isEnrolling = false);
                  }
                },
                child: _isEnrolling 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("ĐĂNG KÝ NGAY", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}