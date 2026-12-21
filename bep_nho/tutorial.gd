extends CanvasLayer
## Hướng dẫn chơi lần đầu (acc3 viết, file riêng). 3 bước, mỗi bước có bong bóng chữ + ngón tay nhún chỉ vào chỗ cần chạm:
##   1. "Chạm MÁY để lấy nguyên liệu"         -> xong khi main.gd gọi notify("spawn")
##   2. "Kéo 2 món GIỐNG NHAU chồng lên nhau"  -> xong khi notify("merge")
##   3. "Kéo món vào KHÁCH để giao"            -> xong khi notify("deliver")
## Xong cả 3 (hoặc bấm "Bỏ qua") thì ghi user://bep_nho_tutorial_done và không hiện lại.
## Không chặn thao tác: lớp phủ trong suốt với chuột/chạm (mouse_filter IGNORE), chỉ nút Bỏ qua nhận chạm.
##
## Gắn (xem README_TUTORIAL.md):
##   var tut = preload("res://tutorial.gd").new()
##   add_child(tut)
##   tut.start({"spawn": cells[0], "merge": grid, "deliver": orders})   # Control để chỉ vào cho từng bước
##   tut.notify("spawn") / notify("merge") / notify("deliver")       # ở chỗ tương ứng trong main.gd

signal finished

const DONE_PATH := "user://bep_nho_tutorial_done"
const STEPS := [
    {"id": "spawn", "text": "Chạm vào MÁY ⚙ để lấy nguyên liệu (tốn 1 năng lượng)."},
    {"id": "merge", "text": "Kéo 2 món GIỐNG NHAU, CÙNG CẤP chồng lên nhau để ghép thành món mới."},
    {"id": "deliver", "text": "Khách đang chờ! Kéo đúng món khách cần thả vào thẻ khách để nhận xu."},
]

var _targets := {}
var _step := -1
var _root: Control
var _bubble: PanelContainer
var _text: Label
var _finger: Label
var _skip: Button
var _bob: Tween

func _init() -> void:
    layer = 30
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.visible = false
    add_child(_root)
    _bubble = PanelContainer.new()
    _bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff4dc")
    sb.set_corner_radius_all(14)
    sb.border_color = Color("#f1b85b")
    sb.set_border_width_all(3)
    sb.content_margin_left = 12
    sb.content_margin_right = 12
    sb.content_margin_top = 8
    sb.content_margin_bottom = 8
    _bubble.add_theme_stylebox_override("panel", sb)
    _root.add_child(_bubble)
    var col := VBoxContainer.new()
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble.add_child(col)
    _text = Label.new()
    _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _text.custom_minimum_size = Vector2(240, 0)
    _text.add_theme_font_size_override("font_size", 15)
    _text.add_theme_color_override("font_color", Color("#2b2208"))
    _text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(_text)
    _skip = Button.new()
    _skip.text = "Bỏ qua hướng dẫn"
    _skip.flat = true
    _skip.add_theme_font_size_override("font_size", 14)
    _skip.custom_minimum_size = Vector2(0, 40)
    _skip.add_theme_color_override("font_color", Color("#8a6a2a"))
    _skip.size_flags_horizontal = Control.SIZE_SHRINK_END
    _skip.pressed.connect(skip)
    col.add_child(_skip)
    _finger = Label.new()
    _finger.text = "👆"
    _finger.add_theme_font_size_override("font_size", 40)
    _finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_finger)

static func is_done() -> bool:
    return FileAccess.file_exists(DONE_PATH)

## targets: {"spawn": Control, "merge": Control, "deliver": Control}. Không làm gì nếu đã xong trước đó.
func start(targets: Dictionary) -> void:
    if is_done():
        return
    _targets = targets
    _step = 0
    _show_step()

func is_active() -> bool:
    return _step >= 0 and _step < STEPS.size()

func current_step() -> String:
    return STEPS[_step]["id"] if is_active() else ""

## Báo đã làm một việc. Đúng bước đang hướng dẫn thì sang bước kế.
func notify(event_id: String) -> void:
    if not is_active() or STEPS[_step]["id"] != event_id:
        return
    _step += 1
    if _step >= STEPS.size():
        _finish()
    else:
        _show_step()

func skip() -> void:
    _finish()

func _finish() -> void:
    _step = STEPS.size()
    _root.visible = false
    if _bob:
        _bob.kill()
    var f := FileAccess.open(DONE_PATH, FileAccess.WRITE)
    if f != null:
        f.store_string("1")
    finished.emit()

func _show_step() -> void:
    _text.text = "Bước %d/%d · %s" % [_step + 1, STEPS.size(), STEPS[_step]["text"]]
    _root.visible = true
    _place.call_deferred()

func _process(_d: float) -> void:
    if is_active() and _root.visible:
        _place()

## Đặt ngón tay ngay dưới mục tiêu, bong bóng phía trên/dưới tuỳ chỗ trống.
func _place() -> void:
    if not is_active():
        return
    var t: Variant = _targets.get(STEPS[_step]["id"])
    var vp := _root.get_viewport_rect().size
    var r := Rect2(vp / 2.0, Vector2.ZERO)
    if t is Control and is_instance_valid(t) and t.is_inside_tree():
        r = (t as Control).get_global_rect()
    var finger_pos := Vector2(r.position.x + r.size.x * 0.5 - 16, r.end.y - 10)
    if finger_pos.y > vp.y - 60:
        finger_pos.y = r.position.y - 50
    if _bob == null or not _bob.is_valid():
        _finger.position = finger_pos
        _bob = create_tween().set_loops()
        _bob.tween_property(_finger, "position:y", finger_pos.y - 14, 0.4).set_trans(Tween.TRANS_SINE)
        _bob.tween_property(_finger, "position:y", finger_pos.y, 0.4).set_trans(Tween.TRANS_SINE)
    else:
        _finger.position.x = finger_pos.x
    var bsize := _bubble.get_combined_minimum_size()
    var by := r.position.y - bsize.y - 12
    if by < 10:
        by = minf(r.end.y + 56, vp.y - bsize.y - 10)
    _bubble.position = Vector2(clampf(r.position.x + r.size.x / 2 - bsize.x / 2, 8, vp.x - bsize.x - 8), by)
