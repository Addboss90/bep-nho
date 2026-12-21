# Bảng đơn hàng nhiều khách (order_panel.gd) — Claude làm, Codex gắn vào main.gd

3 khách cùng lúc (tên/màu tự đặt của Bếp Nhỏ: Bé Na, Ông Tư, Cô Mai, Chú Bảy, Bà Ba, Anh Khoa), mỗi khách đòi 1 món
(loại + cấp, cấp theo tiến trình). KÉO món từ bàn THẢ vào thẻ khách: khớp thì viền xanh, thả là giao (+6+6×cấp xu),
thẻ nảy "Cảm ơn!" rồi khách mới vào. Không khớp thì không nhận (drag_fx tự cho món bay về ô cũ).

## Gắn (thay order_card + nút GIAO MÓN cũ)
```
var orders = preload("res://order_panel.gd").new()
layout.add_child(orders)                                   # chỗ order_card cũ
orders.setup(self, FOOD_NAMES, Callable(self, "_food_texture"))
orders.set_max_tier(order_tier)                            # gọi lại khi order_tier đổi
orders.order_delivered.connect(_on_order_delivered)

func _on_order_delivered(source: int, reward: int) -> void:
    board[source] = 0
    board_kinds[source] = -1
    coins += reward
    served += 1   # + logic lên cấp bếp như _on_serve_pressed cũ
    _refresh(); _save_game()
```
Lưu/nạp: thêm `"orders": orders.get_state()` vào _game_state / save; khi nạp gọi `orders.set_state(data.get("orders"))`
(sai định dạng thì tự bỏ qua). Server validate_state cần cho phép khoá "orders" (mảng 3 dict kind 0..6, tier 1..7, who 0..5).
Chạm-chọn rồi giao (không kéo): `orders.deliver(i, selected)`; `orders.find_match(i)` trả ô khớp (-1 nếu không).

## Đã thử (bản sao, Godot 4.8)
3 thẻ hiện đúng; món sai không nhận, món đúng nhận; giao xong ô trống, +18 xu (cấp 2), đơn mới sinh; set_state/get_state đúng.
