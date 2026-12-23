extends CanvasLayer
## Màn "Cấp độ mới" + "Phần thưởng" (kiểu game gốc, acc2 21/12/2026 — hình tự vẽ bằng code).
## 1) Băng ca-rô xanh + mũ đầu bếp vàng có số cấp, nhành nguyệt quế, xẻng + muỗng, tia sáng. "Nhấp để tiếp tục".
## 2) Ruy băng "Phần thưởng" + các món quà phát sáng (xN). Nhấp -> phát rewards_claimed(rewards) rồi mở cái kế tiếp.
## Thay giao diện của chest_reward.gd; dùng chung bảng thưởng chest_reward.rewards_for(level).
## Lưu: get_state()/set_state() giống chest (mảng số cấp đang chờ) -> main lưu vào "chests".

signal rewards_claimed(rewards: Dictionary)

const Chest := preload("res://chest_reward.gd")

var _queue: Array = []
var _level := 0
var _stage := 0          # 0 ẩn, 1 cấp mới, 2 phần thưởng
var _rewards := {}
var _title_override := ""
var _art: LevelArt
var _icons: Callable     # (kind, tier) -> Texture2D


func _init() -> void:
    layer = 50
    _art = LevelArt.new()
    _art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _art.visible = false
    _art.gui_input.connect(_on_input)
    add_child(_art)


func setup(icon_fn: Callable) -> void:
    _icons = icon_fn


## Thêm 1 lần lên cấp (hoặc quà xây xong khu nếu title != "").
func open(level: int, title: String = "") -> void:
    _queue.append([level, title])   # vào hàng chờ NGAY (có trong bản lưu), chỉ màn hình hiện trễ
    if _stage == 0:
        # 23/12: chờ khách cảm ơn xong rồi mới che màn
        get_tree().create_timer(0.9).timeout.connect(func() -> void:
            if _stage == 0 and not _queue.is_empty():
                _next())


func is_open() -> bool:
    return _stage != 0


func get_state() -> Array:
    var out: Array = []
    if _stage != 0:
        out.append(_level)
    for q in _queue:
        out.append(int(q[0]))
    return out


func set_state(state: Variant) -> void:
    if not (state is Array):
        return
    for v in state:
        if int(v) >= 2 and int(v) <= 999:
            open(int(v))


func _next() -> void:
    if _queue.is_empty():
        _stage = 0
        _art.visible = false
        return
    var q: Array = _queue.pop_front()
    _level = int(q[0])
    _title_override = String(q[1])
    _rewards = Chest.rewards_for(_level)
    _stage = 1
    _art.mode = 1
    _art.level = _level
    _art.title = "Cấp độ mới" if _title_override == "" else _title_override
    _art.items = []
    _art.visible = true
    _art.t0 = Time.get_ticks_msec()
    _art.queue_redraw()


func _on_input(e: InputEvent) -> void:
    var pressed: bool = (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed)
    if not pressed or Time.get_ticks_msec() - _art.t0 < 450:
        return
    if _stage == 1:
        _stage = 2
        _art.mode = 2
        _art.t0 = Time.get_ticks_msec()
        var items: Array = []
        for it in _rewards.get("items", []):
            items.append({"tex": _icons.call(int(it["kind"]), int(it["tier"])) if _icons.is_valid() else null, "txt": "x1"})
        if int(_rewards.get("energy", 0)) > 0:
            items.append({"tex": null, "sym": "energy", "txt": "x%d" % int(_rewards["energy"])})
        if int(_rewards.get("coins", 0)) > 0:
            items.append({"tex": null, "sym": "coin", "txt": "x%d" % int(_rewards["coins"])})
        _art.items = items
        _art.queue_redraw()
    elif _stage == 2:
        var r := _rewards
        _stage = 0
        rewards_claimed.emit(r)
        _next()


func _process(_d: float) -> void:
    if _art.visible:
        _art.queue_redraw()


# ================================================================== tranh vẽ

