extends CanvasLayer
## Hộp báo HẾT NĂNG LƯỢNG (acc3). Hiện khi người chơi chạm máy lúc năng lượng = 0:
##   "Hết năng lượng!"  · hồi 1 mỗi 30 giây · còn mm:ss là có lại 1 / đầy sau ~N phút
##   [🎁 MỞ QUÀ]  [Chờ hồi]
## Không làm phiền: mỗi lần hiện xong thì 45 giây sau mới hiện lại (giữa chừng chỉ rung máy như cũ).
##
## Gắn:
##   var energy_pop = preload("res://energy_popup.gd").new()
##   add_child(energy_pop)
##   energy_pop.gift_pressed.connect(_on_gift_button_pressed)       # mở cửa hàng quà
##   # trong _tap_generator khi tap thất bại vì hết năng lượng:
##   energy_pop.show_empty(energy, MAX_ENERGY, ENERGY_REGEN_SECONDS - energy_progress, ENERGY_REGEN_SECONDS)

signal gift_pressed

const COOLDOWN := 45.0

var _root: Control
var _title: Label
var _body: Label
var _last_shown := -1000.0

func _init() -> void:
    layer = 25
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close())
    _root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(center)
    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(320, 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#2a2340")
    sb.border_color = Color("#f1b85b")
    sb.set_border_width_all(3)
    sb.set_corner_radius_all(18)
    sb.content_margin_left = 20
    sb.content_margin_right = 20
    sb.content_margin_top = 16
    sb.content_margin_bottom = 16
    card.add_theme_stylebox_override("panel", sb)
    center.add_child(card)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 12)
    card.add_child(col)
    _title = Label.new()
    _title.text = "⚡ Hết năng lượng!"
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title.add_theme_font_size_override("font_size", 22)
    _title.add_theme_color_override("font_color", Color("#ffe4a3"))
    col.add_child(_title)
    _body = Label.new()
    _body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _body.add_theme_font_size_override("font_size", 15)
    _body.add_theme_color_override("font_color", Color("#e8e0f5"))
    col.add_child(_body)
    var gift := _button(preload("res://vai.gd").t("BÓC LỘT CHỒNG"), Color("#7ec8f0"), Color("#10283a"))
    gift.pressed.connect(func(): close(); gift_pressed.emit())
    col.add_child(gift)
    var wait := _button("Chờ hồi · ghép món trên bàn", Color("#3c4f66"), Color("#e8f1f8"))
    wait.pressed.connect(close)
    col.add_child(wait)

func _button(text_value: String, bg: Color, fg: Color) -> Button:
    var b := Button.new()
    b.text = text_value
    b.custom_minimum_size = Vector2(0, 48)
    b.add_theme_font_size_override("font_size", 16)
    b.add_theme_color_override("font_color", fg)
    b.add_theme_color_override("font_hover_color", fg)
    b.add_theme_color_override("font_pressed_color", fg)
    for state in ["normal", "hover", "pressed", "focus"]:
        var s := StyleBoxFlat.new()
        s.bg_color = bg if state != "pressed" else bg.darkened(0.15)
        s.set_corner_radius_all(12)
        b.add_theme_stylebox_override(state, s)
    return b

static func fmt_time(seconds: float) -> String:
    var s := maxi(int(ceil(seconds)), 0)
    return "%d:%02d" % [s / 60, s % 60]

## Văn bản thân hộp (tách riêng để test).
static func body_text(energy: int, max_energy: int, next_in: float, regen_seconds: float) -> String:
    var missing := maxi(max_energy - energy, 0)
    var full_in := next_in + regen_seconds * maxi(missing - 1, 0)
    return "Năng lượng tự hồi 1 mỗi %d giây.\nCòn %s là có lại 1 · đầy sau khoảng %d phút.\nTrong lúc chờ: ghép món trên bàn hoặc giao cho khách." % [
        int(regen_seconds), fmt_time(next_in), int(ceil(full_in / 60.0))]

## Trả true nếu hộp thật sự hiện (không trong thời gian nghỉ).
func show_empty(energy: int, max_energy: int, next_in: float, regen_seconds: float) -> bool:
    var now := Time.get_ticks_msec() / 1000.0
    if _root.visible or now - _last_shown < COOLDOWN:
        return false
    _last_shown = now
    _body.text = body_text(energy, max_energy, next_in, regen_seconds)
    _root.visible = true
    _root.modulate.a = 0.0
    create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)
    return true

func is_open() -> bool:
    return _root.visible

func close() -> void:
    _root.visible = false
