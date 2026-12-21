# Chuỗi ghép theo nhóm (merge_chains.gd) — acc3 làm, Codex gắn vào main.gd

7 chuỗi × 7 cấp, khớp đúng 7 loại (board_kinds 0..6) đang có, nên save cũ vẫn dùng được. Tên tự đặt của Bếp Nhỏ:

| loại | chuỗi | cấp 1 → 7 | mở ở cấp bếp |
|---|---|---|---|
| 0 | Rau củ | Hạt giống → Mầm non → Cà rốt → Bó cà rốt → Cà rốt thái → Súp cà rốt → Nồi súp rau củ | 1 |
| 1 | Lò bánh mì | Bột mì → Bột nhào → Ổ bánh nhỏ → Bánh mì que → Bánh mì kẹp → Bánh mì đầy đủ → Mâm bánh mì | 1 |
| 2 | Trứng | Quả trứng → Trứng ốp → Trứng cuộn → Cơm trứng → Bánh flan → Trứng hấp thịt → Mâm trứng vàng | 1 |
| 3 | Cà chua | Cà chua bi → Cà chua → Sốt cà chua → Mì sốt cà → Canh chua → Lẩu cà chua → Nồi lẩu lớn | 2 |
| 4 | Sữa & phô mai | Ly sữa → Bơ → Phô mai lát → Bánh phô mai nhỏ → Bánh mì phô mai → Pizza → Pizza khổng lồ | 3 |
| 5 | Bánh ngọt | Đường → Viên kẹo → Bánh quy → Bánh su → Bánh bông lan → Bánh kem → Tháp bánh kem | 4 |
| 6 | Món đặc biệt | Lá thơm → Gia vị → Nước dùng → Bát phở → Phở đặc biệt → Mâm cỗ → Tiệc Bếp Nhỏ | 5 |

Hình: `assets/chains/<id>_<cấp>.svg` (id: rau, banhmi, trung, cachua, sua, ngot, dacbiet). Thiếu hình thì tự dùng hình cũ của loại.

## Gắn
```
const Chains = preload("res://merge_chains.gd")

func _food_texture_at(kind: int, tier: int) -> Texture2D:   # dùng thay _food_texture(kind) khi vẽ ô
    return Chains.icon(kind, tier)
# _refresh(): cell.icon = Chains.icon(kind, tier); cell.tooltip_text = "%s — cấp %d" % [Chains.name_of(kind, tier), tier]
# status sau khi ghép: "Ghép ra %s!" % Chains.name_of(board_kinds[destination], board[destination])
# order_panel: tên món theo cấp -> truyền Callable(Chains, "name_of") nếu muốn (hiện order_panel dùng FOOD_NAMES[kind]).
# Đơn mới chỉ nên đòi chuỗi đã mở: Chains.unlocked_kinds(kitchen_level)
```
Quy tắc ghép giữ nguyên như main.gd hiện tại (cùng loại + cùng cấp, tối đa 7) — `Chains.can_merge(...)` cho kết quả giống `_can_merge`.

## Đã thử (bản sao, Godot 4.8, headless)
Xem mục "Kết quả test" trong HOP_THU_CODEX.md (acc3, 21/12).
