extends Control
## Hiệu ứng sống động cho ảnh nhân vật (acc2 21/12/2026, chủ yêu cầu).
## Gắn: AvatarFx.attach(texture_rect)  -> trả về node hiệu ứng (con của ảnh, phủ lên ảnh).
##   fx.cry()       khóc: rung + co rúm + nước mắt văng ngang kiểu anime ~1.8 giây (gọi liên tục thì chạy lại ngay)
##   fx.level_up()  vui: nảy lên + vệt sáng quanh khung + sao lấp lánh ~1.4 giây
##   Bình thường: nhún nhẹ (thở) + "chớp mắt" (co dọc rất nhanh), lệch pha ngẫu nhiên giữa các nhân vật.
##   Khi đang khóc / vui thì nhún + chớp tạm dừng.
## Ảnh biểu cảm (tuỳ chọn, chưa có thì dùng hiệu ứng code): đặt cạnh ảnh gốc, cùng tên + hậu tố:
##   assets/chong_cry.png, assets/chong_happy.png, assets/customers/12_cry.png, 12_happy.png ...
##   -> khi khóc/vui tự đổi sang ảnh đó, xong trả lại ảnh gốc.
## CHỈNH NHANH: các hằng số dưới đây (thời gian, biên độ, tần suất).

const BOB_SPEED := 2.2        # nhịp thở (rad/giây)
const BOB_AMOUNT := 0.035     # biên độ nhún (tỉ lệ kích thước)
const BLINK_MIN := 2.5        # giây giữa 2 lần chớp (ngẫu nhiên trong khoảng)
const BLINK_MAX := 5.5
const BLINK_TIME := 0.12
const CRY_TIME := 1.8
const CRY_SHAKE := 0.09       # độ lắc (radian)
const LEVEL_TIME := 1.4
const TEAR_COLOR := Color("#6cc8ff")
const GLOW_COLOR := Color(1.0, 0.86, 0.3)

var target: TextureRect
var _base_tex: Texture2D
var _phase := 0.0
var _t := 0.0
var _next_blink := 3.0
var _blink := 0.0
var _cry := 0.0               # thời gian khóc còn lại
var _lvl := 0.0               # thời gian vui còn lại
var _tears: Array = []        # [pos, vel, life]
var _spawn_acc := 0.0
var _rng := RandomNumberGenerator.new()


static func attach(tr: TextureRect) -> Control:
    var fx := (load("res://avatar_fx.gd") as GDScript).new() as Control
    fx.set("target", tr)
    tr.add_child(fx)
    return fx


func _ready() -> void:
    _rng.randomize()
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _phase = _rng.randf() * TAU
    _next_blink = _rng.randf_range(BLINK_MIN, BLINK_MAX)
    if target != null:
        _base_tex = target.texture


func cry() -> void:
    _cry = CRY_TIME          # bấm liên tục -> đặt lại ngay, không khựng
    _lvl = 0.0
    _swap("_cry")


func level_up() -> void:
    if _cry > 0.0:
        return
    _lvl = LEVEL_TIME
    _swap("_happy")


func _swap(suffix: String) -> void:
    if target == null or _base_tex == null:
        return
    var p := _base_tex.resource_path
    if p == "":
        return
    var alt := p.get_basename() + suffix + ".png"
    if ResourceLoader.exists(alt):
        target.texture = load(alt)


func _restore() -> void:
    if target != null and _base_tex != null:
        target.texture = _base_tex


