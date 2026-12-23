extends Control
## Màn đầu của BẢN BẠN BÈ (acc3 22/12/2026): hỏi 2 câu rồi mới vào Main.tscn. Đã trả lời thì vào thẳng.
## Mở lại từ Cài đặt: main đặt meta "doi_gia_dinh" trên SceneTree rồi đổi sang cảnh này.

const Vai := preload("res://vai.gd")
const GAME := "res://Main.tscn"
const CHON := Color("#ffb347")
const THUONG := Color("#fffaf0")

var nguoi := ""
var con := ""
var _b_nguoi := {}
var _b_con := {}
var _ten: LineEdit
var _cau: Label
var _vao: Button
var _khung: Control


func _ready() -> void:
    var doi := get_tree().has_meta("doi_gia_dinh")
    if doi:
        get_tree().remove_meta("doi_gia_dinh")
    var hs := Vai.ho_so()
    if not doi and not hs.is_empty():
        _vao_game()
        return
    get_tree().set_auto_accept_quit(true)
    get_tree().set_quit_on_go_back(true)
    _build()
    if not hs.is_empty():
        _chon_nguoi(hs["nguoi"])
        _chon_con(hs["con"])
        _ten.text = hs["ten"]
    _cap_nhat()


func _vao_game() -> void:
    get_tree().change_scene_to_file.call_deferred(GAME)


func _build() -> void:
    var nen := TextureRect.new()
    nen.texture = load("res://assets/intro.png")
    nen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    nen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    nen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    nen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(nen)
    var toi := ColorRect.new()
    toi.color = Color(0.08, 0.05, 0.03, 0.55)
    toi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    toi.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(toi)
    _khung = CenterContainer.new()
    _khung.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_khung)
    var the := PanelContainer.new()
    the.custom_minimum_size = Vector2(430, 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff3dc")
    sb.border_color = Color("#f1b85b")
    sb.set_border_width_all(4)
    sb.set_corner_radius_all(26)
    sb.set_content_margin_all(20)
    the.add_theme_stylebox_override("panel", sb)
    _khung.add_child(the)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 12)
    the.add_child(box)
    box.add_child(_chu("Chào mừng tới Bếp Nhỏ!", 26, Color("#b5541c")))

    box.add_child(_chu("1. Bạn là nam hay nữ?", 19, Color("#3b2a14")))
    var h1 := HBoxContainer.new()
    h1.add_theme_constant_override("separation", 12)
    box.add_child(h1)
    for x in [["nam", "Nam"], ["nu", "Nữ"]]:
        var b := _nut(x[1], 58)
        b.pressed.connect(_chon_nguoi.bind(x[0]))
        h1.add_child(b)
        _b_nguoi[x[0]] = b

    box.add_child(_chu("2. Bạn muốn có con trai hay con gái?\n(bé hiện tại hoặc tương lai)", 19, Color("#3b2a14")))
    var h2 := HBoxContainer.new()
    h2.add_theme_constant_override("separation", 12)
    box.add_child(h2)
    for x in [["trai", "Con trai", Vai.IMG_TRAI], ["gai", "Con gái", Vai.IMG_GAI]]:
        var b := _nut(x[1], 178)
        b.icon = load(x[2])
        b.expand_icon = true
        b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
        b.pressed.connect(_chon_con.bind(x[0]))
        h2.add_child(b)
        _b_con[x[0]] = b

    box.add_child(_chu("Bé tên gì?", 19, Color("#3b2a14")))
    _ten = LineEdit.new()
    _ten.placeholder_text = "Nhập tên bé"
    _ten.max_length = Vai.NAME_MAX
    _ten.alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ten.custom_minimum_size = Vector2(0, 54)
    _ten.add_theme_font_size_override("font_size", 22)
    _ten.add_theme_color_override("font_color", Color("#2b2208"))
    _ten.add_theme_color_override("font_placeholder_color", Color("#9a866a"))
    _ten.add_theme_color_override("caret_color", Color("#2b2208"))
    _ten.add_theme_stylebox_override("normal", _o(Color.WHITE, Color("#d9b67c")))
    _ten.add_theme_stylebox_override("focus", _o(Color.WHITE, Color("#ff8a3c")))
    _ten.text_changed.connect(func(_s: String) -> void: _cap_nhat())
    _ten.text_submitted.connect(func(_s: String) -> void: _ten.release_focus())
    box.add_child(_ten)

    _cau = _chu("", 16, Color("#8a5a2a"))
    _cau.custom_minimum_size.y = 46
    box.add_child(_cau)
    _vao = _nut("VÀO BẾP", 62)
    _vao.add_theme_font_size_override("font_size", 24)
    _vao.add_theme_stylebox_override("normal", _o(Color("#ff8a3c"), Color("#c95f14")))
    _vao.add_theme_stylebox_override("hover", _o(Color("#ff9a55"), Color("#c95f14")))
    _vao.add_theme_stylebox_override("pressed", _o(Color("#e8752a"), Color("#c95f14")))
    _vao.add_theme_stylebox_override("disabled", _o(Color("#d8cbb6"), Color("#bfae93")))
    _vao.add_theme_color_override("font_color", Color.WHITE)
    _vao.add_theme_color_override("font_hover_color", Color.WHITE)
    _vao.add_theme_color_override("font_disabled_color", Color("#6f6250"))
    _vao.pressed.connect(_xong)
    box.add_child(_vao)


