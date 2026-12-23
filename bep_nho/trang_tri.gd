extends "res://bang.gd"
## Trang trí sân quán (acc2 22/12/2026): mua bằng xu, mỗi chỗ đổi qua lại các kiểu đã mua. Chỉ để đẹp, không cộng chỉ số.
## San (Control) vẽ đồ lên sân trước Quán cơm trong màn nhà hàng, kèm kệ quà lưu niệm của khách quen.
## Lưu: {"own": {"<chỗ>": [kiểu đã mua]}, "use": {"<chỗ>": kiểu đang dùng, -1 = cất}}.

signal changed()
signal view_pressed()

## Chỗ -> [tên, [[tên kiểu, giá xu, màu chính, màu phụ], ...]]
const CHO := {
    "nen": ["Nền sân", [["Gạch đỏ", 150, "#d9825b", "#c46d48"], ["Đá xám", 350, "#c3c9ce", "#aab2b8"], ["Gỗ sáng", 700, "#e0b67c", "#cb9c5f"]]],
    "rao": ["Hàng rào", [["Rào trắng", 120, "#ffffff", "#d5dde2"], ["Rào tre", 300, "#c9b458", "#9c8838"], ["Rào hồng", 600, "#ffb3c8", "#e88aa6"]]],
    "hoa": ["Chậu hoa", [["Cúc vàng", 100, "#ffd23f", "#e08a1c"], ["Hoa hồng", 260, "#f2557a", "#b52a50"], ["Oải hương", 550, "#a98ae6", "#7a56c4"]]],
    "ban": ["Bàn ghế", [["Bàn gỗ", 180, "#c98a4b", "#8a5a2b"], ["Ghế nhựa đỏ", 380, "#e8483c", "#b02d23"], ["Mây tre", 800, "#e6cf96", "#b3935a"]]],
    "den": ["Đèn", [["Đèn lồng đỏ", 160, "#f0442e", "#ffcf4a"], ["Đèn dây vàng", 420, "#ffe07a", "#fff6cf"], ["Đèn cầu vồng", 900, "#7ad0ff", "#ff9ad0"]]],
    "bien": ["Biển hiệu", [["Biển gỗ", 200, "#b9793f", "#fff4dc"], ["Biển hồng", 450, "#ff8fb0", "#ffffff"], ["Biển xanh ngọc", 950, "#2fb3a6", "#fff7c9"]]],
}

var own := {}
var use := {}
var san: San
var _game: Node


func setup(game: Node) -> void:
    _game = game
    make("Trang trí sân quán", Color("#5bb58a"))
    san = San.new()
    san.tt = self
    clear()


func clear() -> void:
    for k in CHO:
        own[k] = []
        use[k] = -1


func total_owned() -> int:
    var n := 0
    for k in own:
        n += (own[k] as Array).size()
    return n


func buy(cho: String, i: int) -> bool:
    if i in own[cho] or not bool(_game.spend_coins(int(CHO[cho][1][i][1]))):
        return false
    own[cho].append(i)
    use[cho] = i
    _done()
    return true


## Bấm lại kiểu đang dùng = cất đi.
func pick(cho: String, i: int) -> void:
    if i in own[cho]:
        use[cho] = -1 if int(use[cho]) == i else i
        _done()


func _done() -> void:
    san.queue_redraw()
    refresh()
    changed.emit()


func get_state() -> Dictionary:
    return {"own": own.duplicate(true), "use": use.duplicate()}


func set_state(v: Variant) -> void:
    clear()
    if v is Dictionary:
        var o: Variant = (v as Dictionary).get("own")
        var u: Variant = (v as Dictionary).get("use")
        for k in CHO:
            var a: Variant = o.get(k) if o is Dictionary else null
            if a is Array:
                for x in a:
                    var i := to_int(x, -1)
                    if i >= 0 and i < (CHO[k][1] as Array).size() and not (i in own[k]):
                        own[k].append(i)
            var c := to_int(u.get(k), -1) if u is Dictionary else -1
            use[k] = c if c in own[k] else -1
    san.queue_redraw()
    refresh()


func fill() -> void:
    _sub.text = "Bạn đang có %d xu · đã sắm %d món" % [int(_game.coins), total_owned()]
    var see := button("👀 Xem sân quán", 17, Color("#2fb3c0"), Color.WHITE)
    see.custom_minimum_size = Vector2(0, 48)
    see.pressed.connect(func() -> void:
        close()
        view_pressed.emit())
    _list.add_child(see)
    for k in CHO:
        _list.add_child(label(String(CHO[k][0]), 18, TEAL))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 6)
        _list.add_child(row)
        for i in (CHO[k][1] as Array).size():
            row.add_child(_item(k, i))


