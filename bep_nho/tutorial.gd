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

## 21/12 tối (acc2): người hướng dẫn là bé NHI ANH, gọi người chơi là "mẹ" (game làm tặng vợ chủ).
## Bản mới dùng file đánh dấu mới -> ai đã xem hướng dẫn cũ vẫn được Nhi Anh chào lại một lần.
const DONE_PATH := "user://bep_nho_tutorial_nhianh_done"
const STEPS := [
    {"id": "intro", "tap": true, "text": "Chào mẹ, con là Nhi Anh, ba bắt con phải hướng dẫn cho mẹ cách chơi game này, giờ con sẽ hướng dẫn cho mẹ nhé!"},
    {"id": "intro2", "tap": true, "text": "Đây là quán cơm của nhà mình nè mẹ. Quán đang hư hết rồi, mình phải nấu ăn kiếm xu để sửa lại cho đẹp nha!"},
    {"id": "cook", "text": "Mẹ bấm NẤU ĂN để vào bếp nha!"},
    {"id": "spawn", "text": "Mẹ chạm vào cái MÁY ⚙ để lấy nguyên liệu nè (tốn 1 năng lượng)."},
    {"id": "merge", "text": "Hai món giống hệt nhau thì mẹ kéo chồng lên nhau để ghép thành món xịn hơn nha!"},
    {"id": "deliver", "text": "Khách đang chờ kìa mẹ! Mẹ kéo đúng món khách muốn thả vào thẻ của khách để nhận xu."},
    {"id": "home", "text": "Mẹ giỏi quá! Có xu rồi, mẹ bấm NHÀ HÀNG để về sửa quán nha."},
    {"id": "build", "text": "Mẹ bấm NHIỆM VỤ rồi bấm BẮT ĐẦU để sửa quán nè. Hết năng lượng thì mẹ bấm CHỒNG để bóc lột ba nha, hihi!"},
]
var _targets := {}
var _step := -1
var _root: Control
var _bubble: PanelContainer
var _text: Label
var _finger: Label
var _skip: Button
var _next: Button

var _saying := false
var _say_target: Control = null

func _on_next() -> void:
    if _saying:
        _saying = false
        _root.visible = false
        _skip.visible = true
        if _bob:
            _bob.kill()
        return
    if is_active():
        notify(String(STEPS[_step]["id"]))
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
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 10)
    _bubble.add_child(row)
    var face := TextureRect.new()
    face.texture = load("res://assets/guide_nhi_anh.svg")
    face.custom_minimum_size = Vector2(84, 84)
    face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    face.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(face)
    preload("res://avatar_fx.gd").attach(face)   # Nhi Anh nhún + chớp mắt
    var col := VBoxContainer.new()
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(col)
    var who := Label.new()
    who.text = "Nhi Anh"
    who.add_theme_font_size_override("font_size", 14)
    who.add_theme_color_override("font_color", Color("#e0507e"))
    who.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(who)
    _text = Label.new()
    _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _text.custom_minimum_size = Vector2(230, 0)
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
    var brow := HBoxContainer.new()
    brow.alignment = BoxContainer.ALIGNMENT_END
    col.add_child(brow)
    brow.add_child(_skip)
    _next = Button.new()
    _next.text = "Tiếp nha mẹ ▶"
    _next.custom_minimum_size = Vector2(120, 40)
    _next.add_theme_font_size_override("font_size", 15)
    var ns := StyleBoxFlat.new()
    ns.bg_color = Color("#ff86ad")
    ns.set_corner_radius_all(12)
    _next.add_theme_stylebox_override("normal", ns)
    _next.add_theme_stylebox_override("hover", ns)
    _next.add_theme_color_override("font_color", Color.WHITE)
    _next.pressed.connect(_on_next)
    brow.add_child(_next)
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
    _text.text = String(STEPS[_step]["text"])
    var tap: bool = bool(STEPS[_step].get("tap", false))
    _next.visible = tap
    _finger.visible = not tap
    _root.visible = true
    _place.call_deferred()

func _process(_d: float) -> void:
    if _saying and _root.visible:
        _place_at(_say_target)
    elif is_active() and _root.visible:
        _place()

## Đặt ngón tay ngay dưới mục tiêu, bong bóng phía trên/dưới tuỳ chỗ trống.
func _place() -> void:
    if not is_active():
        return
    _place_at(_targets.get(STEPS[_step]["id"]))

## Nhi Anh nói 1 câu ngoài hướng dẫn chính (vd. có quà chờ). Bấm "Tiếp" để tắt.
func say(text: String, target: Control = null) -> void:
    if is_active():
        return
    _saying = true
    _say_target = target
    _text.text = text
    _next.visible = true
    _skip.visible = false
    _finger.visible = target != null
    _root.visible = true
    if _bob:
        _bob.kill()
    _place_at.call_deferred(target)

func _place_at(t: Variant) -> void:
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
    _bubble.reset_size()
    var bsize := _bubble.size
    if bsize.x > vp.x - 16:
        _bubble.size.x = vp.x - 16
        bsize = _bubble.size
    var by := r.position.y - bsize.y - 12
    if by < 10:
        by = minf(r.end.y + 56, vp.y - bsize.y - 10)
    _bubble.position = Vector2(clampf(r.position.x + r.size.x / 2 - bsize.x / 2, 8, vp.x - bsize.x - 8), by)
