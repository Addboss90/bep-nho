extends CanvasLayer
## Hiệu ứng kéo thả cho bàn ghép (Claude viết, file riêng để không đụng main.gd).
## Mọi hình động vẽ bằng "bóng" (TextureRect) trên lớp phủ này, không đổi scale/vị trí của Button
## trong GridContainer (Container sẽ đặt lại scale khi sắp xếp lại).
##
## Cách gắn vào main.gd (xem ví dụ ở README_DRAG_FX.md):
##   var fx = preload("res://drag_fx.gd").new(); add_child(fx)
##   _cell_get_drag_data:  set_drag_preview(fx.begin_drag(cells[index], tex))
##   _cell_can_drop_data:  fx.hover(cells[destination], la_ghep)   (gọi trước khi return true)
##   _cell_drop_data:      fx.dropped(); rồi sau _refresh(): fx.merge_pop(...) hoặc fx.swap(...) hoặc fx.move(...)

const PREVIEW_SIZE := Vector2(80, 80)   # 23/12: to hơn ô để ngón tay không che hết món
const LIFT_SCALE := 1.18
const FADED := Color(1, 1, 1, 0.3)
const MERGE_GLOW := Color("#8dffb0")
const SWAP_GLOW := Color("#ffe08a")

var _source: Control = null
var _source_tex: Texture2D = null
var _hover_cell: Control = null
var _hover_glow: Panel = null
var _dropped := false

func _init() -> void:
    layer = 10

# ------------------------------------------------------------------ kéo

