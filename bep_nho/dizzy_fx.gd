extends Control
## Chồng kiệt sức (acc2 22/12/2026): ảnh lắc lư hoa mắt chóng mặt, sao vàng bay vòng trên đầu, mặt hơi tái.
## Dùng: DizzyFx.attach(control) bật · DizzyFx.detach(control) tắt (về bình thường).

const SPIN := 3.2          # vòng sao quay (rad/giây)
const WOBBLE := 0.13       # độ lắc lư (radian)
const STAR_COLOR := Color(1.0, 0.86, 0.2)

var target: Control
var _t := 0.0


static func attach(c: Control) -> Control:
    if c == null:
        return null
    var old := c.get_node_or_null("Dizzy")
    if old != null:
        return old
    var fx := (load("res://dizzy_fx.gd") as GDScript).new() as Control
    fx.name = "Dizzy"
    fx.set("target", c)
    c.add_child(fx)
    return fx


static func detach(c: Control) -> void:
    if c == null:
        return
    var fx := c.get_node_or_null("Dizzy")
    if fx != null:
        fx.queue_free()
    c.rotation = 0.0
    c.self_modulate = Color.WHITE


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    z_index = 5


func _process(delta: float) -> void:
    _t += delta
    if target != null:
        target.pivot_offset = target.size * Vector2(0.5, 0.9)
        target.rotation = sin(_t * 5.0) * WOBBLE
        target.self_modulate = Color(0.85, 0.95, 0.8)   # mặt hơi xanh tái
    queue_redraw()


func _draw() -> void:
    var s := size
    var c := Vector2(s.x * 0.5, s.y * 0.08)
    var rx := s.x * 0.32
    var ry := s.y * 0.1
    for i in 3:
        var a := _t * SPIN + TAU * i / 3.0
        var p := c + Vector2(cos(a) * rx, sin(a) * ry)
        var r := maxf(3.0, s.y * 0.08) * (0.8 + 0.2 * sin(a))
        _star(p, r, STAR_COLOR if sin(a) > -0.3 else STAR_COLOR.darkened(0.25))
    # vòng xoáy nhỏ cạnh đầu
    var sp := Vector2(s.x * 0.85, s.y * 0.2)
    var pts := PackedVector2Array()
    for k in 18:
        var aa := -_t * 6.0 + k * 0.6
        var rr := 1.0 + k * maxf(0.4, s.y * 0.012)
        pts.append(sp + Vector2(cos(aa), sin(aa)) * rr)
    draw_polyline(pts, Color(0.55, 0.4, 0.9, 0.85), maxf(1.5, s.y * 0.03))


func _star(p: Vector2, r: float, col: Color) -> void:
    var pts := PackedVector2Array()
    for k in 10:
        var a := -PI / 2.0 + k * PI / 5.0
        var rr := r if k % 2 == 0 else r * 0.45
        pts.append(p + Vector2(cos(a), sin(a)) * rr)
    draw_colored_polygon(pts, col)
