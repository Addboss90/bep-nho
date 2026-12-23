extends Control
## Lớp vẽ phủ lên bàn chơi (acc2 21/12/2026, theo ảnh game gốc chủ gửi):
##  - ô bị đóng = thùng giấy 3D chất đống (có băng keo, nắp gập), tràn nhẹ ra ngoài ô cho tự nhiên;
##  - cụm ô có số (mở theo cấp bếp) = 1 thùng TO in số nổi ở giữa cụm + thùng nhỏ xung quanh;
##  - ô kính = chuông kính trong suốt úp lên món, viền đế xanh ngọc.
## Không nhận chạm (chạm xuyên xuống ô bên dưới). main.gd gọi queue_redraw() sau mỗi _refresh().

var game: Node

const CARD := Color("#e2b98a")
const CARD_TOP := Color("#f0cfa4")
const CARD_SIDE := Color("#c99a68")
const CARD_LINE := Color("#a87a4e")
const TAPE := Color("#f6dcb6")
const NUM := Color("#b98a5c")


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _cell_rect(i: int) -> Rect2:
    var cells: Array = game.get("cells")
    var c: Control = cells[i]
    return Rect2(c.global_position - global_position, c.size)


func _draw() -> void:
    if game == null:
        return
    var fog: Array = game.get("fog")
    var cols: int = int(game.get("COLUMNS"))
    var n := fog.size()
    if n == 0:
        return
    # cụm thùng có số: gom các ô cùng số liền nhau
    var seen := {}
    var big: Array = []   # [tâm, số, kích thước ô]
    for i in n:
        if int(fog[i]) >= 3 and not seen.has(i):
            var comp: Array = []
            var q: Array = [i]
            seen[i] = true
            while not q.is_empty():
                var j: int = q.pop_back()
                comp.append(j)
                for nb in [j - cols, j + cols, j - 1 if j % cols > 0 else -1, j + 1 if j % cols < cols - 1 else -1]:
                    if nb >= 0 and nb < n and not seen.has(nb) and int(fog[nb]) == int(fog[i]):
                        seen[nb] = true
                        q.append(nb)
            var center := Vector2.ZERO
            for j in comp:
                center += _cell_rect(j).get_center()
            center /= comp.size()
            big.append([center, int(fog[i]), _cell_rect(i).size, comp.size()])
    # thùng thường: vẽ từ trên xuống dưới để hàng dưới đè hàng trên (như chất đống)
    for i in n:
        var f := int(fog[i])
        if f >= 2:
            var r := _cell_rect(i)
            var h := (i * 7919 + 13) % 5
            if h == 0:
                # 2 thùng nhỏ chồng nhau
                _box(Rect2(r.position + Vector2(r.size.x * 0.06, r.size.y * 0.42), r.size * Vector2(0.62, 0.55)), 0)
                _box(Rect2(r.position + Vector2(r.size.x * 0.38, r.size.y * 0.18), r.size * Vector2(0.58, 0.5)), 1)
            elif h == 1:
                _box(Rect2(r.position + Vector2(-r.size.x * 0.04, r.size.y * 0.08), r.size * Vector2(1.08, 0.96)), 2)
            else:
                _box(Rect2(r.position + Vector2(r.size.x * 0.02, r.size.y * 0.04), r.size * Vector2(0.96, 0.98)), h)
    for b in big:
        var cs: Vector2 = b[2]
        var k := 1.25 + minf(0.6, float(b[3]) * 0.08)
        var sz := cs * k
        var rr := Rect2(Vector2(b[0]) - sz * 0.5, sz)
        _box(rr, 9, str(b[1]))
    # chuông kính trên ô kính
    for i in n:
        if int(fog[i]) == 1:
            _dome(_cell_rect(i), i == int(game.get("_glass_confirm")))
    # 2-a 23/12: dấu tích xanh trên món khách đang cần
    var khach: Variant = game.get("orders")
    if khach == null:
        return
    for i in n:
        if int(fog[i]) != 0:
            continue
        for k in 3:
            if khach._matches(k, i):
                var o := _cell_rect(i)
                var t := o.position + Vector2(o.size.x - 11, 11)
                draw_circle(t, 10, Color.WHITE)
                draw_circle(t, 8.5, Color("#3fae3a"))
                draw_polyline(PackedVector2Array([t + Vector2(-4, 0), t + Vector2(-1, 3.5), t + Vector2(4.5, -3.5)]), Color.WHITE, 2.4, true)
                break


