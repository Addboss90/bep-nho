# Máy tạo nguyên liệu trên bàn (generator_tile.gd) — acc3 làm, Codex gắn vào main.gd

**22/12 (chủ): máy KHÔNG giới hạn lượt, không nghỉ** (UNLIMITED = true trong generator_tile.gd). Đoạn nói về 8 lượt / 90 giây bên dưới là luật cũ, chỉ chạy khi đổi về false.

Máy chiếm 1 ô bàn. Chạm máy → món cấp 1 (12% ra cấp 2) của chuỗi máy rơi vào **ô trống gần nhất**, tốn 1 năng lượng.
Mỗi máy 8 lượt, hết thì nghỉ 90 giây (tính theo giờ thật, tắt game vẫn hồi). Máy mở dần theo cấp bếp:
cấp 1: góc trên trái (Rau củ + Bánh mì), góc trên phải (Trứng); cấp 2: góc dưới trái (Cà chua);
cấp 3: góc dưới phải (Sữa & phô mai); cấp 4: giữa bàn (Bánh ngọt + Món đặc biệt).
Ô máy mang dấu **-1** trong board → mọi chỗ main.gd kiểm `board[i] > 0` (kéo, ghép) và `board.find(0)` tự bỏ qua máy.

## Gắn (thay nút "TẠO NGUYÊN LIỆU" cũ — có thể giữ nút cũ làm "chạm máy gần nhất")
```
var gens = preload("res://generator_tile.gd").new()
# _ready(), SAU _load_game():
add_child(gens)
gens.setup(COLUMNS, ROWS)
gens.set_state(saved_data.get("generators"))          # trong _apply_game_state (nếu có)
for c in gens.ensure_layout(kitchen_level):           # mới chơi / save cũ chưa có máy
    gens.relocate_items_from(c, board, board_kinds)   # dời món đang nằm ở ô sắp đặt máy
gens.mark_board(board)

# _on_cell_pressed(index): ĐẦU HÀM
if gens.is_generator(index):
    var r: Dictionary = gens.tap(index, board, energy)
    if r.ok:
        board[r.slot] = r.tier
        board_kinds[r.slot] = r.kind
        energy -= r.energy_cost
        _refresh(); _save_game()
        fx.spawn_pop(cells[r.slot], _food_texture(r.kind))
    if r.reason != "":
        status_label.text = r.reason
    return

# _cell_can_drop_data / _cell_drop_data: không cho thả lên máy
if gens.is_generator(destination): return false   # (và return trong _cell_drop_data)

# _refresh(): trong vòng vẽ ô, TRƯỚC nhánh tier == 0:
if gens.is_generator(index):
    gens.decorate(cell, index); continue

# _process(delta): mỗi ~1 giây
if gens.tick(): _refresh()

# Lên cấp bếp: lặp lại khối ensure_layout + relocate + mark_board ở trên.

# Lưu / gửi máy chủ:  "board": gens.board_for_save(board), "generators": gens.get_state()
```
**Máy chủ:** board gửi lên vẫn chỉ có 0..7 (board_for_save). Cần cho phép thêm khoá `"generators"`: mảng ≤ 49 dict
{cell 0..48, kinds mảng 1..7 số 0..6, charges 0..99, max 1..99, recharge 5..3600, refill_at ≥ 0}.
_apply_game_state đang clamp board về 0..7 → nhớ gọi `gens.mark_board(board)` sau khi nạp (kể cả nạp từ máy chủ).

## Đã thử (bản sao, Godot 4.8, headless)
Xem mục "Kết quả test" trong HOP_THU_CODEX.md (acc3, 21/12).
