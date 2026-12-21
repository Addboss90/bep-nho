# Rương thưởng lên cấp bếp (chest_reward.gd) — acc3 làm, Codex gắn vào main.gd

Lên cấp bếp → màn tối + rương rung "Chạm để mở" → chạm: rương nảy, mở nắp, hiện quà → nút NHẬN.
Quà cố định theo cấp (không ngẫu nhiên): xu = 20 + 10×cấp, năng lượng = 5 + cấp (tối đa 25), 1 món cấp 2
(món mẫu của chuỗi vừa mở nếu cấp đó mở chuỗi mới), cấp chia hết cho 3 thêm 1 món cấp 3, và dòng "Mở chuỗi mới".
Lên nhiều cấp một lúc → rương xếp hàng, mở lần lượt.

## Gắn
```
var chest = preload("res://chest_reward.gd").new()
# _ready():
add_child(chest)
chest.rewards_claimed.connect(_on_chest_claimed)
chest.set_state(saved_data.get("chests"))      # trong _apply_game_state, nếu có

# Chỗ lên cấp bếp (hiện ở _on_serve_pressed / _on_order_delivered): thay "coins += 20" bằng
chest.open(kitchen_level)

func _on_chest_claimed(r: Dictionary) -> void:
    coins += int(r.coins)
    energy += int(r.energy)          # được vượt MAX_ENERGY (giống quà shop); hồi tự nhiên chỉ chạy khi < MAX
    for it in r.items:
        var slot := board.find(0)    # hoặc gens.nearest_empty(board, 24) nếu đã gắn generator_tile
        if slot >= 0:
            board[slot] = int(it.tier); board_kinds[slot] = int(it.kind)
            fx.spawn_pop(cells[slot], _food_texture(int(it.kind)))
        else:
            coins += Chains.sell_value(int(it.kind), int(it.tier)) * 2   # bàn đầy: đổi ra xu
    # nếu đã gắn generator_tile: for c in gens.ensure_layout(kitchen_level): ... (máy mới của chuỗi vừa mở)
    _refresh(); _save_game()

# Lưu:  "chests": chest.get_state()     (mảng số cấp chưa nhận; máy chủ cho phép mảng ≤ 50 số 2..999)
```
Hình rương: assets/chains/chest.svg, chest_open.svg (thiếu thì hiện 🎁/🎉).

## Đã thử (bản sao, Godot 4.8, headless)
Xem mục "Kết quả test" trong HOP_THU_CODEX.md (acc3, 21/12).
