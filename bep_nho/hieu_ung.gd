extends CanvasLayer
## Hiệu ứng giao món + ghép món theo bậc + khách reo (1-b 23/12/2026). Gắn bằng moi_1b/gan.py.
##   giao(orders, i, o)  gọi trong order_panel.deliver, TRƯỚC khi món bị xoá khỏi bàn: món bay tới khách, khách cười, tim + xu bay.
##   ghep(o)             thay cho fx.merge_pop: bậc càng cao càng rực. Bậc 5 trở lên rung bàn + hiện tên món.
##   xu()                số hiện ở ô xu: phần đang bay chưa cộng vào CHỮ (tiền thật đã cộng và lưu ngay).
## Chỉ là hình, không đụng bản lưu. CHỈNH NHANH ở các hằng số dưới.

const BAY := 0.26          # giây món bay tới khách
const DOI_KHACH := 1.05    # giây từ lúc giao tới lúc khách mới vào thẻ
const TRE_BANG := 1.1      # giây chờ rồi mới hiện băng "kể chuyện mới"
const REO := 3.2           # giây giữa 2 lần khách reo khi bàn có món họ cần
const TOI_DA := 160        # số hạt nhiều nhất cùng lúc (máy yếu)
const VANG := Color("#ffd84a")
const KEM := Color("#fff6c8")
const HONG := Color("#ff5f86")

var g: Node
var _ve: Control
var _hat: Array = []       # {k:kiểu, p, v, g:rơi, t, d:thời gian, s:cỡ, m:màu, r}
var _tia: Array = []       # {p, t, d, r, n}
var _cho := 0              # xu đang bay, chưa hiện vào chữ
var _reo := 0.0
var _rung: Tween

func setup(game: Node) -> void:
    g = game
    layer = 11
    _ve = Control.new()
    _ve.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _ve.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _ve.draw.connect(_draw_ve)
    add_child(_ve)

func _hinh(tex: Texture2D, co: float) -> TextureRect:
    var t := TextureRect.new()
    t.texture = tex
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    t.mouse_filter = Control.MOUSE_FILTER_IGNORE
    t.size = Vector2(co, co)
    t.pivot_offset = t.size * 0.5
    add_child(t)
    return t

## Thẻ, ô xu, bàn đều nằm trong hộp xếp: dùng offset_transform_* để khỏi bắt cả màn xếp lại mỗi khung (3-b đo 23/12).
func _bat(c: Control, truc: Vector2) -> void:
    c.offset_transform_enabled = true
    c.offset_transform_pivot = Vector2.ZERO
    c.offset_transform_pivot_ratio = truc

func _tam(c: Control) -> Vector2:
    return c.get_global_rect().get_center()

func _mat(the: Control) -> Control:   # hiệu ứng mặt khách (avatar_fx.gd) nằm trong thẻ
    for c in the.find_children("*", "Control", true, false):
        if c.has_method("level_up"):
            return c
    return null

# ------------------------------------------------------------------ giao món

func giao(orders: Node, i: int, o: int) -> void:
    var the: Control = orders._cards[i]
    var nut = orders._ready_btns[i]
    if nut != null and is_instance_valid(nut):
        nut.visible = false
    orders._ready_btns[i] = null   # thẻ cũ không nhận giao lần 2 trong lúc chờ khách mới
    var tien: int = g.order_value(g.board_kinds[o], g.board[o])
    var mat := _mat(the)
    var mat_ref: WeakRef = weakref(mat) if mat != null else null
    var dich := _tam(mat) if mat != null else _tam(the)
    var tu := _tam(g.cells[o])
    var mon := _hinh(g._cell_texture(o), g.cells[o].size.x * 0.85)
    var len_ngang := Vector2(0, -maxf(40.0, tu.distance_to(dich) * 0.22))
    _cho += tien
    var tw := mon.create_tween()
    tw.tween_method(func(k: float) -> void:
        mon.position = tu.lerp(dich, k) + len_ngang * sin(PI * k) - mon.size * 0.5
        mon.scale = Vector2.ONE * (1.0 + 0.25 * sin(PI * k)), 0.0, 1.0, BAY).set_trans(Tween.TRANS_SINE)
    tw.tween_callback(func() -> void:
        var m2 = mat_ref.get_ref() if mat_ref != null else null
        if m2 != null:
            m2.call("level_up")
        for n in 5:
            _them("tim", dich + Vector2(randf_range(-26, 26), randf_range(-8, 14)), Vector2(randf_range(-22, 22), randf_range(-105, -60)), 0.0, 0.95, randf_range(7, 11), HONG)
        _chu("Cảm ơn!  +%d" % tien, dich + Vector2(0, -62), 20, Color("#ffffff"), Color("#c23a63"))
        _xu_bay(dich, tien))
    tw.tween_property(mon, "scale", Vector2.ONE * 0.2, 0.12)
    tw.tween_callback(mon.queue_free)
    _bat(the, Vector2(0.5, 0.5))
    var t2 := the.create_tween()
    t2.tween_interval(BAY)
    t2.tween_property(the, "offset_transform_scale", Vector2(1.08, 0.94), 0.07)
    t2.tween_property(the, "offset_transform_scale", Vector2(0.97, 1.06), 0.09)
    t2.tween_property(the, "offset_transform_scale", Vector2.ONE, 0.12)
    t2.tween_interval(maxf(0.0, DOI_KHACH - BAY - 0.28 - 0.2))
    t2.tween_property(the, "modulate:a", 0.0, 0.18)

