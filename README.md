# Bếp Nhỏ

Game ghép món nấu ăn cho Android, làm bằng Godot 4.8 (GDScript), kèm máy chủ Python nhỏ để lưu tiến trình và kiểm tra bản cập nhật.

- **Tải game (APK):** xem mục [Releases](https://github.com/Addboss90/bep-nho/releases/latest)
- **Trang tải:** https://addboss90.github.io/bep-nho/

## Cài lên điện thoại
1. Tải file `BepNho-0.8.0.apk` trên điện thoại Android.
2. Mở file, cho phép "Cài ứng dụng từ nguồn này", chọn Cài đặt.
3. Nếu Play Protect cảnh báo (bản thử, chưa lên cửa hàng) chọn "Vẫn cài đặt".

## Mở mã nguồn
Mở Godot 4.8 → Import → chọn `bep_nho/project.godot`.

Thư mục `bep_nho/server/` là máy chủ (Python 3). Khoá TLS riêng của máy chủ và khoá ký ứng dụng **không** nằm trong kho này.
