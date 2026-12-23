extends CanvasLayer
## Thử thách tuần (acc2 22/12/2026, vợ chủ yêu cầu; hình + chữ tự làm).
## 7 thẻ Ngày 1..7 (thứ Hai -> Chủ nhật) mở dần theo ngày. Mỗi ngày: điểm danh + 3 việc; xong bấm "Nhận".
## Mỗi việc đã nhận = POINTS điểm tuần -> 5 mốc thưởng. Sang tuần mới (0h thứ Hai) làm mới hết.
## Việc chỉ tính tiến độ trong đúng ngày của nó; đã xong mà chưa nhận thì còn nhận được tới hết tuần.
##
## Gắn (main.gd):
##   quest = preload("res://weekly_quest.gd").new(); add_child(quest); quest.setup(self)
##   quest.set_state(state.get("quest"))            # null / dữ liệu hỏng đều được
##   quest.progress("merge")                        # merge, deliver, coin, spawn, level, build
##   quest.rewarded.connect(func(e, c, g): ...)     # cộng thưởng, tiếng, lưu; ĐỪNG gọi progress("coin") cho xu thưởng này
##   quest.changed.connect(...)                     # tiến độ / nhận đổi -> lưu, cập nhật chấm đỏ has_claimable()

signal rewarded(energy: int, coins: int, gems: int)
signal changed()

const INK := Color("#5a3a1a")
const TEAL := Color("#1f6a7a")
const GREEN := Color("#3fae3a")
const DAY_SEC := 86400
const DAYS := 7
const POINTS := 10

## Mỗi việc: [loại, số cần, chữ, năng lượng, xu, kim cương]. Mỗi ngày tổng 35 năng lượng.
## Thứ tự việc là vị trí trong bản lưu: muốn đổi thì đổi số/chữ, đừng đảo chỗ giữa tuần.
const TASKS := [
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["merge", 15, "Ghép món 15 lần", 10, 15, 0], ["deliver", 3, "Giao 3 đơn cho khách", 10, 20, 0], ["spawn", 25, "Chạm máy lấy 25 nguyên liệu", 10, 0, 1]],
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["merge", 20, "Ghép món 20 lần", 10, 15, 0], ["coin", 80, "Kiếm 80 xu", 10, 0, 1], ["deliver", 4, "Giao 4 đơn cho khách", 10, 20, 0]],
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["spawn", 35, "Chạm máy lấy 35 nguyên liệu", 10, 15, 0], ["deliver", 4, "Giao 4 đơn cho khách", 10, 20, 0], ["merge", 25, "Ghép món 25 lần", 10, 0, 1]],
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["coin", 100, "Kiếm 100 xu", 10, 0, 1], ["merge", 25, "Ghép món 25 lần", 10, 15, 0], ["deliver", 5, "Giao 5 đơn cho khách", 10, 20, 0]],
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["level", 1, "Lên 1 cấp bếp", 10, 0, 2], ["merge", 30, "Ghép món 30 lần", 10, 15, 0], ["spawn", 40, "Chạm máy lấy 40 nguyên liệu", 10, 15, 0]],
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["build", 1, "Xây xong 1 việc ở nhà hàng", 10, 0, 2], ["deliver", 6, "Giao 6 đơn cho khách", 10, 25, 0], ["coin", 120, "Kiếm 120 xu", 10, 15, 0]],
    [["login", 1, "Vào bếp điểm danh", 5, 10, 0], ["merge", 35, "Ghép món 35 lần", 10, 20, 0], ["deliver", 6, "Giao 6 đơn cho khách", 10, 25, 0], ["spawn", 50, "Chạm máy lấy 50 nguyên liệu", 10, 0, 2]],
]
## Mốc điểm tuần: [điểm cần, năng lượng, xu, kim cương]. Cả tuần có 280 điểm, mốc cuối 240 để lỡ 1 ngày vẫn kịp.
const MARKS := [[40, 10, 20, 0], [90, 15, 30, 1], [140, 15, 40, 2], [190, 20, 60, 3], [240, 25, 100, 5]]

## Giờ địa phương tính bằng giây; bài thử thay bằng hàm giả.
var clock: Callable = func() -> int:
    return int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60