func _xu_bay(tu: Vector2, tien: int) -> void:
    var so := clampi(3 + int(tien / 15.0), 3, 9)
    var con := tien
    for n in so:
        var phan := con if n == so - 1 else int(tien / float(so))
        con -= phan
        var dong := Dong.new()
        add_child(dong)
        dong.position = tu
        var giua := tu + Vector2(randf_range(-55, 55), randf_range(10, 60))
        var tw := dong.create_tween()
        tw.tween_property(dong, "position", giua, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        tw.tween_interval(n * 0.045)
        tw.tween_method(func(k: float) -> void:
            dong.position = giua.lerp(_o_xu(), k * k), 0.0, 1.0, 0.34)
        tw.tween_callback(func() -> void:
            _cho = maxi(0, _cho - phan)
            xu()
            _nay_xu()
            dong.queue_free())

func _o_xu() -> Vector2:
    return _tam(g.coin_label)

func _nay_xu() -> void:
    var l: Control = g.coin_label
    _bat(l, Vector2(0.5, 0.5))
    l.offset_transform_scale = Vector2(1.14, 1.14)
    var tw := l.create_tween()
    tw.tween_property(l, "offset_transform_scale", Vector2.ONE, 0.14)

func xu() -> void:
    g.coin_label.text = "%d xu" % maxi(0, g.coins - _cho)

# ------------------------------------------------------------------ ghép món

func ghep(o: int) -> void:
    var o_dich: Control = g.cells[o]
    g.fx.merge_pop(o_dich, g._cell_texture(o))
    var bac: int = g.board[o]
    if bac < 3:
        return
    var c := _tam(o_dich)
    var r := o_dich.size.x
    _tia.append({"p": c, "t": 0.0, "d": 0.45 + bac * 0.06, "r": r * (0.7 + bac * 0.14), "n": 6 + bac})
    for n in bac * 4:
        var a := randf() * TAU
        _them("sao", c, Vector2(cos(a), sin(a)) * randf_range(60, 60 + bac * 26), 150.0, randf_range(0.5, 0.8), randf_range(4, 5 + bac), VANG if n % 3 else KEM)
    if bac < 5:
        return
    _chu(g.Chains.name_of(g.board_kinds[o], bac), c + Vector2(0, -r * 1.05), 24, KEM, Color("#a3480c"))
    _rung_ban(2.0 + (bac - 4) * 1.2)
    # rung máy: sfx.play("merge", bậc) lo, khỏi rung 2 lần

func _rung_ban(bien: float) -> void:
    var b: Control = g.board_grid
    if _rung != null and _rung.is_valid():
        return   # đang rung thì thôi, khỏi lệch chỗ
    _bat(b, Vector2(0.5, 0.5))
    _rung = b.create_tween()
    for k in 5:
        _rung.tween_property(b, "offset_transform_position", Vector2(bien if k % 2 else -bien, randf_range(-bien, bien) * 0.5) * (1.0 - k / 5.0), 0.035)
    _rung.tween_property(b, "offset_transform_position", Vector2.ZERO, 0.03)

# ------------------------------------------------------------------ khách reo khi bàn có món họ cần

func _process(d: float) -> void:
    if g == null:
        return
    _reo -= d
    if _reo <= 0.0:
        _reo = REO
        if g.orders != null and g.orders.is_visible_in_tree():
            for i in g.orders._ready_btns.size():
                var nut = g.orders._ready_btns[i]
                if nut != null and is_instance_valid(nut) and nut.visible:
                    _vay(g.orders._cards[i], i * 0.12)
    if _hat.is_empty() and _tia.is_empty():
        return
    for h in _hat:
        h["t"] += d
        h["v"].y += h["g"] * d
        h["p"] += h["v"] * d
        h["r"] += d * 3.0
    _hat = _hat.filter(func(h: Dictionary) -> bool: return h["t"] < h["d"])
    for t in _tia:
        t["t"] += d
    _tia = _tia.filter(func(t: Dictionary) -> bool: return t["t"] < t["d"])
    _ve.queue_redraw()

func _vay(the: Control, tre: float) -> void:
    _bat(the, Vector2(0.5, 1.0))
    var tw := the.create_tween()
    tw.tween_interval(tre)
    for a in [0.035, -0.035, 0.02, 0.0]:
        tw.tween_property(the, "offset_transform_rotation", a, 0.08)

## Băng "kể chuyện mới": chờ khách cảm ơn xong mới hiện, nằm đè dòng hướng dẫn dưới bàn, không che khách.
func dat_bang(b: Control) -> void:
    b.reset_size()
    var y := _tam(g.info_label).y - b.size.y * 0.5
    b.global_position = Vector2((_ve.size.x - b.size.x) * 0.5, y)
    b.visible = false
    var tw := b.create_tween()   # gắn vào băng: băng bị xoá sớm thì hẹn giờ mất theo
    tw.tween_interval(TRE_BANG)
    tw.tween_callback(b.show)

# ------------------------------------------------------------------ vẽ

func _them(k: String, p: Vector2, v: Vector2, roi: float, dai: float, co: float, m: Color) -> void:
    if _hat.size() < TOI_DA:
        _hat.append({"k": k, "p": p, "v": v, "g": roi, "t": 0.0, "d": dai, "s": co, "m": m, "r": randf() * TAU})

func _chu(t: String, p: Vector2, co: int, m: Color, vien: Color) -> void:
    var l := Label.new()
    l.text = t
    l.add_theme_font_size_override("font_size", co)
    l.add_theme_color_override("font_color", m)
    l.add_theme_color_override("font_outline_color", vien)
    l.add_theme_constant_override("outline_size", 8)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(l)
    l.reset_size()
    l.position = Vector2(clampf(p.x - l.size.x * 0.5, 6.0, maxf(6.0, _ve.size.x - l.size.x - 6.0)), p.y - l.size.y * 0.5)
    l.pivot_offset = l.size * 0.5
    l.scale = Vector2.ONE * 0.5
    var tw := l.create_tween()
    tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_interval(0.45)
    tw.tween_property(l, "modulate:a", 0.0, 0.25)
    tw.parallel().tween_property(l, "position:y", l.position.y - 18.0, 0.25)
    tw.tween_callback(l.queue_free)

func _draw_ve() -> void:
    for t in _tia:
        var k: float = t["t"] / t["d"]
        var a := (1.0 - k) * 0.55
        for n in int(t["n"]):
            var goc := TAU * n / float(t["n"]) + k * 0.7
            var x := Vector2(cos(goc), sin(goc))
            var ngang := x.orthogonal() * float(t["r"]) * 0.11
            var xa: float = t["r"] * (0.45 + 0.65 * k)
            _ve.draw_polygon(PackedVector2Array([t["p"] + x * t["r"] * 0.25, t["p"] + x * xa + ngang, t["p"] + x * xa - ngang]), PackedColorArray([Color(KEM, a), Color(VANG, 0.0), Color(VANG, 0.0)]))
    for h in _hat:
        var con: float = 1.0 - h["t"] / h["d"]
        var m := Color(h["m"], minf(1.0, con * 2.0))
        var s: float = h["s"]
        var p: Vector2 = h["p"]
        if h["k"] == "tim":
            _ve.draw_circle(p + Vector2(-s * 0.48, 0), s * 0.55, m)
            _ve.draw_circle(p + Vector2(s * 0.48, 0), s * 0.55, m)
            _ve.draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 0.98, s * 0.2), p + Vector2(0, -s * 0.15), p + Vector2(s * 0.98, s * 0.2), p + Vector2(0, s * 1.3)]), m)
        else:
            var d := PackedVector2Array()
            for n in 10:
                var goc2: float = h["r"] + TAU * n / 10.0
                d.append(p + Vector2(cos(goc2), sin(goc2)) * s * (0.4 + 0.6 * con) * (1.0 if n % 2 == 0 else 0.45))
            _ve.draw_colored_polygon(d, m)


## Đồng xu vẽ bằng mã, xoay nhẹ.
class Dong extends Node2D:
    var _t := randf() * 3.0

    func _process(d: float) -> void:
        _t += d
        queue_redraw()

    func _draw() -> void:
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.55 + 0.45 * absf(cos(_t * 7.0)), 1.0))
        draw_circle(Vector2(0, 1.5), 9.5, Color("#a8650a"))
        draw_circle(Vector2.ZERO, 9.0, Color("#ffc62e"))
        draw_circle(Vector2.ZERO, 6.3, Color("#ffe27a"))
        draw_circle(Vector2(-2.5, -3), 1.8, Color(1, 1, 1, 0.85))