func _chu(s: String, co: int, mau: Color) -> Label:
    var l := Label.new()
    l.text = s
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.add_theme_font_size_override("font_size", co)
    l.add_theme_color_override("font_color", mau)
    return l


func _o(nen: Color, vien: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = nen
    s.border_color = vien
    s.set_border_width_all(3)
    s.set_corner_radius_all(16)
    s.set_content_margin_all(8)
    return s


func _nut(s: String, cao: int) -> Button:
    var b := Button.new()
    b.text = s
    b.custom_minimum_size = Vector2(0, cao)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 20)
    for k in ["font_color", "font_hover_color", "font_pressed_color"]:
        b.add_theme_color_override(k, Color("#3b2a14"))
    _to(b, false)
    return b


func _to(b: Button, on: bool) -> void:
    for k in ["normal", "hover", "pressed"]:
        b.add_theme_stylebox_override(k, _o(CHON if on else THUONG, Color("#d9711c") if on else Color("#e2cda6")))


func _chon_nguoi(k: String) -> void:
    nguoi = k
    for x in _b_nguoi:
        _to(_b_nguoi[x], x == k)
    _cap_nhat()


func _chon_con(k: String) -> void:
    con = k
    for x in _b_con:
        _to(_b_con[x], x == k)
    _cap_nhat()


func _cap_nhat() -> void:
    var ten := Vai.sach_ten(_ten.text)
    _vao.disabled = nguoi.is_empty() or con.is_empty() or ten.is_empty()
    if _vao.disabled:
        _cau.text = "Trả lời đủ 2 câu rồi vào bếp nha!"
    else:
        _cau.text = "Bé %s sẽ gọi bạn là \"%s\" và chỉ bạn nấu ăn!" % [ten, "ba" if nguoi == "nam" else "mẹ"]


func _xong() -> void:
    if _vao.disabled:
        return
    if not Vai.luu(nguoi, con, _ten.text):
        _cau.text = "Không lưu được, máy còn đủ bộ nhớ không? Thử lại nhé."
        return
    _vao.disabled = true
    DisplayServer.virtual_keyboard_hide()
    _vao_game()


## Bàn phím ảo hiện lên thì đẩy bảng lên để ô tên không bị che.
func _process(d: float) -> void:
    if _khung == null:
        return
    var nang := 0.0
    if _ten.has_focus():
        var kb := float(DisplayServer.virtual_keyboard_get_height())
        if kb > 0.0:
            var ti_le := get_viewport_rect().size.y / maxf(1.0, float(DisplayServer.window_get_size().y))
            var day := _ten.global_position.y - _khung.position.y + _ten.size.y + 24.0
            nang = maxf(0.0, day - (get_viewport_rect().size.y - kb * ti_le))
    _khung.position.y = lerpf(_khung.position.y, -nang, minf(1.0, d * 12.0))
