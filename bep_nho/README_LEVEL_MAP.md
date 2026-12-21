# Thanh tiến trình bếp + bản đồ cấp (level_map.gd) — acc3 làm, Codex gắn vào main.gd

Thanh nhỏ "🍳 Bếp cấp N ▬▬▬▭ Còn K đơn → 🎁 cấp N+1". Chạm thanh → bản đồ "HÀNH TRÌNH BẾP NHỎ": các mốc cấp 1 tới
cấp hiện tại + 4, mỗi mốc ghi quà rương (từ chest_reward.rewards_for), chuỗi ghép mới mở (merge_chains) và máy tạo
mới (generator_tile.DEFAULT_LAYOUT). Mốc đã qua ✔, mốc hiện tại viền vàng. Lên cấp thì thanh loé sáng.
Cần có merge_chains.gd, chest_reward.gd, generator_tile.gd trong project (chỉ đọc dữ liệu, không cần gắn hết).

## Gắn
```
const ORDERS_PER_LEVEL := 4          # main.gd hiện dùng số 4 trong _on_serve_pressed
var level_bar = preload("res://level_map.gd").new()
# _build_ui(): ngay dưới hàng năng lượng / xu (thay order_label phần "Bếp cấp ...")
layout.add_child(level_bar)
# _refresh():
level_bar.set_progress(kitchen_level, orders_on_level, ORDERS_PER_LEVEL)
```
Không lưu gì riêng (đọc từ kitchen_level, orders_on_level có sẵn).

## Đã thử (bản sao, Godot 4.8, headless)
Xem mục "Kết quả test" trong HOP_THU_CODEX.md (acc3, 21/12).
