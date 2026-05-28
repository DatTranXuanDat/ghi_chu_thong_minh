# Note App Ver3

Note App Ver3 là ứng dụng ghi chú được xây dựng bằng Flutter, tích hợp Firebase để đồng bộ dữ liệu theo từng tài khoản người dùng. Ứng dụng hướng tới trải nghiệm nhanh, gọn, hỗ trợ làm việc cả khi mạng không ổn định nhờ cơ chế lưu cache cục bộ.

## Giới Thiệu

Ứng dụng cho phép người dùng đăng ký, đăng nhập và quản lý ghi chú theo phong cách trực quan giống Google Keep. Mỗi tài khoản có không gian ghi chú riêng, dữ liệu được lưu trên Firestore và đồng thời cache bằng `SharedPreferences` để tải nhanh hơn.

## Chức Năng Chính

- Đăng ký, đăng nhập, đăng xuất bằng Firebase Authentication.
- Tạo, chỉnh sửa và xóa ghi chú.
- Ghim / bỏ ghim ghi chú quan trọng.
- Lưu trữ ghi chú đã archive.
- Thùng rác để khôi phục hoặc xóa vĩnh viễn ghi chú.
- Tìm kiếm ghi chú theo tiêu đề và nội dung.
- Đổi màu cho từng ghi chú.
- Vẽ tay trực tiếp trong ghi chú và lưu ảnh vẽ.
- Lưu cache cục bộ để hiển thị dữ liệu nhanh và có thể xem lại khi offline.
- Chuyển đổi giao diện sáng / tối.

## Công Nghệ Sử Dụng

- Flutter
- Firebase Authentication
- Cloud Firestore
- SharedPreferences
- Google Fonts
- flutter_staggered_grid_view
- flutter_slidable
- flutter_colorpicker
- lottie

## Cấu Trúc Dự Án

- `lib/main.dart`: Khởi tạo app, Firebase và điều hướng theo trạng thái đăng nhập.
- `lib/screens/auth`: Màn hình đăng nhập, đăng ký, quên mật khẩu.
- `lib/screens/home`: Màn hình chính, tìm kiếm, archive, trash, about.
- `lib/screens/note`: Màn hình tạo và chỉnh sửa ghi chú.
- `lib/services`: Logic làm việc với Firebase và cache cục bộ.
- `lib/widgets`: Các widget tái sử dụng như card ghi chú, màu sắc, vẽ tay.

## Cách Chạy Dự Án

### 1. Cài đặt dependencies

```bash
flutter pub get
```

### 2. Kiểm tra Firebase

Project đã có file cấu hình Firebase trong `lib/firebase_options.dart`. Nếu bạn dùng cấu hình Firebase khác, hãy cập nhật lại thông tin tương ứng trước khi chạy.

### 3. Chạy ứng dụng

```bash
flutter run
```

### 4. Chạy trên nền tảng cụ thể

```bash
flutter run -d android
flutter run -d ios
flutter run -d chrome
flutter run -d windows
flutter run -d macos
flutter run -d linux
```

## Lưu Ý

- Ứng dụng cần Firebase project hợp lệ để đăng nhập và đồng bộ ghi chú.
- Nếu chạy trên thiết bị thật hoặc emulator, hãy chắc chắn đã bật cấu hình Firebase cho nền tảng tương ứng.
- Một số tính năng như lưu trữ dữ liệu và đồng bộ cần kết nối internet, nhưng dữ liệu cache vẫn có thể hỗ trợ hiển thị nhanh khi offline.

## Thông Tin Sinh Viên

- Trường: Đại học Công nghệ Đông Á
- Họ và tên: Trần Xuân Đạt
- Mã sinh viên: 20222164
