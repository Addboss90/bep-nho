# Thùng bán món (trash_sell.gd) — acc3 làm, Codex gắn vào main.gd

Kéo món từ bàn thả vào thùng "🗑 Bán món" → nhận xu (cấp 1: 1 xu … cấp 7: 64 xu, rẻ hơn giao đơn để người chơi
vẫn ưu tiên giao). Rê qua thùng hiện "Bán +N xu". Món cấp 5+ phải thả 2 lần trong 4 giây (lần đầu thùng hỏi lại,
món bay về chỗ cũ). Ô máy tạo (-1) không bán được.

## Gắn
```
var trash = preload("res://trash_sell.gd").new()
# _build_ui(): đặt cạnh bàn, ví dụ một HBoxContainer dưới bàn chứa [trash | nút khác]
bottom_row.add_child(trash)
trash.setup(self)
trash.item_sold.connect(_on_item_sold)

func _on_item_sold(source: int, coins_gained: int) -> void:
    board[source] = 0
    board_kinds[source] = -1
    coins += coins_gained
    selected = -1
    status_label.text = "Đã bán món, nhận %d xu." % coins_gained
    _refresh(); _save_game()

# Chạm-chọn rồi bán (không kéo): khi selected >= 0 và người chơi chạm thùng -> trash.sell(selected)
```
Drag data giữ nguyên dạng main.gd đang dùng: `{"from": index}`. drag_fx tự cho món bay về nếu thả không được nhận.

## Đã thử (bản sao, Godot 4.8, headless)
Xem mục "Kết quả test" trong HOP_THU_CODEX.md (acc3, 21/12).