class LevelArt extends Control:
    var mode := 1
    var level := 2
    var title := "Cấp độ mới"
    var items: Array = []
    var t0 := 0

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_STOP

    func _txt(p: Vector2, t: String, fs: int, col: Color, outline: Color, ow: int = 8) -> void:
        var f := ThemeDB.fallback_font
        var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        var pos := p - Vector2(w / 2.0, -fs * 0.35)
        draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ow, outline)
        draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

    func _glow(c: Vector2, r: float, tsec: float) -> void:
        for k in 6:
            var rr := r * (1.0 - k * 0.14)
            draw_circle(c, rr, Color(1.0, 0.78, 0.25, 0.06 + k * 0.025))
        for i in 14:
            var a := tsec * 0.35 + TAU * i / 14.0
            var p1 := c + Vector2(cos(a - 0.07), sin(a - 0.07)) * r * 1.25
            var p2 := c + Vector2(cos(a + 0.07), sin(a + 0.07)) * r * 1.25
            draw_colored_polygon(PackedVector2Array([c, p1, p2]), Color(1, 0.85, 0.4, 0.10))

    ## Mũ đầu bếp vàng viền xanh, số đỏ.
    func _hat(c: Vector2, s: float) -> void:
        var blue := Color("#2ea7e0")
        var gold := Color("#ffd23f")
        var gold2 := Color("#f2b01e")
        for pass_i in 2:
            var grow := 10.0 * s if pass_i == 0 else 0.0
            var col := blue if pass_i == 0 else gold
            draw_circle(c + Vector2(-55, -20) * s, 42 * s + grow, col)
            draw_circle(c + Vector2(55, -20) * s, 42 * s + grow, col)
            draw_circle(c + Vector2(0, -48) * s, 52 * s + grow, col)
            draw_rect(Rect2(c + Vector2(-62 * s - grow, -20 * s), Vector2(124 * s + grow * 2, 92 * s + grow)), col)
            draw_rect(Rect2(c + Vector2(-58 * s - grow, 40 * s), Vector2(116 * s + grow * 2, 34 * s + grow)), col)
        draw_rect(Rect2(c + Vector2(-58 * s, 44 * s), Vector2(116 * s, 26 * s)), gold2)
        draw_circle(c + Vector2(-30, -62) * s, 14 * s, Color(1, 1, 1, 0.35))
        _txt(c + Vector2(0, 4 * s), str(level), int(78 * s), Color("#d8343a"), Color("#fff1b0"), 4)

    func _laurel(c: Vector2, s: float, side: float) -> void:
        var col := Color("#f6b81c")
        var col2 := Color("#ffd75a")
        for i in 7:
            var a := PI * (0.55 + i * 0.1)
            var p := c + Vector2(cos(a) * side * -1, sin(a)) * 125 * s
            p.x = c.x + side * (120 * s) * sin(PI * (0.08 + i * 0.12))
            p.y = c.y + 90 * s - i * 30 * s
            draw_set_transform(p, side * (-0.6 + i * 0.12), Vector2(1, 0.45))
            draw_circle(Vector2.ZERO, 18 * s, col if i % 2 == 0 else col2)
            draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
        draw_arc(c + Vector2(side * 20 * s, 0), 120 * s, PI * 0.5 - side * 0.0, PI * 0.5 + side * 0.9, 16, col, 5 * s)

    func _spatula(p: Vector2, s: float, ang: float) -> void:
        draw_set_transform(p, ang, Vector2(s, s))
        draw_rect(Rect2(-9, 10, 18, 70), Color("#f2b01e"))
        draw_rect(Rect2(-5, -10, 10, 24), Color("#b9c6d6"))
        draw_rect(Rect2(-26, -70, 52, 62), Color("#dfe8f3"))
        for k in 3:
            draw_rect(Rect2(-17 + k * 13, -60, 7, 38), Color("#7d9ab8"))
        draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

    func _spoon(p: Vector2, s: float, ang: float) -> void:
        draw_set_transform(p, ang, Vector2(s, s))
        draw_rect(Rect2(-9, 10, 18, 70), Color("#f2b01e"))
        draw_rect(Rect2(-5, -12, 10, 26), Color("#b9c6d6"))
        draw_set_transform(p + Vector2(0, -40 * s).rotated(ang), ang, Vector2(s * 0.75, s))
        draw_circle(Vector2.ZERO, 34, Color("#dfe8f3"))
        draw_circle(Vector2(-6, -6), 18, Color("#f6fbff"))
        draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

    func _bolt(c: Vector2, s: float) -> void:
        var pts := PackedVector2Array([Vector2(10, -40), Vector2(-22, 6), Vector2(-2, 6), Vector2(-12, 40), Vector2(24, -8), Vector2(4, -8), Vector2(14, -40)])
        for i in pts.size():
            pts[i] = c + pts[i] * s
        draw_colored_polygon(pts, Color("#2ea7e0"))
        draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#1b6fa8"), 3)

    func _coin(c: Vector2, s: float) -> void:
        draw_circle(c, 34 * s, Color("#e8a317"))
        draw_circle(c, 28 * s, Color("#ffd23f"))
        draw_circle(c + Vector2(-8, -8) * s, 8 * s, Color(1, 1, 1, 0.5))

    func _draw() -> void:
        var w := size.x
        var h := size.y
        var tsec := (Time.get_ticks_msec() - t0) / 1000.0
        var pop := clampf(tsec / 0.35, 0.0, 1.0)
        var sc := minf(w / 480.0, h / 900.0) * (0.6 + 0.4 * pop)
        draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.03, 0.0, 0.72))
        var c := Vector2(w / 2.0, h * 0.42)
        if mode == 1:
            _glow(c, 230 * sc, tsec)
            # băng ca-rô xanh ngang
            var bh := 150.0 * sc
            draw_rect(Rect2(0, c.y - bh / 2, w, bh), Color("#3fb4ef"))
            var cell := 22.0 * sc
            var nx := int(w / cell) + 1
            var ny := int(bh / cell) + 1
            for i in nx:
                for j in ny:
                    if (i + j) % 2 == 0:
                        draw_rect(Rect2(i * cell, c.y - bh / 2 + j * cell, cell, minf(cell, c.y + bh / 2 - (c.y - bh / 2 + j * cell))), Color(1, 1, 1, 0.12))
            draw_rect(Rect2(0, c.y - bh / 2 - 6 * sc, w, 6 * sc), Color("#ffd23f"))
            draw_rect(Rect2(0, c.y + bh / 2, w, 6 * sc), Color("#ffd23f"))
            _laurel(c, sc, -1.0)
            _laurel(c, sc, 1.0)
            _spatula(c + Vector2(-150, 70) * sc, sc, -0.5)
            _spoon(c + Vector2(150, 70) * sc, sc, 0.5)
            _hat(c + Vector2(0, 10 * sc), sc * 1.1)
            _txt(Vector2(w / 2.0, c.y - 250 * sc), title, int(56 * sc), Color("#ffd23f"), Color("#7a3a05"), 10)
        else:
            var top := Vector2(w / 2.0, h * 0.24)
            _glow(top, 160 * sc, tsec)
            _laurel(top, sc * 0.8, -1.0)
            _laurel(top, sc * 0.8, 1.0)
            _spatula(top + Vector2(-110, 60) * sc, sc * 0.8, -0.6)
            _spoon(top + Vector2(110, 60) * sc, sc * 0.8, 0.6)
            _hat(top, sc * 0.9)
            # ruy băng "Phần thưởng"
            var ry := top.y + 120 * sc
            var rw := 380.0 * sc
            draw_colored_polygon(PackedVector2Array([Vector2(w / 2 - rw / 2 - 40 * sc, ry - 10 * sc), Vector2(w / 2 - rw / 2, ry - 10 * sc), Vector2(w / 2 - rw / 2, ry + 50 * sc), Vector2(w / 2 - rw / 2 - 40 * sc, ry + 50 * sc), Vector2(w / 2 - rw / 2 - 20 * sc, ry + 20 * sc)]), Color("#1d8cc4"))
            draw_colored_polygon(PackedVector2Array([Vector2(w / 2 + rw / 2 + 40 * sc, ry - 10 * sc), Vector2(w / 2 + rw / 2, ry - 10 * sc), Vector2(w / 2 + rw / 2, ry + 50 * sc), Vector2(w / 2 + rw / 2 + 40 * sc, ry + 50 * sc), Vector2(w / 2 + rw / 2 + 20 * sc, ry + 20 * sc)]), Color("#1d8cc4"))
            draw_rect(Rect2(w / 2 - rw / 2, ry - 25 * sc, rw, 70 * sc), Color("#3fc0f5"))
            draw_rect(Rect2(w / 2 - rw / 2, ry - 25 * sc, rw, 10 * sc), Color(1, 1, 1, 0.25))
            _txt(Vector2(w / 2.0, ry + 8 * sc), "Phần thưởng", int(40 * sc), Color("#ffe066"), Color("#8a4a05"), 8)
            # các món quà
            var n := items.size()
            var gap := minf(130.0 * sc, (w - 40) / maxf(1.0, n))
            var y := h * 0.55
            for i in n:
                var it: Dictionary = items[i]
                var p := Vector2(w / 2.0 + (i - (n - 1) / 2.0) * gap, y)
                var appear := clampf((tsec - 0.15 * i) / 0.3, 0.0, 1.0)
                if appear <= 0.0:
                    continue
                draw_circle(p, 56 * sc * appear, Color(1, 0.8, 0.3, 0.22))
                draw_circle(p, 40 * sc * appear, Color(1, 0.85, 0.4, 0.25))
                var tex: Texture2D = it.get("tex")
                if tex != null:
                    var sz := 84.0 * sc * appear
                    draw_texture_rect(tex, Rect2(p - Vector2(sz, sz) / 2, Vector2(sz, sz)), false)
                elif it.get("sym", "") == "energy":
                    _bolt(p, sc * 1.1 * appear)
                else:
                    _coin(p, sc * appear)
                _txt(p + Vector2(0, 68 * sc), String(it["txt"]), int(34 * sc), Color("#fff6c0"), Color("#7a3a05"), 8)
        if tsec > 0.5:
            var a := 0.65 + 0.35 * sin(tsec * 4.0)
            _txt(Vector2(w / 2.0, h * 0.86), "Nhấp để tiếp tục", int(30 * minf(w / 480.0, h / 900.0)), Color(1, 1, 1, a), Color(0.6, 0.2, 0.0, a), 8)
