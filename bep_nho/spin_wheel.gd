extends CanvasLayer
## Vòng quay may mắn (kiểu game gốc, acc2 21/12/2026; hình tự vẽ).
## Miễn phí 1 lần mỗi FREE_HOURS giờ; hết lượt thì quay bằng kim cương.
## main.gd: wheel.setup(self) — main cần có biến gems, spin_next và hàm spin_result(kind, amount, paid).

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên

const FREE_HOURS := 4
const GEM_COST := 10
const SEGMENTS := [
    {"t": "⚡10", "k": "energy", "n": 10, "c": Color("#ffd23f"), "w": 22},
    {"t": "30 xu", "k": "coins", "n": 30, "c": Color("#ff9a3d"), "w": 20},
    {"t": "💎5", "k": "gems", "n": 5, "c": Color("#c58bff"), "w": 14},
    {"t": "⚡25", "k": "energy", "n": 25, "c": Color("#7ed957"), "w": 14},
    {"t": "80 xu", "k": "coins", "n": 80, "c": Color("#4fc3f7"), "w": 12},
    {"t": "⚡50", "k": "energy", "n": 50, "c": Color("#ff7aa0"), "w": 8},
    {"t": "💎15", "k": "gems", "n": 15, "c": Color("#9a6bff"), "w": 6},
    {"t": "150 xu", "k": "coins", "n": 150, "c": Color("#ffb300"), "w": 4},
]

var _game: Node
var _root: Control
var _wheel: WheelDraw
var _btn: Button
var _info: Label
var _spinning := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
    layer = 22
    _rng.randomize()


func setup(game: Node) -> void:
    _game = game
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.6)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and not _spinning:
            close())
    _root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(center)
    var panel := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fbf1dc")
    sb.border_color = Color("#f5a524")
    sb.set_border_width_all(6)
    sb.set_corner_radius_all(22)
    sb.set_content_margin_all(16)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)
    var head := Label.new()
    head.text = "Vòng quay may mắn"
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_theme_font_size_override("font_size", 24)
    head.add_theme_color_override("font_color", Color("#b8501e"))
    box.add_child(head)
    _wheel = WheelDraw.new()
    _wheel.custom_minimum_size = Vector2(300, 320)
    _wheel.segments = SEGMENTS
    box.add_child(_wheel)
    _info = Label.new()
    _info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _info.add_theme_font_size_override("font_size", 15)
    _info.add_theme_color_override("font_color", Color("#5a3a1a"))
    box.add_child(_info)
    _btn = Button.new()
    _btn.custom_minimum_size = Vector2(0, 56)
    _btn.add_theme_font_size_override("font_size", 20)
    _btn.add_theme_color_override("font_color", Color.WHITE)
    var bs := StyleBoxFlat.new()
    bs.bg_color = Color("#5cc23a")
    bs.set_corner_radius_all(16)
    _btn.add_theme_stylebox_override("normal", bs)
    _btn.add_theme_stylebox_override("hover", bs)
    var bd := bs.duplicate()
    bd.bg_color = Color("#9aa59a")
    _btn.add_theme_stylebox_override("disabled", bd)
    _btn.pressed.connect(_spin)
    box.add_child(_btn)
    var close_b := Button.new()
    close_b.text = "Đóng"
    close_b.flat = true
    close_b.add_theme_color_override("font_color", Color("#8a6a4a"))
    close_b.pressed.connect(close)
    box.add_child(close_b)


func free_in() -> int:
    if _game == null:
        return 0
    return maxi(0, int(_game.get("spin_next")) - int(Time.get_unix_time_from_system()))


func open() -> void:
    _root.visible = true
    _update()


func close() -> void:
    if not _spinning:
        _root.visible = false


func _process(_d: float) -> void:
    if _root != null and _root.visible and not _spinning:
        _update()


