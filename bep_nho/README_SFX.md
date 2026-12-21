# Âm thanh + rung (sfx.gd) — Claude làm, Codex gắn

Tiếng tự tổng hợp bằng code lúc khởi động (sin/vuông -> AudioStreamWAV), không dùng file âm thanh của game khác. Rung nhẹ trên điện thoại.

## Gắn
```
var sfx = preload("res://sfx.gd").new()
add_child(sfx)
```
Gọi: nhấc món `sfx.play("pick")` (trong _cell_get_drag_data) · thả đổi chỗ/di chuyển `"drop"` · ghép `"merge"` ·
giao đơn `"coin"` · tạo nguyên liệu `"spawn"` · không làm được `"error"` · nhận quà cửa hàng `"gift"`.
Tắt tiếng / rung: `sfx.enabled = false`, `sfx.haptics = false` (nên có nút trong cài đặt).
Android cần quyền VIBRATE để rung: export_presets permissions/vibrate=true.

## Đã thử
Bản sao Godot 4.8: tạo đủ 7 tiếng (0,06–0,46 giây), phát xoay vòng 6 kênh, tắt tiếng hoạt động, không lỗi.