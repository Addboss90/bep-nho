# Bếp Nhỏ — Game ghép nguyên liệu offline

Prototype Android làm bằng Godot 4.8 và GDScript. Vòng chơi chính hoạt động offline.

## Cách chơi

- Chạm nút tạo nguyên liệu để nhận một item; mỗi lần tốn 1 năng lượng. Mỗi món có loại riêng và ảnh minh họa.
- Kéo một món vào món cùng loại, cùng cấp để ghép thành cấp tiếp theo.
- Kéo vào loại/cấp khác để đổi chỗ; kéo vào ô trống để di chuyển.
- Chạm một món rồi chạm ô đích cũng có thể di chuyển hoặc ghép.
- Mỗi 30 giây hồi 1 năng lượng, tối đa 30. Tiến trình hồi tiếp tục khi game đóng.
- Chọn món đủ cấp rồi bấm giao món để nhận 12 xu. Mỗi 4 đơn tăng cấp bếp và thưởng thêm 20 xu.
- Bàn có 7×7 ô. Tiến trình tự lưu trên máy, gồm loại và cấp của từng item.
- Hình riêng cho cà rốt, bánh mì, trứng, cà chua, phô mai, bánh ngọt và món đặc biệt nằm trong assets/ingredients/.

## Mở project

Mở project.godot bằng Godot 4.8.

## Xuất APK thử nghiệm

Project có preset Android Debug APK. Chạy:

    godot --headless --path . --export-debug "Android Debug APK" "build/bep_nho_debug.apk"

Máy phát triển cần Android SDK API 36, Build Tools 36.1.0, platform-tools, NDK 29.0.14206865, CMake 3.22.1, Java đi cùng Android Studio và export templates Godot 4.8. APK debug dùng khóa cục bộ; chưa cấu hình khóa phát hành.

Giao diện, hình ảnh và biểu tượng được làm riêng cho prototype.