var _game: Node
var _day := 0                # ngày xa nhất đã thấy (số ngày từ 1970) -> lùi đồng hồ không được làm lại
var _prog: Array = []        # [ngày][việc] tiến độ
var _claimed: Array = []     # [ngày][việc] 0/1
var _marks: Array = []       # [mốc] 0/1
var _sel := 0
var _root: Control
var _time_lbl: Label
var _points_lbl: Label
var _bar: ProgressBar
var _marks_row: HBoxContainer
var _days_row: HBoxContainer
var _list: VBoxContainer


func _init() -> void:
    layer = 22
    _clear()
    _day = _now_day()


func setup(game: Node) -> void:
    _game = game
    _build_ui()
    var t := Timer.new()   # qua 0h khi đang chơi, cập nhật đồng hồ
    t.wait_time = 10.0
    t.autostart = true
    t.timeout.connect(_on_tick)
    add_child(t)
    _roll()


# ------------------------------------------------------------------ gọi từ main.gd

func open() -> void:
    _roll()
    _sel = today()
    _root.visible = true
    _refresh()


func close() -> void:
    if _root != null:
        _root.visible = false


func is_open() -> bool:
    return _root != null and _root.visible


## Đã xây hết 8 khu thì không còn gì để xây: giao 1 đơn tính là xong việc "Xây" (1-c 23/12, trước đây việc này kẹt luôn).
func _het_viec_xay() -> bool:
    return _game != null and _game.get("town") != null and _game.town.all_done()


func progress(kind: String, amount: int = 1) -> void:
    var dirty := _roll_silent()
    if kind == "deliver" and amount > 0 and _het_viec_xay() and _advance("build", 1):
        dirty = true
    if amount > 0 and kind != "login" and _advance(kind, amount):
        dirty = true
    if dirty:
        _notify()


func has_claimable() -> bool:
    _roll()
    for d in DAYS:
        for i in TASKS[d].size():
            if can_claim(d, i):
                return true
    for m in MARKS.size():
        if can_claim_mark(m):
            return true
    return false


func get_state() -> Dictionary:
    return {"v": 1, "day": _day, "prog": _prog.duplicate(true), "claimed": _claimed.duplicate(true), "marks": _marks.duplicate()}


## null hoặc không phải Dictionary = bản lưu chưa có phần này -> giữ nguyên hiện tại (không cho nhận lại).
func set_state(v: Variant) -> void:
    if not (v is Dictionary):
        return
    var s: Dictionary = v
    var now := _now_day()
    _clear()
    _day = _int(s.get("day"), now)
    if _day <= 0 or _day > now + 3650:
        _day = now
        _roll()
        _refresh()
        return
    for d in DAYS:
        for i in TASKS[d].size():
            _prog[d][i] = clampi(_int(_at(_at(s.get("prog"), d), i), 0), 0, int(TASKS[d][i][1]))
            _claimed[d][i] = 1 if _int(_at(_at(s.get("claimed"), d), i), 0) == 1 else 0
    for m in MARKS.size():
        _marks[m] = 1 if _int(_at(s.get("marks"), m), 0) == 1 else 0
    _roll()
    _refresh()


# ------------------------------------------------------------------ luật

func today() -> int:
    return posmod(_day + 3, 7)   # 01/01/1970 là thứ Năm -> 0 = thứ Hai


func points() -> int:
    var n := 0
    for d in DAYS:
        for c in _claimed[d]:
            n += int(c) * POINTS
    return n


func can_claim(d: int, i: int) -> bool:
    return d <= today() and int(_claimed[d][i]) == 0 and int(_prog[d][i]) >= int(TASKS[d][i][1])


func can_claim_mark(m: int) -> bool:
    return int(_marks[m]) == 0 and points() >= int(MARKS[m][0])


func claim(d: int, i: int) -> bool:
    _roll()   # đang mở bảng mà sang tuần mới thì nút cũ không còn tác dụng
    if not can_claim(d, i):
        return false
    _claimed[d][i] = 1   # đánh dấu trước khi phát thưởng: bấm dồn không nhận 2 lần
    var t: Array = TASKS[d][i]
    _give(int(t[3]), int(t[4]), int(t[5]))
    return true


func claim_mark(m: int) -> bool:
    _roll()
    if not can_claim_mark(m):
        return false
    _marks[m] = 1
    var t: Array = MARKS[m]
    _give(int(t[1]), int(t[2]), int(t[3]))
    return true


