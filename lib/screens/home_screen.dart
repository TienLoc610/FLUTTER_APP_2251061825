import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/course_model.dart';
import '../repositories/library_repository.dart';
import 'course_detail_screen.dart';
import 'my_courses_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = LibraryRepository();
  String _searchQuery = "";
  String? _selectedCategory;
  String _currentStudentId = "";

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _currentStudentId = prefs.getString('studentId') ?? "");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Home - 2251061825"), // Thay Mã SV của bạn vào đây
        actions: [
          IconButton(
            icon: const Icon(Icons.book),
            tooltip: "Khóa học của tôi",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyCoursesScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Khu vực Tìm kiếm & Filter
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: "Tìm khóa học...", prefixIcon: Icon(Icons.search), border: OutlineInputBorder()
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  hint: const Text("Category"),
                  value: _selectedCategory,
                  items: ["Programming", "Design", "Business", "Language"]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val),
                ),
                if (_selectedCategory != null)
                  IconButton(icon: const Icon(Icons.clear, color: Colors.red), onPressed: () => setState(() => _selectedCategory = null))
              ],
            ),
          ),
          // Danh sách Real-time
          Expanded(
            child: StreamBuilder<List<CourseModel>>(
              stream: _repo.getCoursesStream(searchQuery: _searchQuery, category: _selectedCategory),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Lỗi: ${snapshot.error}"));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final courses = snapshot.data!;
                if (courses.isEmpty) return const Center(child: Text("Không tìm thấy khóa học nào"));

                return ListView.builder(
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final course = courses[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: ListTile(
                        leading: Container(width: 50, height: 50, color: Colors.blue[100], child: const Icon(Icons.school, color: Colors.blue)),
                        title: Text(course.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text("GV: ${course.instructor} | \$${course.price} | ⭐ ${course.rating}"),
                        trailing: Text("${course.studentCount} students"),
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course, studentId: _currentStudentId)));
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}