extends Control
## Khay nút trượt ở mép màn nhà hàng (acc2 22/12/2026, chủ yêu cầu: ẩn như thanh tác vụ).
## Lúc nghỉ chỉ ló tay kéo hình tam giác. Bấm tay kéo hoặc vuốt ngang từ mép -> khay trượt ra; bấm lại, vuốt về,
## chạm chỗ khác hoặc chọn 1 mục -> thu vào. Mục nào có gì mới: chấm đỏ trên hình, và khi khay đang ẩn thì tay kéo chớp chấm đỏ.

const RONG := 86.0
const TAY := 34.0       # bề ngang tay kéo
const TAY_CAO := 88.0
const HANG := 80.0      # cao 1 mục
const DEM := 10.0
const DAY := 100.0      # cách đáy màn (chừa nút Nhiệm vụ / Nấu ăn)
const VUOT := 22.0      # kéo ngang từng này là tính vuốt
const NEN := Color("#1d4a47")
const VANG := Color("#f0c04e")

var trai := true
var mo := false
var _hop: Control        # phần trượt: tay kéo + khay
var _tay: Tay
var _dai: Control        # dải mép để vuốt ra khi khay đang ẩn
var _cham := {}          # id -> Cham
var _cham_tay: Cham
var _cao := 0.0
var _k := 0.0            # 0 ẩn .. 1 hiện hết
var _bam := Vector2.INF
var _vua_vuot := false


## muc = [[id, ảnh, tên, việc khi bấm (Callable)], ...] từ trên xuống.
func setup(ben_trai: bool, muc: Array) -> void:
    trai = ben_trai
    _cao = muc.size() * HANG + DEM * 2.0
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _dai = Control.new()
    _dai.gui_input.connect(_vuot)
    add_child(_dai)
    _hop = Control.new()
    _hop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_hop)
    _tay = Tay.new()
    _tay.khay = self
    _tay.gui_input.connect(_vuot)
    _tay.pressed.connect(func() -> void:
        if not _vua_vuot:
            dat(not mo))
    _hop.add_child(_tay)
    var p := Panel.new()
    var s := StyleBoxFlat.new()
    s.bg_color = Color(NEN, 0.94)
    s.border_color = VANG
    s.set_border_width_all(3)
    s.set_corner_radius_all(22)
    s.shadow_color = Color(0, 0, 0, 0.35)
    s.shadow_size = 7
    s.shadow_offset = Vector2(0, 4)
    p.add_theme_stylebox_override("panel", s)
    p.size = Vector2(RONG, _cao)
    p.position.x = 0.0 if trai else TAY
    p.gui_input.connect(_vuot)
    _hop.add_child(p)
    var bong := Panel.new()   # ánh sáng nửa trên cho khay có khối
    var bs := StyleBoxFlat.new()
    bs.bg_color = Color(1, 1, 1, 0.08)
    bs.set_corner_radius_all(18)
    bong.add_theme_stylebox_override("panel", bs)
    bong.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bong.position = Vector2(6, 6)
    bong.size = Vector2(RONG - 12, _cao * 0.42)
    p.add_child(bong)
    for i in muc.size():
        p.add_child(_nut(muc[i], i))
    _cham_tay = Cham.new()
    _cham_tay.position = Vector2(RONG + TAY - 8.0 if trai else 8.0, _cao * 0.5 - TAY_CAO * 0.5 + 6.0)
    _cham_tay.visible = false
    _hop.add_child(_cham_tay)
    resized.connect(_xep)
    _xep()


func _nut(m: Array, i: int) -> Button:
    var b := Button.new()
    b.flat = true
    b.focus_mode = Control.FOCUS_NONE
    b.position = Vector2(3, DEM + i * HANG)
    b.size = Vector2(RONG - 6, HANG)
    for st in ["normal", "hover", "pressed", "focus"]:
        b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
    var t := TextureRect.new()
    t.texture = m[1]
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    t.mouse_filter = Control.MOUSE_FILTER_IGNORE
    t.position = Vector2(11, 2)
    t.size = Vector2(58, 56)
    t.pivot_offset = t.size * 0.5
    b.add_child(t)
    var l := Label.new()
    l.text = String(m[2])
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", 14)
    l.add_theme_color_override("font_color", Color("#fff4d8"))
    l.add_theme_color_override("font_outline_color", Color("#0f2b29"))
    l.add_theme_constant_override("outline_size", 5)
    l.position = Vector2(0, 56)
    l.size = Vector2(RONG - 6, 20)
    b.add_child(l)
    var c := Cham.new()
    c.position = Vector2(66, 10)
    c.visible = false
    b.add_child(c)
    _cham[String(m[0])] = c
    b.button_down.connect(func() -> void: t.scale = Vector2(0.88, 0.88))
    b.button_up.connect(func() -> void: t.scale = Vector2.ONE)
    b.gui_input.connect(_vuot)
    var viec: Callable = m[3]
    b.pressed.connect(func() -> void:
        if _vua_vuot or not mo:
            return
        dat(false)
        viec.call())
    return b


