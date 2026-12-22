extends CanvasLayer
## Cài đặt (nút bánh răng ở màn nhà hàng, kiểu game gốc — acc2 21/12/2026).
## Nhạc nền / Âm thanh / Rung / Xem lại hướng dẫn / phiên bản. Lưu user://settings.cfg mục audio.

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const CFG := "user://settings.cfg"

var _game: Node
var _root: Control
var _music_b: Button
var _sfx_b: Button
var _vib_b: Button
var _ver: Label


func _init() -> void:
    layer = 22


func setup(game: Node, version_name: String) -> void:
    _game = game
    var cfg := ConfigFile.new()
    if cfg.load(CFG) == OK:
        var s = _game.get("sfx")
        if s != null:
            s.enabled = bool(cfg.get_value("audio", "sfx", true))
            s.haptics = bool(cfg.get_value("audio", "vibrate", true))
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
            close())
    _root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(320, 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fbf1dc")
    sb.border_color = Color("#2a9aa0")
    sb.set_border_width_all(6)
    sb.set_corner_radius_all(22)
    sb.set_content_margin_all(18)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)
    var head := Label.new()
    head.text = "Cài đặt"
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_theme_font_size_override("font_size", 24)
    head.add_theme_color_override("font_color", Color("#1f6a7a"))
    box.add_child(head)
    _music_b = _row_btn(box, _toggle_music)
    _sfx_b = _row_btn(box, _toggle_sfx)
    _vib_b = _row_btn(box, _toggle_vib)
    var tut_b := _row_btn(box, _replay_tutorial)
    tut_b.text = Vai.t("Xem lại hướng dẫn của Nhi Anh")
    if Vai.ban_be():
        var gd_b := _row_btn(box, func() -> void: _game.call("doi_gia_dinh"))
        gd_b.text = "Đổi tên bé / trả lời lại"
    _ver = Label.new()
    _ver.text = ("Bếp Nhỏ %s · quán nhà bé " % version_name + Vai.ten_be()) if Vai.ban_be() else "Bếp Nhỏ %s · làm tặng mẹ Nhi Anh" % version_name
    _ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ver.add_theme_font_size_override("font_size", 13)
    _ver.add_theme_color_override("font_color", Color("#8a6a4a"))
    box.add_child(_ver)
    var close_b := Button.new()
    close_b.text = "Đóng"
    close_b.flat = true
    close_b.add_theme_color_override("font_color", Color("#8a6a4a"))
    close_b.pressed.connect(close)
    box.add_child(close_b)


func _row_btn(box: VBoxContainer, cb: Callable) -> Button:
    var b := Button.new()
    b.custom_minimum_size = Vector2(0, 50)
    b.add_theme_font_size_override("font_size", 17)
    b.add_theme_color_override("font_color", Color("#3b2a14"))
    b.add_theme_color_override("font_hover_color", Color("#3b2a14"))
    var s := StyleBoxFlat.new()
    s.bg_color = Color("#ffe2a8")
    s.set_corner_radius_all(14)
    b.add_theme_stylebox_override("normal", s)
    b.add_theme_stylebox_override("hover", s)
    b.pressed.connect(cb)
    box.add_child(b)
    return b


func open() -> void:
    _refresh()
    _root.visible = true


func close() -> void:
    _root.visible = false


func _refresh() -> void:
    var m = _game.get("music")
    var s = _game.get("sfx")
    _music_b.text = "Nhạc nền: " + ("BẬT 🎵" if m != null and m.enabled else "TẮT")
    _sfx_b.text = "Âm thanh: " + ("BẬT" if s != null and s.enabled else "TẮT")
    _vib_b.text = "Rung: " + ("BẬT" if s != null and s.haptics else "TẮT")


func _save() -> void:
    var s = _game.get("sfx")
    var cfg := ConfigFile.new()
    cfg.load(CFG)
    if s != null:
        cfg.set_value("audio", "sfx", s.enabled)
        cfg.set_value("audio", "vibrate", s.haptics)
    cfg.save(CFG)


func _toggle_music() -> void:
    _game.call("_on_music_button_pressed")
    _refresh()


func _toggle_sfx() -> void:
    var s = _game.get("sfx")
    if s != null:
        s.enabled = not s.enabled
    _save()
    _refresh()


func _toggle_vib() -> void:
    var s = _game.get("sfx")
    if s != null:
        s.haptics = not s.haptics
    _save()
    _refresh()


func _replay_tutorial() -> void:
    close()
    _game.call("replay_tutorial")