## Gọi trong _get_drag_data: làm mờ ô gốc, trả về Control làm drag preview (món "nhấc" lên, lắc nhẹ, có bóng).
func begin_drag(cell: Control, tex: Texture2D) -> Control:
    _end_hover()
    _source = cell
    _source_tex = tex
    _dropped = false
    cell.modulate = FADED
    # Preview: Godot đặt góc trái-trên của preview ở ngón tay -> bọc trong Control và lệch tâm về ngón tay.
    var holder := Control.new()
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shadow := _ghost(tex, PREVIEW_SIZE)
    shadow.modulate = Color(0, 0, 0, 0.35)
    shadow.position = -PREVIEW_SIZE / 2 + Vector2(4, 7)
    holder.add_child(shadow)
    var icon := _ghost(tex, PREVIEW_SIZE)
    icon.position = -PREVIEW_SIZE / 2
    icon.pivot_offset = PREVIEW_SIZE / 2
    holder.add_child(icon)
    # nhấc lên + lắc lư nhẹ khi đang cầm
    icon.scale = Vector2.ONE * 0.8
    var t := icon.create_tween()
    t.tween_property(icon, "scale", Vector2.ONE * LIFT_SCALE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    var wob := icon.create_tween().set_loops()
    wob.tween_property(icon, "rotation", deg_to_rad(6), 0.18).set_trans(Tween.TRANS_SINE)
    wob.tween_property(icon, "rotation", deg_to_rad(-6), 0.36).set_trans(Tween.TRANS_SINE)
    wob.tween_property(icon, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
    return holder

## Gọi trong _can_drop_data khi thả được: viền sáng ô đích (xanh = ghép được, vàng = đổi chỗ / di chuyển).
func hover(cell: Control, will_merge: bool) -> void:
    if cell == _hover_cell:
        return
    _end_hover()
    _hover_cell = cell
    _hover_glow = Panel.new()
    _hover_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(1, 1, 1, 0.08)
    sb.border_color = MERGE_GLOW if will_merge else SWAP_GLOW
    sb.set_border_width_all(3)
    sb.set_corner_radius_all(9)
    _hover_glow.add_theme_stylebox_override("panel", sb)
    var r := cell.get_global_rect()
    _hover_glow.position = r.position
    _hover_glow.size = r.size
    _hover_glow.pivot_offset = r.size / 2
    add_child(_hover_glow)
    var t := _hover_glow.create_tween().set_loops()
    t.tween_property(_hover_glow, "scale", Vector2.ONE * 1.06, 0.25).set_trans(Tween.TRANS_SINE)
    t.tween_property(_hover_glow, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)

## Gọi đầu _drop_data (thả thành công): khỏi chạy hiệu ứng "bật về chỗ cũ".
func dropped() -> void:
    _dropped = true

func _notification(what: int) -> void:
    if what == NOTIFICATION_DRAG_END:
        _end_hover()
        if _source != null and is_instance_valid(_source):
            _source.modulate = Color.WHITE
            if not _dropped and _source_tex != null:
                # thả ra ngoài / chỗ không hợp lệ: món bay về ô cũ
                var from := get_viewport().get_mouse_position() - PREVIEW_SIZE / 2
                _fly(_source_tex, from, _center_rect(_source), 0.22, _source)
        _source = null
        _source_tex = null
        _dropped = false

# ------------------------------------------------------------------ sau khi thả

## Ghép thành công: món mới "nảy" lên ở ô đích + vòng sáng + vài hạt bắn ra. new_tex = hình món sau khi ghép.
func merge_pop(dest: Control, new_tex: Texture2D) -> void:
    var r := dest.get_global_rect()
    var g := _ghost(new_tex, r.size * 0.75)
    g.position = r.get_center() - g.size / 2
    g.pivot_offset = g.size / 2
    g.scale = Vector2.ONE * 0.4
    add_child(g)
    dest.modulate = Color(1, 1, 1, 0)
    var t := g.create_tween()
    t.tween_property(g, "scale", Vector2.ONE * 1.35, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(g, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
    t.tween_callback(func():
        if is_instance_valid(dest):
            dest.modulate = Color.WHITE
        g.queue_free())
    _ring(r.get_center(), r.size.x * 0.45)
    _sparks(r.get_center(), 8)

## Di chuyển sang ô trống: món trượt từ ô nguồn sang ô đích (thả xong dùng vị trí ngón tay làm điểm đầu).
func move(source: Control, dest: Control, tex: Texture2D, from_finger := true) -> void:
    var from := (get_viewport().get_mouse_position() - PREVIEW_SIZE / 2) if from_finger else _center_rect(source).position
    _fly(tex, from, _center_rect(dest), 0.16, dest)

## Đổi chỗ 2 món: món kéo bay vào ô đích, món ở đích trượt về ô nguồn.
## tex_moved = món vừa kéo (giờ nằm ở dest), tex_other = món bị đẩy (giờ nằm ở source).
func swap(source: Control, dest: Control, tex_moved: Texture2D, tex_other: Texture2D) -> void:
    move(source, dest, tex_moved, true)
    if tex_other != null:
        _fly(tex_other, _center_rect(dest).position, _center_rect(source), 0.2, source)

## Không làm được (vd. bàn đầy, không đủ năng lượng): lắc ô qua lại.
func shake(cell: Control, tex: Texture2D) -> void:
    var r := _center_rect(cell)
    var g := _ghost(tex, r.size)
    g.position = r.position
    add_child(g)
    cell.modulate = Color(1, 1, 1, 0)
    var t := g.create_tween()
    for dx in [7.0, -7.0, 5.0, -5.0, 0.0]:
        t.tween_property(g, "position:x", r.position.x + dx, 0.04)
    t.tween_callback(func():
        if is_instance_valid(cell):
            cell.modulate = Color.WHITE
        g.queue_free())

## Món mới sinh ra (nút TẠO NGUYÊN LIỆU): rơi nhẹ vào ô.
func spawn_pop(cell: Control, tex: Texture2D) -> void:
    var r := _center_rect(cell)
    var g := _ghost(tex, r.size)
    g.position = r.position - Vector2(0, 18)
    g.pivot_offset = r.size / 2
    g.scale = Vector2.ONE * 0.3
    g.modulate.a = 0.0
    add_child(g)
    cell.modulate = Color(1, 1, 1, 0)
    var t := g.create_tween().set_parallel()
    t.tween_property(g, "position", r.position, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
    t.tween_property(g, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(g, "modulate:a", 1.0, 0.1)
    t.chain().tween_callback(func():
        if is_instance_valid(cell):
            cell.modulate = Color.WHITE
        g.queue_free())

# ------------------------------------------------------------------ nội bộ

func _end_hover() -> void:
    if _hover_glow != null and is_instance_valid(_hover_glow):
        _hover_glow.queue_free()
    _hover_glow = null
    _hover_cell = null

func _ghost(tex: Texture2D, size_px: Vector2) -> TextureRect:
    var g := TextureRect.new()
    g.texture = tex
    g.mouse_filter = Control.MOUSE_FILTER_IGNORE
    g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    g.size = size_px
    return g

## Ô vuông chứa icon ở giữa ô (icon trong Button nhỏ hơn ô).
func _center_rect(cell: Control) -> Rect2:
    var r := cell.get_global_rect()
    var s := minf(r.size.x, r.size.y) * 0.8
    return Rect2(r.get_center() - Vector2(s, s) / 2, Vector2(s, s))

## Bóng bay từ from (góc trái-trên) tới rect đích; ô đích ẩn trong lúc bay rồi hiện lại.
func _fly(tex: Texture2D, from: Vector2, to: Rect2, dur: float, hide_cell: Control) -> void:
    var g := _ghost(tex, to.size)
    g.position = from
    g.pivot_offset = to.size / 2
    g.scale = Vector2.ONE * LIFT_SCALE
    add_child(g)
    if hide_cell != null:
        hide_cell.modulate = Color(1, 1, 1, 0)
    var t := g.create_tween().set_parallel()
    t.tween_property(g, "position", to.position, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    t.tween_property(g, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.chain().tween_callback(func():
        if hide_cell != null and is_instance_valid(hide_cell):
            hide_cell.modulate = Color.WHITE
        g.queue_free())

func _ring(center: Vector2, radius: float) -> void:
    var ring := Panel.new()
    ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0, 0, 0, 0)
    sb.border_color = MERGE_GLOW
    sb.set_border_width_all(4)
    sb.set_corner_radius_all(int(radius))
    ring.add_theme_stylebox_override("panel", sb)
    ring.size = Vector2(radius, radius) * 2
    ring.position = center - ring.size / 2
    ring.pivot_offset = ring.size / 2
    ring.scale = Vector2.ONE * 0.5
    add_child(ring)
    var t := ring.create_tween().set_parallel()
    t.tween_property(ring, "scale", Vector2.ONE * 1.6, 0.35).set_ease(Tween.EASE_OUT)
    t.tween_property(ring, "modulate:a", 0.0, 0.35)
    t.chain().tween_callback(ring.queue_free)

func _sparks(center: Vector2, count: int) -> void:
    for i in count:
        var p := ColorRect.new()
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        p.color = MERGE_GLOW if i % 2 == 0 else Color("#fff1a6")
        p.size = Vector2(5, 5)
        p.position = center - p.size / 2
        p.pivot_offset = p.size / 2
        add_child(p)
        var a := TAU * i / count + randf_range(-0.2, 0.2)
        var dist := randf_range(26.0, 40.0)
        var t := p.create_tween().set_parallel()
        t.tween_property(p, "position", p.position + Vector2(cos(a), sin(a)) * dist, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        t.tween_property(p, "rotation", randf_range(-3.0, 3.0), 0.4)
        t.tween_property(p, "modulate:a", 0.0, 0.4).set_ease(Tween.EASE_IN)
        t.chain().tween_callback(p.queue_free)