func dat(hien: bool) -> void:
    mo = hien
    _cap_nhat_cham()


func co_muc(id: String) -> bool:
    return _cham.has(id)


func dat_cham(id: String, on: bool) -> void:
    if _cham.has(id):
        (_cham[id] as Cham).visible = on
        _cap_nhat_cham()


func _cap_nhat_cham() -> void:
    var co := false
    for id in _cham:
        co = co or (_cham[id] as Cham).visible
    _cham_tay.visible = co and not mo   # mở ra thì đã thấy chấm trên từng mục
    _dai.mouse_filter = Control.MOUSE_FILTER_IGNORE if mo else Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
    var dich := 1.0 if mo else 0.0
    if _k != dich:
        _k = move_toward(_k, dich, minf(delta, 0.05) / 0.22)
        _xep()
        _tay.queue_redraw()


func _xep() -> void:
    var e := _k * _k * (3.0 - 2.0 * _k)
    var lo := (RONG + 8.0) * e   # khay cách mép 8 điểm khi hiện hết
    var y := size.y - DAY - _cao
    _hop.size = Vector2(RONG + TAY, _cao)
    _hop.position = Vector2(lo - RONG if trai else size.x - lo - TAY, y)
    _tay.size = Vector2(TAY, TAY_CAO)
    _tay.position = Vector2(RONG if trai else 0.0, (_cao - TAY_CAO) * 0.5)
    _dai.size = Vector2(TAY + 6.0, _cao)
    _dai.position = Vector2(0.0 if trai else size.x - TAY - 6.0, y)


## Vuốt ngang: ra xa mép = mở, về mép = thu. Kéo dọc thì bỏ qua.
func _vuot(e: InputEvent) -> void:
    if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
        if e.pressed:
            _bam = e.global_position
            _vua_vuot = false
        else:
            _bam = Vector2.INF
    elif e is InputEventMouseMotion and _bam != Vector2.INF:
        var d: Vector2 = e.global_position - _bam
        if absf(d.x) >= VUOT and absf(d.x) > absf(d.y) * 1.3:
            _bam = Vector2.INF
            _vua_vuot = true   # nhả tay ngay trên nút thì không tính là bấm
            dat((d.x > 0.0) == trai)


## Tay kéo: miếng bo tròn viền vàng, tam giác vàng có khối, chỉ ra ngoài khi ẩn và chỉ vào khi hiện.
class Tay extends Button:
    var khay: Control

    func _init() -> void:
        flat = true
        focus_mode = Control.FOCUS_NONE
        for st in ["normal", "hover", "pressed", "focus"]:
            add_theme_stylebox_override(st, StyleBoxEmpty.new())
        button_down.connect(queue_redraw)
        button_up.connect(queue_redraw)

    func _draw() -> void:
        var tr: bool = khay.trai
        var s := StyleBoxFlat.new()
        s.bg_color = NEN.darkened(0.2) if button_pressed or is_pressed() else NEN
        s.border_color = VANG
        s.set_border_width_all(3)
        s.shadow_color = Color(0, 0, 0, 0.3)
        s.shadow_size = 5
        s.shadow_offset = Vector2(0, 3)
        if tr:
            s.border_width_left = 0
            s.corner_radius_top_right = 20
            s.corner_radius_bottom_right = 20
        else:
            s.border_width_right = 0
            s.corner_radius_top_left = 20
            s.corner_radius_bottom_left = 20
        draw_style_box(s, Rect2(Vector2.ZERO, size))
        var chi := 1.0 if tr != khay.mo else -1.0   # hướng mũi tên
        var c := size * 0.5
        for lop in [[Vector2(0, 2.5), Color("#8a5a12")], [Vector2.ZERO, VANG]]:
            var o: Vector2 = c + lop[0]
            draw_colored_polygon(PackedVector2Array([o + Vector2(-6.5 * chi, -13), o + Vector2(8.5 * chi, 0), o + Vector2(-6.5 * chi, 13)]), lop[1])
        draw_colored_polygon(PackedVector2Array([c + Vector2(-4.0 * chi, -8.5), c + Vector2(5.0 * chi, -0.5), c + Vector2(-4.0 * chi, -0.5)]), Color(1, 1, 1, 0.45))


## Chấm đỏ chớp nháy.
class Cham extends Control:
    var _t := 0.0

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _process(delta: float) -> void:
        if is_visible_in_tree():
            _t += delta
            queue_redraw()

    func _draw() -> void:
        var n := 0.5 + 0.5 * sin(_t * 6.0)
        var lan := fmod(_t, 1.05) / 1.05
        draw_circle(Vector2.ZERO, 8.0 + 11.0 * lan, Color(1, 0.2, 0.15, 0.5 * (1.0 - lan)))   # vòng lan ra
        draw_circle(Vector2.ZERO, 9.5, Color.WHITE)
        draw_circle(Vector2.ZERO, 7.5, Color("#c4161c").lerp(Color("#ff4b3e"), n))
        draw_circle(Vector2(-2.2, -2.6), 2.3, Color(1, 1, 1, 0.45 + 0.4 * n))
