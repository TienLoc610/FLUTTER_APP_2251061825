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
  
  // State cho bộ lọc
  String _searchQuery = "";
  String? _selectedCategory;
  String? _selectedLevel;
  
  // Biến dùng để chọn khoảng giá đơn giản
  String _priceFilter = "All"; // Các mức: All, <100, 100-500, >500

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

  // Hàm tiện ích để lấy min/max price từ lựa chọn Dropdown
  Map<String, double?> _getPriceRange() {
    switch (_priceFilter) {
      case "< \$100": return {'min': 0, 'max': 100};
      case "\$100 - \$500": return {'min': 100, 'max': 500};
      case "> \$500": return {'min': 500, 'max': null};
      default: return {'min': null, 'max': null};
    }
  }

  @override
  Widget build(BuildContext context) {
    final priceRange = _getPriceRange();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Home - 2251061825"),
        actions: [
          IconButton(
            icon: const Icon(Icons.book),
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
          // KHU VỰC TÌM KIẾM & BỘ LỌC ĐƠN GIẢN
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Column(
              children: [
                // 1. Thanh tìm kiếm
                TextField(
                  decoration: const InputDecoration(
                    hintText: "Tìm kiếm...",
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
                const SizedBox(height: 10),
                
                // 2. Hàng chứa 3 Dropdown (Category - Level - Price)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Lọc Category
                      _buildDropdown(
                        hint: "Category",
                        value: _selectedCategory,
                        items: ["Programming", "Design", "Business", "Language"],
                        onChanged: (val) => setState(() => _selectedCategory = val),
                      ),
                      const SizedBox(width: 10),
                      
                      // Lọc Level
                      _buildDropdown(
                        hint: "Level",
                        value: _selectedLevel,
                        items: ["Beginner", "Intermediate", "Advanced"],
                        onChanged: (val) => setState(() => _selectedLevel = val),
                      ),
                      const SizedBox(width: 10),

                      // Lọc Giá (Đơn giản hóa)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(5)),
                        child: DropdownButton<String>(
                          value: _priceFilter,
                          underline: const SizedBox(),
                          items: ["All", "< \$100", "\$100 - \$500", "> \$500"]
                              .map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                          onChanged: (val) => setState(() => _priceFilter = val!),
                        ),
                      ),
                      
                      // Nút Xóa lọc
                      if (_selectedCategory != null || _selectedLevel != null || _priceFilter != "All")
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.red),
                          onPressed: () => setState(() {
                            _selectedCategory = null;
                            _selectedLevel = null;
                            _priceFilter = "All";
                            _searchQuery = "";
                          }),
                        )
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),

          // DANH SÁCH KHÓA HỌC
          Expanded(
            child: StreamBuilder<List<CourseModel>>(
              stream: _repo.getCoursesStream(
                searchQuery: _searchQuery,
                category: _selectedCategory,
                level: _selectedLevel,
                minPrice: priceRange['min'],
                maxPrice: priceRange['max'],
              ),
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
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("GV: ${course.instructor} | \$${course.price.toStringAsFixed(0)}"),
                            Text("Level: ${course.level}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.star, size: 16, color: Colors.amber),
                            Text("${course.rating}"),
                          ],
                        ),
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

  // Widget helper để tạo Dropdown cho gọn code
  Widget _buildDropdown({required String hint, required String? value, required List<String> items, required Function(String?) onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(5)),
      child: DropdownButton<String>(
        value: value,
        hint: Text(hint),
        underline: const SizedBox(),
        items: items.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: onChanged,
      ),
    );
  }
}