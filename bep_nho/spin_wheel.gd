extends CanvasLayer
## Vòng quay may mắn (acc2 21/12/2026). 23/12 acc2tabA: hình 3D tự dựng bằng Blender (vong_quay_3d/vong.py),
## quay theo đà thật (ma sát đều), kim gõ từng chốt, tiếng gõ cắt từ bản thu vòng quay thật (assets/sfx/quay_*).
## LƯU Ý: số và hình thưởng nằm sẵn trong assets/quay/quay_mat.webp. Đổi SEGMENTS thì phải dựng lại hình đó.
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
var _cho := false   # vừa quay xong: giữ dòng "trúng ..." một lát
var _trung := 0
var _paid := false
var _loa: Array[AudioStreamPlayer] = []
var _loa_ke := 0
var _go: Array[AudioStream] = [
    preload("res://assets/sfx/quay_go_0.wav"), preload("res://assets/sfx/quay_go_1.wav"),
    preload("res://assets/sfx/quay_go_2.wav"), preload("res://assets/sfx/quay_go_3.wav"),
    preload("res://assets/sfx/quay_go_4.wav"), preload("res://assets/sfx/quay_go_5.wav"),
    preload("res://assets/sfx/quay_go_6.wav"), preload("res://assets/sfx/quay_go_7.wav")]
var _mung: AudioStream = preload("res://assets/sfx/quay_trung.ogg")
var _rng := RandomNumberGenerator.new()


func _init() -> void:
    layer = 22
    _rng.randomize()


func setup(game: Node) -> void:
    _game = game
    for i in 8:
        var a := AudioStreamPlayer.new()
        add_child(a)
        _loa.append(a)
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
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    var head := Label.new()
    head.text = "Vòng quay may mắn"
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_theme_font_size_override("font_size", 24)
    head.add_theme_color_override("font_color", Color("#b8501e"))
    box.add_child(head)
    _wheel = WheelDraw.new()
    _wheel.custom_minimum_size = Vector2(390, 432)
    _wheel.so_o = SEGMENTS.size()
    _wheel.go.connect(_tieng_go)
    _wheel.dung.connect(_dung)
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
    if _root != null and _root.visible and not _spinning and not _cho:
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
    _info.text = "Đang quay..."
    _trung = idx
    _paid = paid
    # dừng ở chỗ ngẫu nhiên trong ô idx, luôn nằm giữa 2 chốt (kim không gác lên chốt)
    _wheel.quay(idx, (_rng.randi_range(0, 2) + _rng.randf_range(0.24, 0.66)) / 3.0)


func _dung() -> void:
    var s: Dictionary = SEGMENTS[_trung]
    _game.call("spin_result", String(s["k"]), int(s["n"]), _paid)
    _spinning = false
    _phat(_mung, 0.0, 1.0)
    _info.text = Vai.t("Mẹ trúng %s!") % String(s["t"])
    _cho = true
    get_tree().create_timer(1.6).timeout.connect(func() -> void: _cho = false)


## toc: 0 = sắp dừng, 1 = nhanh nhất
func _tieng_go(toc: float) -> void:
    _phat(_go[_rng.randi() % _go.size()], lerpf(-3.0, -9.0, toc), _rng.randf_range(0.95, 1.06))
    if toc < 0.35 and _game != null:
        var s = _game.get("sfx")
        if s != null and s.haptics and OS.has_feature("mobile"):
            Input.vibrate_handheld(12)


func _phat(st: AudioStream, db: float, cao: float) -> void:
    var s = _game.get("sfx") if _game != null else null
    if s != null and not s.enabled:
        return
    var a := _loa[_loa_ke]
    _loa_ke = (_loa_ke + 1) % _loa.size()
    a.stream = st
    a.volume_db = db
    a.pitch_scale = cao
    a.play()


