# Gợi ý ghép (hint_fx.gd) — Claude làm, Codex gắn vào main.gd

Đứng yên 5 giây: 2 món ghép được (ưu tiên cấp cao) có viền vàng nhấp nháy + nhún. Chạm/kéo là tắt, đếm lại.
Không có cặp nào thì không hiện gì. Vẽ trên CanvasLayer riêng, không đụng Button.

## Gắn (1 chỗ)
Trong `_ready()` sau khi tạo `fx`:
```
var hint = preload("res://hint_fx.gd").new()
add_child(hint)
hint.setup(self)
```
Cần main.gd có `board`, `board_kinds`, `cells` (đã có). Tuỳ chọn: gọi `hint.poke()` sau `_on_generate_pressed`.
Nếu sau này đổi sang item id / chuỗi ghép theo nhóm: sửa điều kiện trong `find_pair()` cho khớp `_can_merge`.
