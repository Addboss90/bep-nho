extends CanvasLayer
## Bé Nhi Anh nhắc mẹ đi nghỉ (acc2 21/12/2026).
## 2 bộ đếm độc lập:
##   A. không chạm/bấm/kéo gì trong idle_minutes phút  -> hiện popup
##   B. tổng thời gian chơi (chỉ tính lúc game đang mở, đang ở trên màn hình) đạt play_minutes phút -> hiện popup
## Cùng lúc đạt cả 2 thì chỉ 1 popup. Đóng popup không đụng gì tới game / dữ liệu.

## ===== CẤU HÌNH (đổi ở đây; muốn thử nhanh thì đặt idle_minutes = 0.1 tức 6 giây) =====
const REST_REMINDER_CONFIG := {
    "idle_minutes": 2.0,   # 22/12 chủ: nhắc sau vài phút
    "play_minutes": 5.0,
    "snooze_minutes": 3.0,   # nút "Nhắc lại sau"
    "enabled": true,
}
const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const LINE := "Mẹ buồn ngủ chưa ? Mẹ đi ngủ nha, ngủ sớm đẹp da"
## Ảnh bé: ưu tiên ảnh đã tách nền trong suốt (đặt file này vào là tự dùng), không có thì dùng ảnh cắt tạm từ intro.
const IMG_CUTOUT := "res://assets/characters/nhi_anh.png"
const IMG_FALLBACK := "res://assets/characters/nhi_anh_tam.png"
## 22/12 chủ vẽ: bé Nhi Anh ngái ngủ trên giường (cả cảnh phòng ngủ, đã bo góc). Có ảnh này thì dùng làm tranh lớn.
const IMG_SLEEP := "res://assets/characters/nhi_anh_ngu.png"

var idle_time := 0.0        # giây kể từ lần tương tác cuối
var play_time := 0.0        # giây chơi trong lần mở game này (không tính lúc nền / tắt)
var _next_play_at := 0.0    # mốc play_time sẽ nhắc tiếp
var _idle_fired := false    # đã nhắc vì rảnh tay -> chờ tương tác mới đếm lại
var _active := true         # false khi app xuống nền / mất focus
var _popup: Control
var _anim: Tween


func _ready() -> void:
    layer = 90
    process_mode = Node.PROCESS_MODE_ALWAYS
    _next_play_at = float(REST_REMINDER_CONFIG["play_minutes"]) * 60.0


func _input(e: InputEvent) -> void:
    # mọi tương tác (chuột, chạm, phím, cuộn, kéo) reset bộ đếm rảnh tay
    if e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch \
            or e is InputEventScreenDrag or e is InputEventKey or e is InputEventMagnifyGesture or e is InputEventPanGesture:
        idle_time = 0.0
        _idle_fired = false


func _notification(what: int) -> void:
    match what:
        NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
            _active = false
        NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
            _active = true
            idle_time = 0.0   # vừa quay lại game thì không nhắc ngay


func _process(delta: float) -> void:
    if not bool(REST_REMINDER_CONFIG["enabled"]) or not _active:
        return
    delta = minf(delta, 1.0)   # máy treo / chuyển app không làm nhảy giờ
    play_time += delta
    if is_showing():
        return
    idle_time += delta
    if not _idle_fired and idle_time >= float(REST_REMINDER_CONFIG["idle_minutes"]) * 60.0:
        _idle_fired = true
        show_popup()
    elif play_time >= _next_play_at:
        _next_play_at = play_time + float(REST_REMINDER_CONFIG["play_minutes"]) * 60.0
        show_popup()


func is_showing() -> bool:
    return _popup != null and is_instance_valid(_popup)


func show_popup() -> void:
    if is_showing():
        return   # không bao giờ 2 popup chồng nhau
    _popup = _build()
    add_child(_popup)


func _close(snooze: bool) -> void:
    if snooze:
        _next_play_at = play_time + float(REST_REMINDER_CONFIG["snooze_minutes"]) * 60.0
    elif play_time >= _next_play_at - 1.0:
        _next_play_at = play_time + float(REST_REMINDER_CONFIG["play_minutes"]) * 60.0
    idle_time = 0.0
    if _anim != null and _anim.is_valid():
        _anim.kill()
    if is_showing():
        _popup.queue_free()
    _popup = null


