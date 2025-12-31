import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // Cần thêm package intl vào pubspec.yaml
import '../models/student_model.dart';
import '../repositories/library_repository.dart';
import 'home_screen.dart';
import '../services/data_seeder.dart'; // Import Data Seeder

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _repo = LibraryRepository();
  
  // Controllers
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  DateTime? _selectedDate;
  String _gender = 'male';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('studentId') != null) {
      if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  // Xử lý Đăng ký
  Future<void> _register() async {
    if (_emailController.text.isEmpty || _selectedDate == null) return;
    
    try {
      final newStudent = StudentModel(
        studentId: 'student_${DateTime.now().millisecondsSinceEpoch}', // ID tự sinh
        email: _emailController.text,
        fullName: _nameController.text,
        phoneNumber: _phoneController.text,
        dateOfBirth: _selectedDate!,
        gender: _gender,
        createdAt: DateTime.now(),
        isActive: true,
      );

      await _repo.addStudent(newStudent);
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đăng ký thành công! Hãy đăng nhập.")));
        _tabController.animateTo(0); // Chuyển về tab đăng nhập
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    }
  }

  // Xử lý Đăng nhập (Giả lập)
  Future<void> _login() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;
    
    final prefs = await SharedPreferences.getInstance();
    // Giả sử đăng nhập bằng student_1 để test nhanh nếu nhập admin hoặc email
    String idToSave = email.contains('@') ? 'student_1' : email; 
    
    await prefs.setString('studentId', idToSave);
    if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Hệ thống học Online"),
        
        // --- THÊM PHẦN NÀY ĐỂ CÓ NÚT TẠO DATA MẪU ---
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_upload),
            tooltip: "Tạo dữ liệu mẫu (Checklist)",
            onPressed: () async {
              // Gọi hàm Seeding từ file data_seeder.dart
              await DataSeeder().seedData(context);
            },
          )
        ],
        // ---------------------------------------------

        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: "Đăng nhập"), Tab(text: "Đăng ký")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab Đăng nhập
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _emailController, 
                  decoration: const InputDecoration(
                    labelText: "Email hoặc Student ID",
                    hintText: "Nhập 'student_1' để test nhanh",
                    border: OutlineInputBorder(),
                  )
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(onPressed: _login, child: const Text("ĐĂNG NHẬP")),
                ),
              ],
            ),
          ),
          // Tab Đăng ký
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(controller: _emailController, decoration: const InputDecoration(labelText: "Email")),
                TextField(controller: _nameController, decoration: const InputDecoration(labelText: "Họ tên")),
                TextField(controller: _phoneController, decoration: const InputDecoration(labelText: "Số điện thoại")),
                
                // Date Picker cho ngày sinh
                ListTile(
                  title: Text(_selectedDate == null ? "Chọn ngày sinh" : DateFormat('dd/MM/yyyy').format(_selectedDate!)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    DateTime? picked = await showDatePicker(
                      context: context, 
                      initialDate: DateTime(2000), 
                      firstDate: DateTime(1900), 
                      lastDate: DateTime.now()
                    );
                    if (picked != null) setState(() => _selectedDate = picked);
                  },
                ),
                DropdownButton<String>(
                  value: _gender,
                  isExpanded: true,
                  items: ['male', 'female', 'other'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _gender = v!),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(onPressed: _register, child: const Text("ĐĂNG KÝ")),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}