func _item(k: String, i: int) -> Control:
    var it: Array = CHO[k][1][i]
    var has: bool = i in own[k]
    var on: bool = int(use[k]) == i
    var p := PanelContainer.new()
    p.mouse_filter = Control.MOUSE_FILTER_PASS
    p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    p.add_theme_stylebox_override("panel", box(DONE if on else CARD, 12, 6))
    var v := column()
    p.add_child(v)
    var sw := Panel.new()
    sw.custom_minimum_size = Vector2(0, 26)
    sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sb := box(Color(String(it[2])), 8, 0)
    sb.border_color = Color(String(it[3]))
    sb.set_border_width_all(4)
    sw.add_theme_stylebox_override("panel", sb)
    v.add_child(sw)
    v.add_child(label(String(it[0]), 14, INK))
    var rich := int(_game.coins) >= int(it[1])
    var b := button("Cất đi" if on else ("Dùng" if has else "%d xu" % int(it[1])), 15,
            Color("#c9a26a") if on else (GREEN if has else (Color("#f5a524") if rich else OFF)), Color.WHITE if has or rich else SOFT)
    b.custom_minimum_size = Vector2(0, 44)
    b.disabled = not has and not rich
    if has:
        b.pressed.connect(pick.bind(k, i))
    else:
        b.pressed.connect(buy.bind(k, i))
    v.add_child(b)
    return p


# ------------------------------------------------------------------ vẽ sân (bãi cỏ trống bên trái Quán cơm)

