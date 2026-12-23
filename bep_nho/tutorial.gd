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
const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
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
var _finger: TextureRect     # bàn tay vẽ (assets/tut_hand.svg), đầu ngón trỏ = điểm chạm
var _ripple: Control         # vòng sóng toả ra ở chỗ chạm
var _hand_t := 0.0           # đồng hồ hoạt cảnh tay
## 22/12 chủ: tay to, đẹp, chỉ ĐÚNG mục tiêu. Đầu ngón trỏ trong ảnh 128x168 ở (52,6).
const HAND_SIZE := Vector2(76, 100)
const HAND_TIP := Vector2(52.0 / 128.0 * 76.0, 6.0 / 168.0 * 100.0)
const HAND_TILT := -0.32      # nghiêng nhẹ cho tự nhiên (rad)
const TAP_CYCLE := 1.3        # giây / 1 lần chạm
const DRAG_CYCLE := 2.2       # giây / 1 lần kéo
var _tip_pos := Vector2.ZERO
var _press := 0.0             # 0 = nhấc, 1 = ấn xuống
var _ring := -1.0             # tuổi vòng sóng (<0 = không vẽ)
var _ring_at := Vector2.ZERO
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
    face.texture = load(Vai.anh_huong_dan())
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
    who.text = Vai.ten_be()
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
    _next.text = Vai.t("Tiếp nha mẹ ▶")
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
    _ripple = Control.new()
    _ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _ripple.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _ripple.draw.connect(_draw_ripple)
    _root.add_child(_ripple)
    _finger = TextureRect.new()
    _finger.texture = load("res://assets/tut_hand.svg")
    _finger.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _finger.stretch_mode = TextureRect.STRETCH_SCALE
    _finger.size = HAND_SIZE
    _finger.pivot_offset = HAND_TIP
    _finger.rotation = HAND_TILT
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
    _text.text = Vai.t(String(STEPS[_step]["text"]))
    var tap: bool = bool(STEPS[_step].get("tap", false))
    _next.visible = tap
    _finger.visible = not tap
    _hand_t = 0.0
    _root.visible = true
    _place.call_deferred()

func _process(_d: float) -> void:
    _hand_t += _d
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

func _ok(c: Variant) -> bool:
    return c is Control and is_instance_valid(c) and (c as Control).is_inside_tree() and (c as Control).is_visible_in_tree()

## Mục tiêu có thể là: Control (chạm vào giữa), hoặc Callable trả về Control / {"from": Control, "to": Control} (kéo).
func _place_at(t: Variant) -> void:
    var vp := _root.get_viewport_rect().size
    if t is Callable:
        t = (t as Callable).call()
    var from: Variant = null
    var to: Variant = t
    if t is Dictionary:
        from = (t as Dictionary).get("from")
        to = (t as Dictionary).get("to")
    var r := Rect2(vp / 2.0, Vector2.ZERO)
    if _ok(to):
        r = (to as Control).get_global_rect()
    var dst := r.get_center()
    if _ok(from):
        var fr := (from as Control).get_global_rect()
        r = r.merge(fr)
        _animate_drag(fr.get_center(), dst)
    else:
        _animate_tap(dst)
    _ripple.queue_redraw()
    _bubble.reset_size()
    var bsize := _bubble.size
    if bsize.x > vp.x - 16:
        _bubble.size.x = vp.x - 16
        bsize = _bubble.size
    _bubble.position = _cho_trong(bsize, r, vp)

## 1-a 23/12: chọn chỗ đặt bong bóng ít che nhất. Phải tránh: mục tiêu, đường tay đi; nên tránh: các thẻ khách và nút (targets "tranh").
## Bong bóng giữ nguyên chỗ cũ khi chỗ đó vẫn tốt, để không nhảy qua lại lúc tay đang diễn.
var _cho_cu := Vector2(-1, -1)
var _cho_buoc := -2
func _cho_trong(b: Vector2, r: Rect2, vp: Vector2) -> Vector2:
    var tay := r.grow(8)
    if _finger.visible:
        tay = tay.merge(Rect2(r.position, Vector2(r.size.x + HAND_SIZE.x, r.size.y)))
        if _dir(r.get_center()) < 0.0:
            tay = tay.merge(Rect2(r.position - Vector2(0, HAND_SIZE.y), r.size))
        else:
            tay = tay.merge(Rect2(r.position, r.size + Vector2(0, HAND_SIZE.y)))
    var ne: Array[Rect2] = []
    for c in _targets.get("tranh", []):
        if _ok(c):
            ne.append((c as Control).get_global_rect())
    var x := clampf(r.get_center().x - b.x / 2, 8, maxf(8, vp.x - b.x - 8))
    var nhat := Vector2(x, 10)
    var it := INF
    var y := 10.0
    while y <= vp.y - b.y - 10:
        var d := _diem(Rect2(Vector2(x, y), b), tay, ne)
        if d < it:
            it = d
            nhat = Vector2(x, y)
        y += 12.0
    if _cho_buoc == _step and _cho_cu.x >= 0 and _diem(Rect2(_cho_cu, b), tay, ne) <= it + 400.0:
        return _cho_cu
    _cho_buoc = _step
    _cho_cu = nhat
    return nhat

