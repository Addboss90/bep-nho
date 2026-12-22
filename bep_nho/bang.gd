extends CanvasLayer
## Khung bảng dùng chung (acc2 22/12/2026) cho các màn 0.9.0: tiêu đề, danh sách cuộn, nút Đóng + hàm tạo nhãn/nút/hộp.
## File con: extends "res://bang.gd", gọi make(tiêu đề, màu) trong setup, ghi đè fill() để đổ nội dung vào _list.

const Vai := preload("res://vai.gd")
const INK := Color("#5a3a1a")
const SOFT := Color("#8a6a4a")
const TEAL := Color("#1f6a7a")
const GREEN := Color("#3fae3a")
const CARD := Color("#fff7ea")
const DONE := Color("#d9f2cf")
const OFF := Color("#e6dcc8")

var _root: Control
var _title: Label
var _sub: Label
var _list: VBoxContainer
var _scroll: ScrollContainer


func _init() -> void:
    layer = 22


func make(title: String, border: Color) -> void:
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.6)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
            close())
    _root.add_child(dim)
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.offset_left = 18
    panel.offset_right = -18
    panel.offset_top = 64
    panel.offset_bottom = -64
    var sb := box(Color("#fbf1dc"), 22, 14)
    sb.border_color = border
    sb.set_border_width_all(6)
    panel.add_theme_stylebox_override("panel", sb)
    _root.add_child(panel)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 8)
    panel.add_child(v)
    _title = label(title, 24, TEAL)
    v.add_child(_title)
    _sub = label("", 14, SOFT)
    v.add_child(_sub)
    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    v.add_child(_scroll)
    _list = VBoxContainer.new()
    _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _list.add_theme_constant_override("separation", 8)
    _scroll.add_child(_list)
    var b := button("Đóng", 18, GREEN, Color.WHITE)
    b.custom_minimum_size = Vector2(0, 50)
    b.pressed.connect(close)
    v.add_child(b)


func is_open() -> bool:
    return _root != null and _root.visible


func close() -> void:
    if _root != null:
        _root.visible = false


func open() -> void:
    _root.visible = true
    _scroll.scroll_vertical = 0
    refresh()


func refresh() -> void:
    if not is_open():
        return
    for c in _list.get_children():
        _list.remove_child(c)
        c.queue_free()
    fill()


## File con ghi đè.
func fill() -> void:
    pass


# ------------------------------------------------------------------ đồ dùng chung

## Nhãn tự xuống dòng (chỉ thả vào khung có bề ngang: _list, cột giãn hết cỡ; hàng ngang thì đặt custom_minimum_size.x).
static func label(t: String, fs: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
    var l := Label.new()
    l.text = t
    l.horizontal_alignment = align
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", color)
    return l


static func button(t: String, fs: int, bg: Color, fg: Color) -> Button:
    var b := Button.new()
    b.text = t
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", fs)
    for st in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
        b.add_theme_color_override(st, fg)
    for st in ["normal", "hover", "pressed", "disabled"]:
        b.add_theme_stylebox_override(st, box(bg, 12, 6))
    return b


static func box(c: Color, radius: int, margin: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.set_corner_radius_all(radius)
    s.set_content_margin_all(margin)
    return s


static func picture(tex: Texture2D, w: float, h: float) -> TextureRect:
    var r := TextureRect.new()
    r.texture = tex
    r.custom_minimum_size = Vector2(w, h)
    r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return r


## Thẻ nền bo tròn, trong là 1 hàng ngang; trả [thẻ, hàng]. Chạm xuyên qua để vẫn cuộn được.
static func card(bg: Color) -> Array:
    var p := PanelContainer.new()
    p.mouse_filter = Control.MOUSE_FILTER_PASS
    p.add_theme_stylebox_override("panel", box(bg, 12, 8))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_child(row)
    return [p, row]


static func column() -> VBoxContainer:
    var c := VBoxContainer.new()
    c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    c.add_theme_constant_override("separation", 2)
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return c


static func customer_tex(who: int) -> Texture2D:
    for ext in ["png", "svg"]:
        var path := "res://assets/customers/%d.%s" % [Vai.so_anh_khach(who), ext]
        if ResourceLoader.exists(path):
            return load(path)
    return null


static func to_int(v: Variant, fallback: int) -> int:
    if v is int:
        return v
    if v is float and is_finite(v) and absf(v) < 1.0e15:
        return int(v)
    return fallback


## Số ngày theo giờ địa phương (từ 1970).
static func day_now() -> int:
    return floori((Time.get_unix_time_from_system() + int(Time.get_time_zone_from_system().get("bias", 0)) * 60) / 86400.0)
