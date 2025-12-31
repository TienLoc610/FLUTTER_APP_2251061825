# 🎓 Online Course Management System (Firebase)

Hệ thống **Quản lý Khóa học Trực tuyến** được xây dựng bằng **Flutter** và **Firebase Cloud Firestore**. Dự án áp dụng **Repository Pattern** để tối ưu hóa việc quản lý dữ liệu và tách biệt logic nghiệp vụ khỏi giao diện người dùng (UI).

---

## 🚀 Tính Năng Nổi Bật

### 1. Quản Trị Hệ Thống & Dữ Liệu
* **Data Seeding (Tạo dữ liệu mẫu):** Tích hợp công cụ tạo dữ liệu tự động ngay trên màn hình đăng nhập. Chỉ với 1 nút bấm, hệ thống sẽ tạo:
    * 5 Sinh viên (Students)
    * 12 Khóa học (Courses) với đầy đủ Category/Level
    * 10 Lượt đăng ký (Enrollments) với các trạng thái khác nhau.
* **Authentication:** Đăng ký và Đăng nhập (giả lập xác thực qua Firestore và SharedPreferences).

### 2. Màn Hình Chính (Home)
* **Real-time Updates:** Danh sách khóa học tự động cập nhật khi có thay đổi trên Database.
* **Tìm kiếm (Search):** Tìm kiếm khóa học theo tên, mô tả hoặc giảng viên (Client-side search).
* **Bộ lọc (Filter):** Lọc khóa học theo Danh mục (Category) và hiển thị theo thời gian thực.

### 3. Quy Trình Đăng Ký (Enrollment Logic)
* **Kiểm tra ràng buộc:** Hệ thống tự động kiểm tra xem sinh viên đã đăng ký khóa học này chưa (trừ khi trạng thái cũ là 'dropped').
* **Transaction An Toàn:** Sử dụng `Firestore Transaction` để đảm bảo tính toàn vẹn dữ liệu:
    * Tạo bản ghi `enrollment` mới.
    * Tăng số lượng học viên (`studentCount`) của khóa học cùng một lúc.

### 4. Học Tập & Chứng Chỉ (My Courses)
* **Tiến độ học tập:** Theo dõi % hoàn thành của từng khóa học thông qua thanh tiến độ (Progress Bar).
* **Bài học (Lessons):** Đánh dấu hoàn thành từng bài học.
* **Cấp chứng chỉ:** Khi tiến độ đạt **100%**, hệ thống tự động chuyển trạng thái sang `completed` và cấp chứng chỉ (hiển thị tại tab "Chứng chỉ").
* **Hủy đăng ký (Drop):** Cho phép hủy khóa học, hệ thống tự động giảm số lượng học viên.

---

## 🛠 Tech Stack (Công Nghệ Sử Dụng)

* **Ngôn ngữ:** Dart
* **Framework:** Flutter
* **Backend:** Firebase Cloud Firestore (NoSQL)
* **Architecture:** Repository Pattern
* **Packages chính:**
    * `cloud_firestore`: Kết nối cơ sở dữ liệu.
    * `shared_preferences`: Lưu trữ phiên đăng nhập cục bộ.
    * `intl`: Định dạng ngày tháng và tiền tệ.

---

## 📂 Cấu Trúc Dự Án

```text
lib/
├── models/
│   ├── course_model.dart       # Model định nghĩa dữ liệu Khóa học
│   ├── enrollment_model.dart   # Model định nghĩa dữ liệu Đăng ký
│   └── student_model.dart      # Model định nghĩa dữ liệu Sinh viên
├── repositories/
│   └── library_repository.dart # Xử lý logic CRUD, Transaction, Search, Filter
├── screens/
│   ├── login_screen.dart       # Màn hình Đăng nhập/Đăng ký & Nút Data Seeder
│   ├── home_screen.dart        # Màn hình chính (Danh sách, Search, Filter)
│   ├── course_detail_screen.dart # Chi tiết khóa học & Chức năng Đăng ký
│   └── my_courses_screen.dart  # Quản lý khóa học đang học & Chứng chỉ
├── services/
│   ├── firebase_service.dart   # Cấu hình khởi tạo Firebase
│   └── data_seeder.dart        # Script tạo dữ liệu mẫu (Mock Data)
└── main.dart                   # Entry point
⚙️ Hướng Dẫn Cài Đặt & Chạy
1. Yêu cầu môi trường
Flutter SDK (Stable channel)

Tài khoản Firebase và Project đã kích hoạt Firestore Database.

2. Cấu hình Firebase
Đảm bảo file google-services.json (Android) hoặc GoogleService-Info.plist (iOS) đã được đặt đúng vị trí.

Kiểm tra file lib/services/firebase_service.dart để cập nhật cấu hình cho Web (nếu chạy trên Web).

3. Cài đặt Dependencies
Chạy lệnh sau tại thư mục gốc của dự án:
flutter pub get

4. Chạy ứng dụng
flutter run

🧪 Kịch Bản Demo (Test Flow)
Để kiểm tra toàn bộ tính năng của ứng dụng, hãy thực hiện theo các bước sau:

Tạo Dữ Liệu Mẫu:

Tại màn hình Login, nhấn vào icon Cloud (☁️) trên góc phải AppBar.

Đợi thông báo "Đã tạo xong..." xuất hiện.

Đăng Nhập:

Nhập ID: student_1 (hoặc email bất kỳ).

Nhấn ĐĂNG NHẬP.

Tìm Kiếm & Đăng Ký:

Tại Home, thử nhập từ khóa vào ô tìm kiếm hoặc chọn Category.

Chọn một khóa học chưa đăng ký.

Xem chi tiết và nhấn nút ĐĂNG KÝ NGAY.

Học & Nhận Chứng Chỉ:

Vào menu Khóa học của tôi (icon quyển sách).

Tại tab Đang học, mở khóa vừa đăng ký.

Nhấn Hoàn thành cho tất cả các bài học.

Khi đủ 100%, chuyển sang tab Chứng chỉ để xem kết quả.

📝 Quy Tắc Nghiệp Vụ (Business Rules)
Xóa Sinh Viên: Không thể xóa sinh viên nếu họ đang có khóa học ở trạng thái active (Đang học).

Đăng Ký: * Một sinh viên không thể đăng ký trùng lặp một khóa học (trừ khi đã hủy - dropped).

Khi đăng ký thành công, số lượng học viên (studentCount) của khóa học tăng lên 1.

Hoàn Thành: * Trạng thái completed và certificateIssued = true chỉ được set khi Progress = 100%.

👤 Thông Tin Sinh Viên Thực Hiện
Họ và tên: Nguyễn Tiến LộcLộc

Mã Sinh Viên: 2251061825

