extends CanvasLayer
## Màn mở đầu + loading (acc2 21/12/2026, chủ yêu cầu "intro bằng ảnh + loading cho chuyên nghiệp").
## Ảnh nền: assets/intro.png nếu có (ChatGPT vẽ), không thì assets/splash.png.
## Thanh tải chạy qua các chặng có chữ vui; xong thì hiện "Chạm để vào bếp" rồi mờ dần. main.gd thêm vào đầu _ready.

signal finished

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const STAGES := [
    "Đang nhóm lửa bếp...",
    "Đang đi chợ mua rau...",
    "Đang gọi Nhi Anh dậy...",
    "Đang mời khách vào quán...",
    "Đang kết nối máy chủ...",
    "Bếp đã sẵn sàng!",
]
const TIPS := [
    "Mẹo: ghép 2 món giống nhau để ra món ngon hơn.",
    "Mẹo: hết năng lượng thì bấm CHỒNG để bóc lột.",
    "Mẹo: món chín cần thêm nguyên liệu, nấu lẩu nhớ có cà chua và tôm.",
    "Mẹo: cất món chưa dùng vào KHO 12 ô.",
    "Mẹo: vòng quay miễn phí mỗi 4 giờ.",
    "Mẹo: chụm 2 ngón để phóng to khu nhà hàng.",
]
const DURATION := 2.6

var _root: Control
var _bar: ProgressBar
var _stage: Label
var _tap: Label
var _t := 0.0
var _ready_to_go := false
var _done := false


func _init() -> void:
    layer = 100


func _ready() -> void:
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_STOP
    _root.gui_input.connect(_on_input)
    add_child(_root)
    var bg := ColorRect.new()
    bg.color = Color("#14202e")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(bg)
    var img := TextureRect.new()
    var path := "res://assets/intro.png" if ResourceLoader.exists("res://assets/intro.png") else "res://assets/splash.png"
    img.texture = load(path)
    img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    img.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(img)
    # ảnh phóng nhẹ chậm cho có hồn
    img.pivot_offset = Vector2(240, 480)
    var zt := create_tween().set_loops()
    zt.tween_property(img, "scale", Vector2(1.06, 1.06), 6.0).set_trans(Tween.TRANS_SINE)
    zt.tween_property(img, "scale", Vector2(1.0, 1.0), 6.0).set_trans(Tween.TRANS_SINE)
    if path.ends_with("intro.png"):
        # ảnh vẽ không có chữ -> tự đặt tên game phía trên
        var title := _label("BẾP NHỎ", 64, Color("#ffd23f"))
        title.add_theme_color_override("font_outline_color", Color("#7a3a05"))
        title.add_theme_constant_override("outline_size", 14)
        title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
        title.offset_top = 70
        title.offset_bottom = 160
        _root.add_child(title)
    # dải tối phía dưới để chữ dễ đọc
    var shade := ColorRect.new()
    shade.color = Color(0, 0, 0, 0.45)
    shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    shade.offset_top = -190
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(shade)
    var box := VBoxContainer.new()
    box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    box.offset_top = -170
    box.offset_bottom = -24
    box.offset_left = 36
    box.offset_right = -36
    box.add_theme_constant_override("separation", 8)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(box)
    _stage = _label(Vai.t(STAGES[0]), 18, Color("#fff4dc"))
    box.add_child(_stage)
    _bar = ProgressBar.new()
    _bar.custom_minimum_size = Vector2(0, 22)
    _bar.max_value = 100
    _bar.show_percentage = false
    var sb_bg := StyleBoxFlat.new()
    sb_bg.bg_color = Color(1, 1, 1, 0.18)
    sb_bg.set_corner_radius_all(11)
    sb_bg.border_color = Color("#ffe08a")
    sb_bg.set_border_width_all(2)
    var sb_fg := StyleBoxFlat.new()
    sb_fg.bg_color = Color("#ffb347")
    sb_fg.set_corner_radius_all(11)
    _bar.add_theme_stylebox_override("background", sb_bg)
    _bar.add_theme_stylebox_override("fill", sb_fg)
    box.add_child(_bar)
    var tip := _label(Vai.t(TIPS[randi() % TIPS.size()]), 14, Color("#d8e6f0"))
    tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(tip)
    _tap = _label("Chạm để vào bếp", 24, Color("#ffe27a"))
    _tap.add_theme_color_override("font_outline_color", Color("#7a3a05"))
    _tap.add_theme_constant_override("outline_size", 8)
    _tap.visible = false
    box.add_child(_tap)


func _label(t: String, fs: int, c: Color) -> Label:
    var l := Label.new()
    l.text = t
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", c)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l


func _process(d: float) -> void:
    if _done:
        return
    _t += d
    var k := clampf(_t / DURATION, 0.0, 1.0)
    # chạy nhanh đầu, chậm dần (giống tải thật)
    _bar.value = (1.0 - pow(1.0 - k, 2.2)) * 100.0
    _stage.text = Vai.t(STAGES[mini(int(k * (STAGES.size() - 1) + 0.0001), STAGES.size() - 1)])
    if k >= 1.0 and not _ready_to_go:
        _ready_to_go = true
        _tap.visible = true
        var bt := create_tween().set_loops()
        bt.tween_property(_tap, "modulate:a", 0.35, 0.6)
        bt.tween_property(_tap, "modulate:a", 1.0, 0.6)


func _on_input(e: InputEvent) -> void:
    var pressed: bool = (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed)
    if pressed and _ready_to_go:
        close()


## Đóng màn mở đầu (mờ dần) và báo finished.
func close() -> void:
    if _done:
        return
    _done = true
    var ft := create_tween()
    ft.tween_property(_root, "modulate:a", 0.0, 0.45)
    ft.tween_callback(func() -> void:
        finished.emit()
        queue_free())


func is_done() -> bool:
    return _done