func _give(e: int, c: int, g: int) -> void:
    rewarded.emit(e, c, g)
    _notify()


func _advance(kind: String, amount: int) -> bool:
    var d := today()
    var hit := false
    for i in TASKS[d].size():
        var need := int(TASKS[d][i][1])
        if String(TASKS[d][i][0]) == kind and int(_prog[d][i]) < need:
            _prog[d][i] = mini(need, int(_prog[d][i]) + mini(amount, need))
            hit = true
    return hit


func _now_day() -> int:
    return floori(float(int(clock.call())) / DAY_SEC)


func _week(day: int) -> int:
    return floori(float(day + 3) / 7.0)


## Sang ngày / tuần mới + điểm danh. Đồng hồ lùi thì đứng yên ở ngày xa nhất đã thấy.
func _roll_silent() -> bool:
    var now := _now_day()
    if now > _day:
        if _week(now) != _week(_day):
            _clear()
        _day = now
        _sel = today()
    return _advance("login", 1)


func _roll() -> void:
    if _roll_silent():
        _notify()


func _notify() -> void:
    _refresh()
    changed.emit()


func _on_tick() -> void:
    _roll()
    _refresh_time()


func _clear() -> void:
    _prog = []
    _claimed = []
    _marks = []
    for d in DAYS:
        var zero := []
        zero.resize(TASKS[d].size())
        zero.fill(0)
        _prog.append(zero)
        _claimed.append(zero.duplicate())
    _marks.resize(MARKS.size())
    _marks.fill(0)


static func _int(v: Variant, fallback: int) -> int:
    if v is int:
        return v
    if v is float and is_finite(v) and absf(v) < 1.0e15:
        return int(v)
    return fallback


static func _at(v: Variant, i: int) -> Variant:
    return v[i] if v is Array and i < (v as Array).size() else null


# ------------------------------------------------------------------ giao diện

func _build_ui() -> void:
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
    panel.custom_minimum_size = Vector2(440, 0)
    var sb := _box(Color("#fbf1dc"), 22, 14)
    sb.border_color = Color("#2a9aa0")
    sb.set_border_width_all(6)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    box.add_child(_label("Thử thách tuần", 24, TEAL))
    _time_lbl = _label("", 14, Color("#8a6a4a"))
    box.add_child(_time_lbl)
    _points_lbl = _label("", 16, INK)
    box.add_child(_points_lbl)
    _bar = ProgressBar.new()
    _bar.custom_minimum_size = Vector2(0, 14)
    _bar.max_value = int(MARKS[MARKS.size() - 1][0])
    _bar.show_percentage = false
    _bar.add_theme_stylebox_override("background", _box(Color("#ead9b8"), 7, 0))
    _bar.add_theme_stylebox_override("fill", _box(Color("#ffb347"), 7, 0))
    box.add_child(_bar)
    _marks_row = _row(box, 5)
    _days_row = _row(box, 4)
    _list = VBoxContainer.new()
    _list.add_theme_constant_override("separation", 6)
    box.add_child(_list)
    var b := _button("Đóng", 18, GREEN, Color.WHITE)
    b.custom_minimum_size = Vector2(0, 48)
    b.pressed.connect(close)
    box.add_child(b)


func _refresh() -> void:
    if not is_open():
        return
    _refresh_time()
    var p := points()
    _points_lbl.text = "Điểm tuần: %d / %d" % [p, int(_bar.max_value)]
    _bar.value = p
    _empty(_marks_row)
    for m in MARKS.size():
        _marks_row.add_child(_mark_button(m))
    _empty(_days_row)
    for d in DAYS:
        _days_row.add_child(_day_button(d))
    _empty(_list)
    for i in TASKS[_sel].size():
        _list.add_child(_task_row(_sel, i))


func _refresh_time() -> void:
    if not is_open():
        return
    var now := int(clock.call())
    if _now_day() < _day:
        _time_lbl.text = "Đồng hồ máy đang chậm hơn lần chơi trước"
        return
    var left := maxi(0, ((_week(_day) + 1) * 7 - 3) * DAY_SEC - now)
    var h := int(left / 3600.0)
    if h >= 24:
        _time_lbl.text = "Làm mới sau %d ngày %d giờ" % [int(h / 24.0), h % 24]
    else:
        _time_lbl.text = "Làm mới sau %d giờ %d phút" % [h, int((left % 3600) / 60.0)]


