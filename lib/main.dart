import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // File do flutterfire sinh ra
import 'screens/login_screen.dart'; // Import màn hình login của bạn

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // KHỞI TẠO FIREBASE VỚI OPTIONS TỰ ĐỘNG
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter App 2251061825',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const LoginScreen(), // Chuyển đến màn hình của bạn
    );
  }
}