func _update() -> void:
    var left := free_in()
    var gems: int = int(_game.get("gems")) if _game != null else 0
    if left <= 0:
        _btn.text = "QUAY MIỄN PHÍ"
        _btn.disabled = false
        _info.text = "Mỗi %d giờ được quay miễn phí 1 lần." % FREE_HOURS
    else:
        _btn.text = "Quay · %d 💎" % GEM_COST
        _btn.disabled = gems < GEM_COST
        _info.text = "Lượt miễn phí sau %s · đang có %d 💎" % [fmt(left), gems]


static func fmt(sec: int) -> String:
    var h := int(sec / 3600.0)
    var m := int((sec % 3600) / 60.0)
    if h > 0:
        return "%dgiờ %dph" % [h, m]
    return "%dph %ds" % [m, sec % 60]


func _spin() -> void:
    if _spinning or _game == null:
        return
    var paid := free_in() > 0
    if paid and int(_game.get("gems")) < GEM_COST:
        return
    var total := 0
    for s in SEGMENTS:
        total += int(s["w"])
    var r := _rng.randi_range(1, total)
    var idx := 0
    for i in SEGMENTS.size():
        r -= int(SEGMENTS[i]["w"])
        if r <= 0:
            idx = i
            break
    _spinning = true
    _btn.disabled = true
    var seg := TAU / SEGMENTS.size()
    # ô idx nằm ở góc idx*seg (tính từ đỉnh, theo chiều kim đồng hồ) -> quay để nó lên đỉnh
    var target := _wheel.angle - fposmod(_wheel.angle, TAU) + TAU * 5 + (TAU - (idx + 0.5) * seg)
    var tw := create_tween()
    tw.tween_property(_wheel, "angle", target, 3.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
    tw.tween_callback(func() -> void:
        _spinning = false
        var s: Dictionary = SEGMENTS[idx]
        _game.call("spin_result", String(s["k"]), int(s["n"]), paid)
        _info.text = Vai.t("Mẹ trúng %s!") % String(s["t"])
        _btn.disabled = false
        get_tree().create_timer(1.6).timeout.connect(_update))


class WheelDraw extends Control:
    var segments: Array = []
    var angle := 0.0:
        set(v):
            angle = v
            queue_redraw()

    func _draw() -> void:
        var c := Vector2(size.x / 2.0, size.y / 2.0 + 10)
        var r := minf(size.x, size.y - 20) / 2.0 - 6
        draw_circle(c, r + 8, Color("#b8501e"))
        var n := segments.size()
        var seg := TAU / n
        var f := ThemeDB.fallback_font
        for i in n:
            var a0 := angle + i * seg - PI / 2
            var pts := PackedVector2Array([c])
            for k in 13:
                var a := a0 + seg * k / 12.0
                pts.append(c + Vector2(cos(a), sin(a)) * r)
            draw_colored_polygon(pts, segments[i]["c"])
            var am := a0 + seg / 2
            var tp := c + Vector2(cos(am), sin(am)) * r * 0.66
            draw_set_transform(tp, am + PI / 2, Vector2.ONE)
            var t: String = segments[i]["t"]
            var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
            draw_string(f, Vector2(-w / 2, 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#3b2a14"))
            draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
        for i in n:
            var a := angle + i * seg - PI / 2
            draw_line(c, c + Vector2(cos(a), sin(a)) * r, Color(1, 1, 1, 0.8), 2)
        for i in 16:
            var a := TAU * i / 16.0
            draw_circle(c + Vector2(cos(a), sin(a)) * (r + 4), 3.5, Color("#fff4b0"))
        draw_circle(c, 22, Color("#fff4dc"))
        draw_circle(c, 16, Color("#f5a524"))
        var top := c + Vector2(0, -r - 2)
        draw_colored_polygon(PackedVector2Array([top + Vector2(-14, -16), top + Vector2(14, -16), top + Vector2(0, 12)]), Color("#e8302a"))