func _mark_button(m: int) -> Button:
    var t: Array = MARKS[m]
    var ready := can_claim_mark(m)
    var got := int(_marks[m]) == 1
    var txt := "Đã nhận" if got else ("Nhận" if ready else "%d điểm" % int(t[0]))
    var b := _button("%s\n%s" % [txt, _reward_text(int(t[1]), int(t[2]), int(t[3]), "\n")], 13,
            GREEN if ready else (Color("#d9f2cf") if got else Color("#fff7ea")), Color.WHITE if ready else INK)
    b.custom_minimum_size = Vector2(0, 84)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.disabled = not ready
    b.pressed.connect(claim_mark.bind(m))
    return b


func _day_button(d: int) -> Button:
    var locked := d > today()
    var bg := Color("#ffd98a") if d == _sel else (Color("#e6dcc8") if locked else Color("#fff7ea"))
    var b := _button("Ngày\n%d" % (d + 1), 14, bg, Color("#a89878") if locked else INK)
    b.custom_minimum_size = Vector2(0, 52)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.pressed.connect(func() -> void:
        _sel = d
        _refresh())
    for i in TASKS[d].size():
        if can_claim(d, i):   # chấm đỏ: ngày này còn thưởng chưa nhận
            var dot := Panel.new()
            dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
            dot.add_theme_stylebox_override("panel", _box(Color("#e53935"), 6, 0))
            dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
            dot.offset_left = -14
            dot.offset_top = 2
            dot.offset_right = -2
            dot.offset_bottom = 14
            b.add_child(dot)
            break
    return b


func _task_row(d: int, i: int) -> Control:
    var t: Array = TASKS[d][i]
    var got := int(_claimed[d][i]) == 1
    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", _box(Color("#d9f2cf") if got else Color("#fff7ea"), 12, 8))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    p.add_child(row)
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.add_theme_constant_override("separation", 0)
    row.add_child(col)
    var name_l := _label(("Giao 1 đơn mừng cả làng đã xây xong" if String(t[0]) == "build" and _het_viec_xay() else String(t[2])), 16, INK)
    name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(name_l)
    var sub := _label("%d/%d   Thưởng: %s" % [int(_prog[d][i]), int(t[1]), _reward_text(int(t[3]), int(t[4]), int(t[5]), "  ")], 13, Color("#8a6a4a"))
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    col.add_child(sub)
    if can_claim(d, i):
        var b := _button("Nhận", 16, GREEN, Color.WHITE)
        b.custom_minimum_size = Vector2(84, 48)
        b.pressed.connect(claim.bind(d, i))
        row.add_child(b)
    else:
        var st := "Đã nhận" if got else ("Chưa mở" if d > today() else ("Đã qua" if d < today() else "Đang làm"))
        var l := _label(st, 14, GREEN.darkened(0.2) if got else Color("#a89878"))
        l.custom_minimum_size = Vector2(84, 48)
        l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        row.add_child(l)
    return p


static func _reward_text(e: int, c: int, g: int, sep: String) -> String:
    var out := PackedStringArray()
    if e > 0: out.append("⚡%d" % e)
    if c > 0: out.append("%d xu" % c)
    if g > 0: out.append("💎%d" % g)
    return sep.join(out)


func _row(parent: Container, sep: int) -> HBoxContainer:
    var r := HBoxContainer.new()
    r.add_theme_constant_override("separation", sep)
    parent.add_child(r)
    return r


func _empty(c: Node) -> void:
    for n in c.get_children():
        c.remove_child(n)
        n.queue_free()


func _label(t: String, fs: int, color: Color) -> Label:
    var l := Label.new()
    l.text = t
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", color)
    return l


func _button(t: String, fs: int, bg: Color, fg: Color) -> Button:
    var b := Button.new()
    b.text = t
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", fs)
    for st in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
        b.add_theme_color_override(st, fg)
    var s := _box(bg, 12, 4)
    for st in ["normal", "hover", "pressed", "disabled"]:
        b.add_theme_stylebox_override(st, s)
    return b


static func _box(c: Color, radius: int, margin: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.set_corner_radius_all(radius)
    s.set_content_margin_all(margin)
    return s