func _process(d: float) -> void:
    if target == null or not is_instance_valid(target):
        return
    _t += d
    target.pivot_offset = target.size * Vector2(0.5, 0.9)
    var sc := Vector2.ONE
    var rot := 0.0
    var tint := Color.WHITE
    if _cry > 0.0:
        _cry -= d
        var k := clampf(_cry / CRY_TIME, 0.0, 1.0)
        rot = sin(_t * 38.0) * CRY_SHAKE * k
        sc = Vector2(1.0 + 0.04 * k, 0.92 + 0.02 * sin(_t * 9.0))   # co rúm, nhún vai
        tint = Color(0.85, 0.92, 1.0).lerp(Color.WHITE, 1.0 - k)
        _spawn_acc += d
        while _spawn_acc > 0.05 and k > 0.15:
            _spawn_acc -= 0.05
            for side in [-1.0, 1.0]:
                var eye := size * Vector2(0.5 + 0.16 * side, 0.42)
                _tears.append([eye, Vector2(side * _rng.randf_range(70, 140), _rng.randf_range(-90, -30)), 0.7])
        if _cry <= 0.0:
            _restore()
    elif _lvl > 0.0:
        _lvl -= d
        var k2 := 1.0 - clampf(_lvl / LEVEL_TIME, 0.0, 1.0)
        var b := absf(sin(k2 * PI * 3.0)) * (1.0 - k2) * 0.22
        sc = Vector2(1.0 + b, 1.0 + b)
        if _lvl <= 0.0:
            _restore()
    else:
        # nhún thở
        var s := sin(_t * BOB_SPEED + _phase) * BOB_AMOUNT
        sc = Vector2(1.0 - s * 0.4, 1.0 + s)
        # chớp mắt (co dọc rất nhanh)
        _next_blink -= d
        if _next_blink <= 0.0:
            _blink = BLINK_TIME
            _next_blink = _rng.randf_range(BLINK_MIN, BLINK_MAX)
        if _blink > 0.0:
            _blink -= d
            sc.y *= 0.93
    target.scale = sc
    target.rotation = rot
    target.self_modulate = tint
    # nước mắt bay
    for tr in _tears:
        tr[1] = tr[1] + Vector2(0, 420) * d
        tr[0] = tr[0] + tr[1] * d
        tr[2] = tr[2] - d
    _tears = _tears.filter(func(x: Array) -> bool: return x[2] > 0.0)
    queue_redraw()


func _draw() -> void:
    if _lvl > 0.0:
        var k := 1.0 - clampf(_lvl / LEVEL_TIME, 0.0, 1.0)
        var c := size * 0.5
        var r := maxf(size.x, size.y) * (0.55 + 0.1 * sin(k * PI))
        var a := sin(k * PI)
        draw_arc(c, r, 0, TAU, 40, Color(GLOW_COLOR, 0.8 * a), maxf(3.0, size.x * 0.06))
        draw_arc(c, r * 1.12, 0, TAU, 40, Color(GLOW_COLOR, 0.35 * a), maxf(2.0, size.x * 0.03))
        for i in 6:
            var ang := TAU * i / 6.0 + k * 3.0
            var p := c + Vector2(cos(ang), sin(ang)) * r * 1.05
            var s := maxf(2.5, size.x * 0.05) * a
            if s < 1.0:
                continue
            draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 2), p + Vector2(s * 0.5, 0), p + Vector2(0, s * 2), p + Vector2(-s * 0.5, 0)]), Color(1, 1, 0.8, a))
    for tr in _tears:
        var p2: Vector2 = tr[0]
        var v: Vector2 = tr[1]
        var r2 := maxf(2.0, size.x * 0.045)
        var a2 := clampf(float(tr[2]) / 0.7, 0.0, 1.0)
        var dir := v.normalized()
        if dir == Vector2.ZERO:
            continue
        draw_colored_polygon(PackedVector2Array([p2 - dir * r2 * 2.2, p2 + dir.orthogonal() * r2, p2 + dir * r2 * 0.6, p2 - dir.orthogonal() * r2]), Color(TEAR_COLOR, a2))
        draw_circle(p2 + dir * r2 * 0.2, r2 * 0.95, Color(TEAR_COLOR, a2))
        draw_circle(p2 + dir * r2 * 0.1 + Vector2(-r2 * 0.3, -r2 * 0.3), r2 * 0.3, Color(1, 1, 1, 0.8 * a2))
