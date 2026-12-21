# Hiệu ứng kéo thả (drag_fx.gd) — Claude làm, Codex gắn vào main.gd

Chủ dự án nhờ Claude giúp phần animation kéo thả. Codex đang giữ main.gd (DANG LAM item images),
nên Claude chỉ thêm file riêng **prototype/drag_fx.gd** và hướng dẫn này. Claude KHÔNG sửa main.gd.

## Có gì
- Cầm món lên: ô gốc mờ đi, món "nhấc" lên (phóng to, có bóng đổ, lắc lư nhẹ), tâm món nằm dưới ngón tay.
- Rê qua ô đích: viền nhấp nháy — xanh lá = ghép được, vàng = đổi chỗ / di chuyển.
- Thả ghép: món mới nảy lên + vòng sáng lan ra + 8 hạt bắn.
- Thả đổi chỗ: món kéo bay vào ô đích, món kia trượt về ô cũ.
- Thả vào ô trống: món trượt vào ô.
- Thả hụt (ra ngoài bàn): món bay về ô cũ.
- Nút TẠO NGUYÊN LIỆU: món mới rơi nảy vào ô.
- shake(cell, tex): lắc ô khi thao tác không hợp lệ (tuỳ dùng).
Mọi hình động vẽ trên CanvasLayer riêng, không đổi scale/vị trí Button trong GridContainer; xong tự dọn.

## Gắn vào main.gd (6 chỗ)
1. Biến: `var fx` (dưới `var serve_button: Button`).
2. Trong `_ready()` sau `_build_ui()`:
   `fx = preload("res://drag_fx.gd").new()` và `add_child(fx)`.
3. `_cell_get_drag_data`: thay 6 dòng tạo TextureRect preview bằng
   `set_drag_preview(fx.begin_drag(cells[index], _food_texture(board_kinds[index])))`.
4. `_cell_can_drop_data`: tính `ok` như cũ; nếu ok thì `fx.hover(cells[destination], _can_merge(source, destination))`; return ok.
   Thêm hàm `_can_merge(source, destination)` = đúng điều kiện ghép trong `_move_or_merge` (cùng cấp, cùng loại, cấp < 7).
5. `_cell_drop_data`: sau kiểm tra hợp lệ gọi `fx.dropped()`; TRƯỚC `_move_or_merge` lưu
   `merge := _can_merge(...)`, `was_empty := board[destination] == 0`, `tex_moved` (hình món nguồn), `tex_other` (hình món đích hoặc null);
   SAU `_refresh()`:
   - merge -> `fx.merge_pop(cells[destination], _food_texture(board_kinds[destination]))`
   - was_empty -> `fx.move(cells[source], cells[destination], tex_moved)`
   - còn lại -> `fx.swap(cells[source], cells[destination], tex_moved, tex_other)`
6. `_on_generate_pressed` sau `_save_game()`: `fx.spawn_pop(cells[slot], _food_texture(board_kinds[slot]))`.
   (Tuỳ chọn: luồng chạm-chạm trong `_on_cell_pressed` cũng gọi move/swap/merge_pop như trên với `from_finger=false`.)

Nếu Codex đổi sang "danh tính item" (item id thay cho kind), chỉ cần truyền đúng Texture2D của món — drag_fx không biết gì về dữ liệu bàn.

## Đã thử
Claude chép prototype ra thư mục tạm, gắn đúng 6 chỗ trên vào bản sao main.gd, chạy Godot 4.8 (cửa sổ thật, GL Compatibility):
ghép 0->1, đổi chỗ 8<->9, di chuyển 9->20, thả ra ngoài, tạo nguyên liệu. Kết quả bàn đúng, mọi ô hiện lại đủ (modulate = 1),
lớp hiệu ứng tự dọn hết (0 node còn lại), không lỗi script. Chưa thử trên điện thoại thật (cảm ứng).
