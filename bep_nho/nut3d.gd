extends RefCounted
## Nút có biểu tượng 3D (0.9.2, acc2): dùng cho 3 nút góc trái màn nhà hàng và hàng nút dưới bàn bếp.
const Khay := preload("res://khay.gd")


## Biến nút b (đã có size) thành: hình 3D ở trên + chữ viền đậm ở dưới, không khung. Trả {"chu": Label, "cham": chấm đỏ}.
static func lap(b: Button, hinh: Texture2D, chu: String, dong: int = 1) -> Dictionary:
    b.text = ""
    b.focus_mode = Control.FOCUS_NONE
    for st in ["normal", "hover", "pressed", "focus", "disabled"]:
        b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
    var cao_chu := 4.0 + 17.0 * dong
    var t := TextureRect.new()
    t.texture = hinh
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    t.mouse_filter = Control.MOUSE_FILTER_IGNORE
    t.size = Vector2(b.size.x, b.size.y - cao_chu + 2.0)
    t.pivot_offset = t.size * 0.5
    b.add_child(t)
    var l := Label.new()
    l.text = chu
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", 13)
    l.add_theme_color_override("font_color", Color("#fff4d8"))
    l.add_theme_color_override("font_outline_color", Color("#3b1d08"))
    l.add_theme_constant_override("outline_size", 6)
    l.add_theme_constant_override("line_spacing", -2)
    l.position = Vector2(-6, b.size.y - cao_chu)
    l.size = Vector2(b.size.x + 12, cao_chu)
    b.add_child(l)
    var c := Khay.Cham.new()
    c.position = Vector2(b.size.x - 14.0, 12)
    c.visible = false
    b.add_child(c)
    b.button_down.connect(func() -> void: t.scale = Vector2(0.88, 0.88))
    b.button_up.connect(func() -> void: t.scale = Vector2.ONE)
    return {"chu": l, "cham": c}


## Khung nổi khối: mép dưới dày và sậm hơn, viền sáng.
static func khung(mau: Color, nhan: bool = false) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = mau.darkened(0.12) if nhan else mau
    s.set_corner_radius_all(14)
    s.border_color = mau.darkened(0.42)
    s.set_border_width_all(2)
    s.border_width_bottom = 3 if nhan else 6
    s.shadow_color = Color(0, 0, 0, 0.28)
    s.shadow_size = 3
    s.shadow_offset = Vector2(0, 2)
    s.content_margin_left = 4
    s.content_margin_right = 4
    s.content_margin_top = 5 if nhan else 3
    s.content_margin_bottom = 5 if nhan else 7
    return s


## Nút khung nổi khối: hình 3D trên, chữ dưới (hàng nút dưới bàn bếp).
static func lap_khung(b: Button, hinh: Texture2D, mau: Color, chu: Color) -> void:
    b.icon = hinh
    b.expand_icon = true
    b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
    b.custom_minimum_size.y = CAO
    b.add_theme_constant_override("icon_max_width", 46)
    b.add_theme_constant_override("h_separation", 0)
    b.add_theme_font_size_override("font_size", 13)
    b.add_theme_color_override("font_color", chu)
    b.add_theme_color_override("font_outline_color", mau.darkened(0.6))
    b.add_theme_constant_override("outline_size", 4)
    b.add_theme_stylebox_override("normal", khung(mau))
    b.add_theme_stylebox_override("hover", khung(mau.lightened(0.08)))
    b.add_theme_stylebox_override("pressed", khung(mau, true))
    b.add_theme_stylebox_override("disabled", khung(mau.darkened(0.3)))


const CAO := 74.0