## Thùng giấy nhìn chéo từ trên: mặt trên sáng + mặt trước + cạnh phải tối, băng keo, nắp gập.
func _box(r: Rect2, variant: int, label: String = "") -> void:
    var top_h := r.size.y * 0.34
    var side_w := r.size.x * 0.16
    var front := Rect2(r.position + Vector2(0, top_h), Vector2(r.size.x - side_w, r.size.y - top_h))
    # bóng mềm dưới đáy
    draw_rect(Rect2(front.position + Vector2(4, front.size.y - 4), Vector2(front.size.x + side_w, 7)), Color(0, 0, 0, 0.12))
    # mặt trước
    draw_rect(front, CARD)
    # cạnh phải (xiên)
    var p1 := Vector2(front.end.x, front.position.y)
    draw_colored_polygon(PackedVector2Array([p1, p1 + Vector2(side_w, -top_h * 0.55), Vector2(front.end.x + side_w, front.end.y - top_h * 0.55), Vector2(front.end.x, front.end.y)]), CARD_SIDE)
    # mặt trên
    var tl := r.position + Vector2(side_w * 0.0, top_h)
    draw_colored_polygon(PackedVector2Array([tl, tl + Vector2(side_w, -top_h * 0.55), Vector2(front.end.x + side_w, front.position.y - top_h * 0.55), Vector2(front.end.x, front.position.y)]), CARD_TOP)
    # băng keo dọc giữa mặt trên + xuống mặt trước
    var mx := front.position.x + front.size.x * 0.5
    var tw := front.size.x * 0.16
    draw_colored_polygon(PackedVector2Array([Vector2(mx - tw * 0.5, front.position.y), Vector2(mx - tw * 0.5 + side_w, front.position.y - top_h * 0.55), Vector2(mx + tw * 0.5 + side_w, front.position.y - top_h * 0.55), Vector2(mx + tw * 0.5, front.position.y)]), TAPE)
    draw_rect(Rect2(mx - tw * 0.5, front.position.y, tw, front.size.y * 0.35), TAPE)
    # nắp gập hé (vài thùng)
    if variant % 3 == 2 and label == "":
        draw_colored_polygon(PackedVector2Array([tl + Vector2(side_w, -top_h * 0.55), tl + Vector2(side_w + front.size.x * 0.35, -top_h * 0.55), tl + Vector2(side_w + front.size.x * 0.25, -top_h * 1.0)]), CARD_TOP.lightened(0.1))
    # viền nét
    var lw := maxf(1.2, r.size.x * 0.025)
    draw_rect(front, CARD_LINE, false, lw)
    draw_polyline(PackedVector2Array([tl, tl + Vector2(side_w, -top_h * 0.55), Vector2(front.end.x + side_w, front.position.y - top_h * 0.55), Vector2(front.end.x + side_w, front.end.y - top_h * 0.55), front.end]), CARD_LINE, lw)
    draw_line(p1, p1 + Vector2(side_w, -top_h * 0.55), CARD_LINE, lw)
    # logo nhỏ góc dưới mặt trước
    if label == "":
        var lp := front.position + front.size * Vector2(0.78, 0.72)
        draw_rect(Rect2(lp - Vector2(4, 4) * r.size.x / 60.0, Vector2(8, 8) * r.size.x / 60.0), CARD_LINE, false, 1.0)
    else:
        # số in nổi trên mặt trên (nghiêng theo mặt)
        var f := ThemeDB.fallback_font
        var fs := int(r.size.y * 0.36)
        var tc := Vector2(front.position.x + front.size.x * 0.5 + side_w * 0.5, front.position.y - top_h * 0.28)
        var tw2 := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        draw_set_transform(tc, 0.0, Vector2(1.1, 0.7))
        draw_string_outline(f, Vector2(-tw2 * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, CARD_TOP.lightened(0.15))
        draw_string(f, Vector2(-tw2 * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NUM)
        draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Chuông kính: thân bo tròn trong suốt + vệt sáng + đế xanh ngọc.
func _dome(r: Rect2, picked: bool) -> void:
    var inset := r.size.x * 0.06
    var body := Rect2(r.position + Vector2(inset, inset * 0.6), r.size - Vector2(inset * 2, inset * 1.6))
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.85, 0.95, 1.0, 0.28)
    sb.border_color = Color(1, 1, 1, 0.85) if not picked else Color("#c58bff")
    sb.set_border_width_all(int(maxf(2.0, r.size.x * 0.035)))
    sb.corner_radius_top_left = int(r.size.x * 0.32)
    sb.corner_radius_top_right = int(r.size.x * 0.32)
    sb.corner_radius_bottom_left = int(r.size.x * 0.1)
    sb.corner_radius_bottom_right = int(r.size.x * 0.1)
    draw_style_box(sb, body)
    # vệt sáng phản chiếu
    draw_line(body.position + Vector2(body.size.x * 0.18, body.size.y * 0.25), body.position + Vector2(body.size.x * 0.18, body.size.y * 0.7), Color(1, 1, 1, 0.75), maxf(2.0, r.size.x * 0.05))
    draw_circle(body.position + Vector2(body.size.x * 0.3, body.size.y * 0.14), maxf(1.5, r.size.x * 0.03), Color(1, 1, 1, 0.8))
    # đế
    var base := Rect2(Vector2(body.position.x - inset * 0.3, body.end.y - inset * 0.2), Vector2(body.size.x + inset * 0.6, inset * 1.3))
    var bs := StyleBoxFlat.new()
    bs.bg_color = Color("#5fb7c4")
    bs.set_corner_radius_all(int(inset))
    draw_style_box(bs, base)
    draw_rect(Rect2(base.position, Vector2(base.size.x, base.size.y * 0.4)), Color(1, 1, 1, 0.35))


func _process(_d: float) -> void:
    # vẽ lại khi bàn đổi vị trí/kích thước (xoay màn, layout xong)
    if game == null:
        return
    var cells: Array = game.get("cells")
    if cells.is_empty():
        return
    var key := Vector2((cells[0] as Control).global_position) + (cells[0] as Control).size * 1000.0
    if key != _last_key:
        _last_key = key
        game.call("_refresh")


var _last_key := Vector2(-1, -1)