class San extends Control:
    const X0 := -0.4
    const X1 := 8.4
    const Y0 := 8.7
    const Y1 := 12.6
    const DOI := Vector2(-11.0, -5.5)   # dời cả sân (toạ độ dưới đây viết theo sân) tới bãi cỏ bên trái quán
    const TAM := Vector2(-7.0, 5.1)     # tâm sân trên lưới, để camera nhìn vào
    var tt: Node
    var scene: Control
    var gifts: Callable   # () -> [[hình, tên], ...]
    const CHO_CAY := [Vector2(7.5, 11.0), Vector2(3.4, 11.5)]
    var _cl := []
    var cay: Callable     # () -> [hình cây lễ được tặng, ...] (su_kien.gd)
    var _s := 10.0

    func attach(s: Control, gifts_fn: Callable) -> void:
        scene = s
        gifts = gifts_fn
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        scene.draw.connect(queue_redraw)

    func _i(x: float, y: float, z := 0.0) -> Vector2:
        return scene._iso(x + DOI.x, y + DOI.y, z)

    func _c(k: String, n: int) -> Color:
        return Color(String(CHO[k][1][int(tt.use[k])][2 + n]))

    func _on(k: String) -> bool:
        return int(tt.use[k]) >= 0

    func _q(x: float, y: float, w: float, d: float, col: Color, z := 0.0) -> void:
        draw_colored_polygon(PackedVector2Array([_i(x, y, z), _i(x + w, y, z), _i(x + w, y + d, z), _i(x, y + d, z)]), col)

    func _hop(x: float, y: float, w: float, d: float, z: float, h: float, col: Color) -> void:
        draw_colored_polygon(PackedVector2Array([_i(x, y + d, z), _i(x + w, y + d, z), _i(x + w, y + d, z + h), _i(x, y + d, z + h)]), col.darkened(0.1))
        draw_colored_polygon(PackedVector2Array([_i(x + w, y, z), _i(x + w, y + d, z), _i(x + w, y + d, z + h), _i(x + w, y, z + h)]), col.darkened(0.25))
        _q(x, y, w, d, col, z + h)

    func _draw() -> void:
        if scene == null:
            return
        _s = float(scene.get("_s"))
        scene.set("_off", Vector2.ZERO)   # _iso tính theo gốc khu 1
        if _on("nen"):
            _q(X0, Y0, X1 - X0, Y1 - Y0, _c("nen", 1))
            for ix in 8:
                for iy in 4:
                    if (ix + iy) % 2 == 0:
                        _q(X0 + ix * 1.1, Y0 + iy * 0.975, 1.1, 0.975, _c("nen", 0))
        if _on("rao"):
            _rao(Vector2(X0, Y0), Vector2(X0, Y1))
        var g: Array = gifts.call() if gifts.is_valid() else []
        if not g.is_empty():
            _ke(g)
        if _on("ban"):
            _ban(1.0, 10.7)
            _ban(4.2, 10.7)
        if _on("bien"):
            _bien(7.3, 9.3)
        _cl = cay.call() if cay.is_valid() else []   # giữ hình trong biến: nhả ra là hoá ô trắng
        for k in mini(_cl.size(), CHO_CAY.size()):   # cây lễ được tặng (su_kien.gd)
            var p := _i(CHO_CAY[k].x, CHO_CAY[k].y)
            var w := _s * 2.3
            draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
            draw_circle(Vector2.ZERO, w * 0.26, Color(0, 0, 0, 0.22))
            draw_set_transform(Vector2.ZERO)
            draw_texture_rect(_cl[k], Rect2(p - Vector2(w * 0.5, w * 0.95), Vector2(w, w)), false)
        if _on("den"):
            _den()
        if _on("hoa"):
            for p in [Vector2(0.2, 12.0), Vector2(2.9, 12.1), Vector2(5.6, 12.1), Vector2(7.8, 11.9)]:
                _hoa(p.x, p.y)
        if _on("rao"):
            _rao(Vector2(X0, Y1), Vector2(3.0, Y1))
            _rao(Vector2(5.0, Y1), Vector2(X1, Y1))

    func _rao(a: Vector2, b: Vector2) -> void:
        var n := maxi(2, int(a.distance_to(b) / 0.55))
        for z in [0.25, 0.55]:
            draw_line(_i(a.x, a.y, z), _i(b.x, b.y, z), _c("rao", 1), maxf(2.0, _s * 0.09))
        for k in n + 1:
            var p := a.lerp(b, float(k) / n)
            draw_line(_i(p.x, p.y), _i(p.x, p.y, 0.75), _c("rao", 0), maxf(2.0, _s * 0.16))

    func _ban(x: float, y: float) -> void:
        var a := _c("ban", 0)
        var b := _c("ban", 1)
        for o in [Vector2(0.35, -0.6), Vector2(-0.6, 0.3)]:
            _hop(x + o.x, y + o.y, 0.5, 0.5, 0.0, 0.35, b)
        _hop(x + 0.45, y + 0.4, 0.3, 0.3, 0.0, 0.6, b)
        _hop(x, y, 1.2, 1.1, 0.6, 0.1, a)
        draw_circle(_i(x + 0.6, y + 0.55, 0.78), _s * 0.17, Color.WHITE)
        draw_circle(_i(x + 0.6, y + 0.55, 0.82), _s * 0.1, Color("#f0a040"))
        for o in [Vector2(1.35, 0.3), Vector2(0.35, 1.25)]:
            _hop(x + o.x, y + o.y, 0.5, 0.5, 0.0, 0.35, b)

    func _hoa(x: float, y: float) -> void:
        _hop(x - 0.25, y - 0.25, 0.5, 0.5, 0.0, 0.4, Color("#b5653a"))
        draw_circle(_i(x, y, 0.75), _s * 0.36, Color("#5aa845"))
        for o in [Vector2(-0.24, -0.1), Vector2(0.24, -0.12), Vector2(0, -0.32), Vector2(-0.08, 0.1), Vector2(0.16, 0.12)]:
            draw_circle(_i(x, y, 0.75) + o * _s, _s * 0.13, _c("hoa", 0))
            draw_circle(_i(x, y, 0.75) + o * _s, _s * 0.055, _c("hoa", 1))

    func _den() -> void:
        var a := _i(X0, Y1 - 0.2)
        var b := _i(X1, Y1 - 0.2)
        var up := Vector2(0, -_s * 2.6)
        for p in [a, b]:
            draw_line(p, p + up, Color("#7a5230"), maxf(2.0, _s * 0.14))
        var last := a + up
        for k in range(1, 11):
            var t := k / 10.0
            var p := (a + up).lerp(b + up, t) + Vector2(0, sin(t * PI) * _s * 0.8)
            draw_line(last, p, Color("#4a3a2a"), maxf(1.0, _s * 0.05))
            last = p
            if k == 10:
                break
            var col := _c("den", k % 2)
            draw_circle(p + Vector2(0, _s * 0.28), _s * 0.42, Color(col, 0.25))
            draw_circle(p + Vector2(0, _s * 0.28), _s * 0.22, col)

    func _bien(x: float, y: float) -> void:
        var c := _i(x, y)
        var f := ThemeDB.fallback_font
        var fs := int(clampf(_s * 0.5, 8.0, 34.0))
        var t := "BẾP NHỎ"
        var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs
        for dx in [-0.35, 0.35]:
            draw_line(c + Vector2(w * dx, 0), c + Vector2(w * dx, -_s * 1.4), Color("#7a5230"), maxf(2.0, _s * 0.13))
        var sb: StyleBoxFlat = tt.box(_c("bien", 0), int(fs * 0.4), 0)
        sb.border_color = _c("bien", 1)
        sb.set_border_width_all(maxi(1, int(fs * 0.12)))
        var r := Rect2(c + Vector2(-w * 0.5, -_s * 1.3 - fs * 1.7), Vector2(w, fs * 1.7))
        draw_style_box(sb, r)
        draw_string(f, r.position + Vector2(fs * 0.5, fs * 1.22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _c("bien", 1))

    ## Kệ quà lưu niệm: 2 tầng, tối đa 30 món.
    func _ke(g: Array) -> void:
        var f := ThemeDB.fallback_font
        var fs := int(clampf(_s * 0.42, 7.0, 30.0))
        for tang in 3:
            var y := 8.85 + tang * 0.42
            _hop(0.2, y, 6.0, 0.34, 0.0, 1.05 - tang * 0.35, Color("#f0dcb4"))
            for k in 10:
                var i := tang * 10 + k
                if i < g.size():
                    draw_string(f, _i(0.45 + k * 0.58, y + 0.2, 1.1 - tang * 0.35) + Vector2(-fs * 0.6, 0), String(g[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