## Điểm phạt: che mục tiêu / tay nặng gấp 10 che thẻ khách; bằng nhau thì chọn chỗ gần mục tiêu.
func _diem(o: Rect2, tay: Rect2, ne: Array[Rect2]) -> float:
    var d := o.intersection(tay).get_area() * 10.0 + absf(o.get_center().y - tay.get_center().y) * 0.5
    for q in ne:
        d += o.intersection(q).get_area()
    return d

## Chạm: tay lướt tới, ấn xuống đúng giữa mục tiêu (toả vòng sóng), nhấc lên, lặp lại.
func _animate_tap(dst: Vector2) -> void:
    var k := fmod(_hand_t, TAP_CYCLE) / TAP_CYCLE
    var lift := 0.0
    if k < 0.35:
        lift = 1.0 - _ease(k / 0.35)          # bay tới
        _press = 0.0
    elif k < 0.5:
        lift = 0.0                            # ấn
        _press = (k - 0.35) / 0.15
        if _ring < 0.0 or _ring > 0.6:
            _ring = 0.0
            _ring_at = dst
    elif k < 0.62:
        _press = 1.0 - (k - 0.5) / 0.12       # thả
    else:
        _press = 0.0
        lift = _ease((k - 0.62) / 0.38) * 0.4
    _set_hand(dst + Vector2(26, 34) * lift * _dir(dst))

## Kéo: ấn ở món A, kéo sang B (món/khách), thả ra -> vòng sóng ở B.
func _animate_drag(src: Vector2, dst: Vector2) -> void:
    var k := fmod(_hand_t, DRAG_CYCLE) / DRAG_CYCLE
    var p := src
    if k < 0.15:
        p = src + Vector2(24, 30) * (1.0 - _ease(k / 0.15)) * _dir(src)
        _press = 0.0
    elif k < 0.25:
        _press = (k - 0.15) / 0.1
    elif k < 0.7:
        _press = 1.0
        p = src.lerp(dst, _ease((k - 0.25) / 0.45))
    elif k < 0.8:
        p = dst
        _press = 1.0 - (k - 0.7) / 0.1
        if _ring < 0.0 or _ring > 0.6:
            _ring = 0.0
            _ring_at = dst
    else:
        p = dst
        _press = 0.0
        _finger.modulate.a = 1.0 - (k - 0.8) / 0.2
        _set_hand(p, false)
        return
    _finger.modulate.a = 1.0
    _set_hand(p, false)

func _set_hand(tip: Vector2, reset_alpha: bool = true) -> void:
    if reset_alpha:
        _finger.modulate.a = 1.0
    _tip_pos = tip
    _finger.position = tip - HAND_TIP
    # sát đáy màn hình: lật tay chỉ từ trên xuống cho khỏi lòi ra ngoài
    _finger.rotation = HAND_TILT + (PI if _dir(tip) < 0.0 else 0.0)
    _finger.scale = Vector2.ONE * (1.0 - 0.12 * _press)
    if _ring >= 0.0:
        _ring += get_process_delta_time()
        if _ring > 0.7:
            _ring = -1.0

func _dir(at: Vector2) -> float:
    return -1.0 if at.y + HAND_SIZE.y * 0.85 > _root.get_viewport_rect().size.y else 1.0

func _ease(x: float) -> float:
    var v := clampf(x, 0.0, 1.0)
    return v * v * (3.0 - 2.0 * v)

func _draw_ripple() -> void:
    if not _finger.visible:
        return
    if _press > 0.05:
        _ripple.draw_circle(_tip_pos, 10.0 + 6.0 * _press, Color(1, 1, 1, 0.45 * _press))
    if _ring >= 0.0:
        var a := _ring / 0.7
        _ripple.draw_arc(_ring_at, 14.0 + 40.0 * a, 0, TAU, 40, Color(1.0, 0.85, 0.3, 1.0 - a), 5.0 * (1.0 - a) + 1.0, true)
        _ripple.draw_arc(_ring_at, 8.0 + 22.0 * a, 0, TAU, 32, Color(1, 1, 1, 0.8 * (1.0 - a)), 3.0, true)