class WheelDraw extends Control:
    signal go(toc: float)   # kim vừa bật qua 1 chốt
    signal dung             # vòng đã đứng hẳn
    const MAT := preload("res://assets/quay/quay_mat.webp")
    const KHUNG := preload("res://assets/quay/quay_khung.webp")
    const CHOT := preload("res://assets/quay/quay_chot.webp")
    const KIM := preload("res://assets/quay/quay_kim.webp")
    const DEN := preload("res://assets/quay/quay_den.webp")
    const SO_CHOT := 24
    const BUOC := TAU / SO_CHOT
    const R_CHOT := 0.958        # các số R_ tính theo bán kính mặt vòng = 1
    const R_DEN := 1.112
    const TRUC_KIM := 1.27
    const CHAM := 0.048 / R_CHOT  # góc bắt đầu chạm chốt
    const NHA := 0.070 / R_CHOT   # góc kim bật khỏi chốt
    const LAY_DA := 0.3           # giây tăng tốc lúc đầu
    var so_o := 8
    var angle := 0.0
    var _quay := false
    var _t := 0.0
    var _tong := 1.0
    var _a0 := 0.0
    var _duong := 0.0
    var _v := 0.0        # tốc độ góc hiện tại
    var _vmax := 1.0
    var _kim := 0.0      # kim lệch (radian)
    var _dem := 0        # số chốt đã qua kim
    var _den_t := 0.0
    var _den_pha := -1
    var _mung_t := -1.0  # giây kể từ lúc trúng
    var _o_trung := -1
    var _giay: Array = []


    func _ready() -> void:
        texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


    func quay(o: int, cho: float) -> void:
        _a0 = fposmod(angle, TAU)
        angle = _a0
        _duong = fposmod(-(o + cho) * TAU / so_o - _a0, TAU) + TAU * 3
        # ma sát như nhau mỗi lượt: đi xa hơn thì lâu hơn (như vòng quay thật đo được: ~5 giây)
        _tong = 5.4 * sqrt(_duong / (TAU * 3.5))
        _vmax = 2.0 * _duong / _tong
        _t = 0.0
        _dem = floori((angle - NHA) / BUOC)
        _o_trung = o
        _mung_t = -1.0
        _quay = true


    func _process(d: float) -> void:
        if not is_visible_in_tree():
            return
        var ve := _quay
        if _quay:
            _t += d
            if _t >= _tong:
                angle = fposmod(_a0 + _duong, TAU)
                _quay = false
                _v = 0.0
                _mung_t = 0.0
                _tao_giay()
                dung.emit()
            else:
                if _t < LAY_DA:
                    _v = _vmax * _t / LAY_DA
                    angle = _a0 + 0.5 * _v * _t
                else:
                    _v = _vmax * (_tong - _t) / (_tong - LAY_DA)
                    angle = _a0 + _duong - 0.5 * _v * (_tong - _t)
                var k := floori((angle - NHA) / BUOC)
                if k > _dem:
                    _dem = k
                    go.emit(clampf(_v / _vmax, 0.0, 1.0))
        # kim: chốt đẩy lệch dần, qua khỏi thì bật về
        var x := wrapf(angle, -BUOC / 2, BUOC / 2)
        var day := 0.0
        if x > -CHAM and x < NHA:
            day = (x + CHAM) * R_CHOT / (TRUC_KIM - R_CHOT)
        var cu := _kim
        _kim = maxf(day, _kim * exp(-d * 28.0))
        if _kim < 0.002:
            _kim = 0.0
        ve = ve or cu != _kim
        if _mung_t >= 0.0:
            _mung_t += d
            ve = true
            if _mung_t > 3.0:
                _mung_t = -1.0
                _giay.clear()
            for g in _giay:
                g.v.y += 620.0 * d
                g.v *= 1.0 - 0.9 * d
                g.p += g.v * d
                g.a += g.q * d
        _den_t += d
        var pha := int(_den_t / (0.14 if _mung_t >= 0.0 else (0.09 if _quay else 0.6)))
        if pha != _den_pha:
            _den_pha = pha
            ve = true
        if ve:
            queue_redraw()


    func _tao_giay() -> void:
        _giay.clear()
        var mau := [Color("#ffd23f"), Color("#ff5a5f"), Color("#4fc3f7"), Color("#7ed957"), Color("#c58bff"), Color.WHITE]
        for i in 46:
            var a := randf_range(-PI * 0.92, -PI * 0.08)
            _giay.append({"p": Vector2.ZERO, "v": Vector2(cos(a), sin(a)) * randf_range(240, 560), "a": randf() * TAU,
                "q": randf_range(-9, 9), "c": mau[i % mau.size()], "s": Vector2(randf_range(5, 9), randf_range(8, 13))})


    func _draw() -> void:
        var u := size.x / 2.5                       # 1 đơn vị = bán kính mặt vòng
        var c := Vector2(size.x / 2.0, 1.36 * u)
        var hop := Rect2(-Vector2(u, u), Vector2(2 * u, 2 * u))
        draw_set_transform(c, angle)
        draw_texture_rect(MAT, hop, false)
        if _quay and _v > 2.5:                      # nhoè theo chiều quay khi nhanh
            for i in 3:
                draw_set_transform(c, angle - _v * 0.0045 * (i + 1))
                draw_texture_rect(MAT, hop, false, Color(1, 1, 1, 0.42 - 0.1 * i))
        if _mung_t >= 0.0 and _o_trung >= 0:        # ô trúng sáng nhấp nháy
            var seg := TAU / so_o
            var pts := PackedVector2Array([Vector2.ZERO])
            for k in 13:
                var a := (_o_trung + k / 12.0) * seg - PI / 2
                pts.append(Vector2(cos(a), sin(a)) * u * 0.9)
            draw_set_transform(c, angle)
            draw_colored_polygon(pts, Color(1, 1, 0.8, 0.34 * (0.5 - 0.5 * cos(_mung_t * 11.0)) * clampf(3.0 - _mung_t, 0, 1)))
        draw_set_transform(c)
        draw_texture_rect(KHUNG, Rect2(-Vector2(1.45, 1.45) * u, Vector2(2.9, 2.9) * u), false)
        var rc := 0.12 * u
        for i in SO_CHOT:
            var a := angle + i * BUOC
            draw_texture_rect(CHOT, Rect2(Vector2(sin(a), -cos(a)) * R_CHOT * u - Vector2(rc, rc), Vector2(rc, rc) * 2), false)
        var rd := 0.155 * u
        for i in SO_CHOT:
            var sang := (i + _den_pha) % 2 == 0
            if _quay:
                sang = (i + _den_pha) % 4 < 2       # đèn chạy vòng
            if sang:
                var a := (i + 0.5) * BUOC
                draw_texture_rect(DEN, Rect2(Vector2(cos(a), sin(a)) * R_DEN * u - Vector2(rd, rd), Vector2(rd, rd) * 2), false)
        draw_set_transform(c + Vector2(0, -TRUC_KIM * u), -_kim)
        draw_texture_rect(KIM, Rect2(Vector2(-0.42, -0.32) * u, Vector2(0.84, 0.84) * u), false)
        var mo := clampf(3.0 - _mung_t, 0, 1)
        for g in _giay:
            draw_set_transform(c + g.p, g.a, Vector2(1, cos(g.a * 1.7)))
            draw_rect(Rect2(-g.s / 2, g.s), Color(g.c, mo))
        draw_set_transform(Vector2.ZERO)
