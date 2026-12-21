# acc3 — giai đoạn 2 (đánh bóng). Áp lên prototype/main.gd MỚI NHẤT của Codex:
#   python integration/va_giai_doan2.py main.gd
# Mỗi chỗ sửa tìm đúng đoạn gốc; thiếu đoạn nào thì báo và KHÔNG ghi file. Chạy lại lần 2 = không đổi gì.
import sys
sys.stdout.reconfigure(encoding="utf-8")

EDITS = [
    # chữ nhỏ -> tối thiểu 13 (khung 480 px phóng lên điện thoại ~2.25 lần; 11 px chỉ còn ~9 sp)
    ('label.custom_minimum_size.y = 36', 'label.custom_minimum_size.y = 44'),
    ('gift_button.custom_minimum_size = Vector2(84, 36)', 'gift_button.custom_minimum_size = Vector2(84, 44)'),
    ('Kéo món vào khách để giao", 11,', 'Kéo món vào khách để giao", 13,'),
    ('update_button.add_theme_font_size_override("font_size", 12)', 'update_button.add_theme_font_size_override("font_size", 13)'),
    ('status_label = _label("Chơi offline · Tiến trình tự lưu trên máy", 11,', 'status_label = _label("Chơi offline · Tiến trình tự lưu trên máy", 13,'),
    # hộp HẾT NĂNG LƯỢNG + nút mở quà
    ('var tut: CanvasLayer\n', 'var tut: CanvasLayer\nvar energy_pop: CanvasLayer\n'),
    ('    tut = preload("res://tutorial.gd").new()',
     '    energy_pop = preload("res://energy_popup.gd").new()\n'
     '    add_child(energy_pop)\n'
     '    energy_pop.gift_pressed.connect(func() -> void: shop.open())\n'
     '    tut = preload("res://tutorial.gd").new()'),
    ('        fx.shake(cells[index], cells[index].icon)\n    if r.reason != "":',
     '        fx.shake(cells[index], cells[index].icon)\n'
     '        if energy <= 0 and gens.charges(index) > 0:\n'
     '            energy_pop.show_empty(energy, MAX_ENERGY, ENERGY_REGEN_SECONDS - energy_progress, ENERGY_REGEN_SECONDS)\n'
     '    if r.reason != "":'),
    # CÂN BẰNG (bao_cao/can_bang.md, phương án V4): ghép chỉ hồi năng lượng khi ra món cấp >= 3,
    # người mới bắt đầu đầy 30 năng lượng, khách bắt đầu đòi tới cấp 3 và không vượt quá cấp bếp + 2.
    ('        if energy < MAX_ENERGY:\n            energy += 1\n        coins += board[destination]',
     '        if board[destination] >= 3 and energy < MAX_ENERGY:\n            energy += 1\n        coins += board[destination]'),
    ('var energy := 12\n', 'var energy := 30\n'),
    ('var order_tier := 2\n', 'var order_tier := 3\n'),
    ('    order_tier = mini(2 + int(served / 3), 6)',
     '    order_tier = mini(mini(3 + int(served / 4), kitchen_level + 2), 6)'),
]

def main(path):
    s = open(path, encoding="utf-8").read()
    missing = []
    for old, new in EDITS:
        if new in s:
            continue            # đã áp rồi
        if s.count(old) != 1:
            missing.append(old[:70])
            continue
        s = s.replace(old, new)
    if missing:
        print("KHÔNG ÁP ĐƯỢC (không thấy đúng 1 chỗ):")
        for m in missing:
            print("  -", m)
        sys.exit(1)
    open(path, "w", encoding="utf-8").write(s)
    print("ĐÃ ÁP", len(EDITS), "chỗ sửa vào", path)

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "main.gd")
