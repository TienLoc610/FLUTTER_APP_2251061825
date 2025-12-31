import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'; // Để dùng kIsWeb

class FirebaseService {
  static Future<void> initializeFirebase() async {
    if (kIsWeb) {
      // --- PHẦN NÀY LÀ NGUYÊN NHÂN GÂY LỖI TRẮNG MÀN HÌNH ---
      // Bạn phải thay các dòng "..." bên dưới bằng thông tin thật vừa lấy ở Bước 2
      await Firebase.initializeApp(
        options: const FirebaseOptions(
            apiKey: "AIzaSyCIUKUX5BeI_c2J5jE9siLBS_4xf8XmwW4",
            authDomain: "project-3749971523418859509.firebaseapp.com",
            projectId: "project-3749971523418859509",
            storageBucket: "project-3749971523418859509.firebasestorage.app",
            messagingSenderId: "301511995048",
            appId: "1:301511995048:web:888f2f3d8a7341471d1c9d",
            measurementId: "G-GR96LG6J8E"),
      );
    } else {
      // Android/iOS thì không cần sửa, nó tự lấy từ file json
      await Firebase.initializeApp();
    }
  }
}