func _build() -> Control:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    var dim := ColorRect.new()
    dim.color = Color(0.05, 0.07, 0.12, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(center)
    var panel := PanelContainer.new()
    var vw := get_viewport().get_visible_rect().size.x if get_viewport() != null else 480.0
    panel.custom_minimum_size = Vector2(clampf(vw * 0.86, 260.0, 420.0), 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff3f6")
    sb.border_color = Color("#ff9ec0")
    sb.set_border_width_all(4)
    sb.set_corner_radius_all(26)
    sb.shadow_color = Color(0, 0, 0, 0.28)
    sb.shadow_size = 14
    sb.shadow_offset = Vector2(0, 6)
    sb.content_margin_left = 18
    sb.content_margin_right = 18
    sb.content_margin_top = 16
    sb.content_margin_bottom = 16
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)

    # bé Nhi Anh + tay vẫy + tim bay
    var sleep_scene := ResourceLoader.exists(IMG_SLEEP) and not Vai.con_trai()   # tranh ngủ là bé gái
    var stage := Control.new()
    var inner_w := panel.custom_minimum_size.x - 36.0
    stage.custom_minimum_size = Vector2(0, minf(inner_w * 430.0 / 512.0, 330.0) if sleep_scene else 190.0)
    box.add_child(stage)
    var path := IMG_SLEEP if sleep_scene else Vai.anh_be() if Vai.con_trai() else (IMG_CUTOUT if ResourceLoader.exists(IMG_CUTOUT) else IMG_FALLBACK)
    var girl := TextureRect.new()
    girl.texture = load(path) if ResourceLoader.exists(path) else null
    girl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    girl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    girl.size = Vector2(170, 190)
    stage.add_child(girl)
    var hand := Label.new()
    hand.text = "💤" if sleep_scene or Vai.con_trai() else "👋"
    hand.add_theme_font_size_override("font_size", 40)
    stage.add_child(hand)
    var hearts: Array = []
    for i in 3:
        var h := Label.new()
        h.text = "💗"
        h.add_theme_font_size_override("font_size", 20 + i * 4)
        h.modulate.a = 0.0
        stage.add_child(h)
        hearts.append(h)
    stage.resized.connect(func() -> void:
        if sleep_scene:
            girl.size = stage.size
            girl.pivot_offset = stage.size * 0.5
        girl.position = Vector2((stage.size.x - girl.size.x) * 0.5, 0)
        hand.position = girl.position + (Vector2(girl.size.x * 0.66, 14) if sleep_scene else Vector2(girl.size.x - 30, 40))
        hand.pivot_offset = Vector2(14, 40)
        for i in hearts.size():
            (hearts[i] as Label).position = girl.position + Vector2(-10 + i * 90, 120))
    # nhún + chớp mắt (dùng lại hiệu ứng avatar chung)
    var fx_script: Script = load("res://avatar_fx.gd")
    if fx_script != null and girl.texture != null and not sleep_scene:
        fx_script.call("attach", girl)
    if sleep_scene:
        # tranh thở nhẹ, chữ Zzz bay lên lắc lư
        var br := root.create_tween().set_loops()
        br.tween_property(girl, "scale", Vector2(1.015, 1.015), 1.6).set_trans(Tween.TRANS_SINE)
        br.tween_property(girl, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE)
        var zz := root.create_tween().set_loops()
        zz.tween_property(hand, "modulate:a", 1.0, 0.4).from(0.0)
        zz.parallel().tween_property(hand, "position:y", -2.0, 2.0).from(30.0)
        zz.tween_property(hand, "modulate:a", 0.0, 0.5)
    # vẫy tay + tim bay lên lặp lại
    _anim = root.create_tween().set_loops()
    _anim.tween_property(hand, "rotation", 0.5, 0.25).set_trans(Tween.TRANS_SINE)
    _anim.tween_property(hand, "rotation", -0.3, 0.3).set_trans(Tween.TRANS_SINE)
    _anim.tween_property(hand, "rotation", 0.5, 0.3).set_trans(Tween.TRANS_SINE)
    _anim.tween_property(hand, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
    _anim.tween_interval(0.6)
    for i in hearts.size():
        var h: Label = hearts[i]
        var ht := root.create_tween().set_loops()
        ht.tween_interval(0.5 + i * 0.7)
        ht.tween_property(h, "modulate:a", 1.0, 0.3)
        ht.parallel().tween_property(h, "position:y", 60.0, 1.4).from(120.0)
        ht.tween_property(h, "modulate:a", 0.0, 0.4)
        ht.tween_interval(0.8)

    # bong bóng thoại
    var bubble := PanelContainer.new()
    var bs := StyleBoxFlat.new()
    bs.bg_color = Color.WHITE
    bs.border_color = Color("#ffc2d6")
    bs.set_border_width_all(2)
    bs.set_corner_radius_all(18)
    bs.content_margin_left = 14
    bs.content_margin_right = 14
    bs.content_margin_top = 10
    bs.content_margin_bottom = 10
    bubble.add_theme_stylebox_override("panel", bs)
    box.add_child(bubble)
    var say := Label.new()
    say.text = Vai.t(LINE)
    say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    say.add_theme_font_size_override("font_size", 19)
    say.add_theme_color_override("font_color", Color("#b0446c"))
    bubble.add_child(say)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    box.add_child(row)
    row.add_child(_btn("Tiếp tục chơi", Color("#8fd3a8"), func() -> void: _close(false)))
    row.add_child(_btn("Đã hiểu", Color("#ff8fb6"), func() -> void: _close(false)))
    var later := _btn("Nhắc lại sau", Color("#cfd8e3"), func() -> void: _close(true))
    box.add_child(later)

    # hiện ra mềm
    panel.pivot_offset = Vector2(panel.custom_minimum_size.x * 0.5, 200)
    panel.scale = Vector2(0.85, 0.85)
    root.modulate.a = 0.0
    var t := root.create_tween().set_parallel()
    t.tween_property(root, "modulate:a", 1.0, 0.25)
    t.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    return root


func _btn(text: String, bg: Color, cb: Callable) -> Button:
    var b := Button.new()
    b.text = text
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.custom_minimum_size = Vector2(0, 46)
    b.add_theme_font_size_override("font_size", 16)
    b.add_theme_color_override("font_color", Color("#3a2430"))
    b.add_theme_color_override("font_hover_color", Color("#3a2430"))
    for st in ["normal", "hover", "pressed"]:
        var s := StyleBoxFlat.new()
        s.bg_color = bg if st == "normal" else (bg.lightened(0.12) if st == "hover" else bg.darkened(0.1))
        s.set_corner_radius_all(16)
        b.add_theme_stylebox_override(st, s)
    b.pressed.connect(cb)
    return b
