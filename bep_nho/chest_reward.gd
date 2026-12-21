extends CanvasLayer
## Rương thưởng khi lên cấp bếp (acc3 viết, file riêng).
## open(level) -> màn tối + rương rung rinh "Chạm để mở" -> chạm: rương nảy, bật nắp, hiện phần thưởng
## (xu, năng lượng, 0-2 món, chuỗi mới mở khoá) -> nút NHẬN -> phát rewards_claimed(rewards).
## Lên nhiều cấp liền: các rương xếp hàng, mở lần lượt. Phần thưởng cố định theo cấp (rewards_for), không ngẫu nhiên,
## nên lưu/nạp giữa chừng không bị "quay lại để đổi quà".
##
## Gắn (xem README_CHEST_REWARD.md):
##   var chest = preload("res://chest_reward.gd").new()
##   add_child(chest)
##   chest.rewards_claimed.connect(_on_chest_claimed)
##   chest.open(kitchen_level)          # ngay sau khi kitchen_level tăng

signal rewards_claimed(rewards: Dictionary)

const Chains = preload("res://merge_chains.gd")
const CHEST_ICON := "res://assets/chains/chest.svg"
const CHEST_OPEN_ICON := "res://assets/chains/chest_open.svg"

var _queue: Array[int] = []
var _level := 0
var _rewards := {}
var _opened := false
var _root: Control
var _chest: TextureRect
var _chest_fallback: Label
var _title: Label
var _hint: Label
var _list: VBoxContainer
var _claim: Button
var _idle_tween: Tween

func _init() -> void:
    layer = 50
    _build()
    _root.visible = false

## Phần thưởng của rương cấp bếp level (level >= 2).
static func rewards_for(level: int) -> Dictionary:
    var lv := maxi(2, level)
    var items := []
    var unlocked := Chains.kinds_unlocked_at(lv)
    if not unlocked.is_empty():
        items.append({"kind": int(unlocked[0]), "tier": 2})          # món mẫu của chuỗi vừa mở
    else:
        var kinds := Chains.unlocked_kinds(lv)
        items.append({"kind": int(kinds[(lv * 3) % kinds.size()]), "tier": 2})
    if lv % 3 == 0:
        var kinds2 := Chains.unlocked_kinds(lv)
        items.append({"kind": int(kinds2[(lv * 5 + 1) % kinds2.size()]), "tier": 3})
    return {"level": lv, "coins": 20 + 10 * lv, "energy": mini(5 + lv, 25), "items": items, "unlocked": unlocked}

func open(level: int) -> void:
    _queue.append(level)
    if not _root.visible:
        _next()

func is_open() -> bool:
    return _root.visible

func pending_count() -> int:
    return _queue.size() + (1 if _root.visible else 0)

## Lưu các rương chưa nhận (để tắt game giữa chừng không mất). set_state mở lại.
func get_state() -> Array:
    var out: Array = []
    if _root.visible:
        out.append(_level)
    out.append_array(_queue)
    return out

func set_state(state: Variant) -> void:
    if not (state is Array):
        return
    for v in state:
        if int(v) >= 2 and int(v) <= 999:
            open(int(v))

## Mở rương ngay (dùng cho test / nút "Mở"); bình thường người chơi chạm rương.
func tap_chest() -> void:
    if not _root.visible or _opened:
        return
    _opened = true
    if _idle_tween:
        _idle_tween.kill()
    _hint.text = ""
    var tw := create_tween()
    tw.tween_property(_chest_node(), "scale", Vector2(1.25, 0.8), 0.08)
    tw.tween_property(_chest_node(), "scale", Vector2(0.9, 1.2), 0.08)
    tw.tween_property(_chest_node(), "scale", Vector2.ONE, 0.1)
    tw.tween_callback(_reveal)

## Nhận quà (nút NHẬN gọi). Phát tín hiệu rồi mở rương kế tiếp nếu còn.
func claim() -> void:
    if not _root.visible or not _opened:
        return
    var r := _rewards
    _root.visible = false
    rewards_claimed.emit(r)
    if not _queue.is_empty():
        _next.call_deferred()

func _next() -> void:
    if _queue.is_empty():
        return
    _level = _queue.pop_front()
    _rewards = rewards_for(_level)
    _opened = false
    _title.text = "LÊN CẤP BẾP %d!" % _level
    _hint.text = "Chạm rương để mở"
    for c in _list.get_children():
        c.queue_free()
    _claim.visible = false
    _set_chest_icon(false)
    _root.visible = true
    var node := _chest_node()
    node.scale = Vector2.ONE
    node.rotation = 0.0
    _idle_tween = create_tween().set_loops()
    _idle_tween.tween_property(node, "rotation", 0.08, 0.35)
    _idle_tween.tween_property(node, "rotation", -0.08, 0.35)

func _reveal() -> void:
    _chest_node().rotation = 0.0
    _set_chest_icon(true)
    var r := _rewards
    _add_line("+%d xu" % int(r["coins"]), null)
    _add_line("⚡  +%d năng lượng" % int(r["energy"]), null)
    for it in r["items"]:
        _add_line("%s (cấp %d)" % [Chains.name_of(int(it["kind"]), int(it["tier"])), int(it["tier"])], Chains.icon(int(it["kind"]), int(it["tier"])))
    for k in r["unlocked"]:
        _add_line("🔓  Mở chuỗi mới: %s" % Chains.chain_name(int(k)), null)
    var i := 0
    for line in _list.get_children():
        line.modulate.a = 0.0
        var tw := create_tween()
        tw.tween_interval(0.12 * i)
        tw.tween_property(line, "modulate:a", 1.0, 0.18)
        i += 1
    _claim.visible = true

func _add_line(text: String, icon: Texture2D) -> void:
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 8)
    if icon != null:
        var t := TextureRect.new()
        t.texture = icon
        t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        t.custom_minimum_size = Vector2(30, 30)
        row.add_child(t)
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", 17)
    l.add_theme_color_override("font_color", Color("#fff2d8"))
    row.add_child(l)
    _list.add_child(row)

func _chest_node() -> Control:
    return _chest if _chest.texture != null else _chest_fallback

func _set_chest_icon(open_lid: bool) -> void:
    var path := CHEST_OPEN_ICON if open_lid else CHEST_ICON
    _chest.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
    _chest.visible = _chest.texture != null
    _chest_fallback.visible = _chest.texture == null
    _chest_fallback.text = "🎉" if open_lid else "🎁"

func _build() -> void:
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.72)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(center)
    var card := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#2b2340")
    sb.set_corner_radius_all(20)
    sb.border_color = Color("#f4d35e")
    sb.set_border_width_all(3)
    sb.content_margin_left = 22
    sb.content_margin_right = 22
    sb.content_margin_top = 18
    sb.content_margin_bottom = 18
    card.add_theme_stylebox_override("panel", sb)
    card.custom_minimum_size = Vector2(300, 0)
    center.add_child(card)
    var col := VBoxContainer.new()
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_theme_constant_override("separation", 10)
    card.add_child(col)
    _title = Label.new()
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title.add_theme_font_size_override("font_size", 24)
    _title.add_theme_color_override("font_color", Color("#ffe4a3"))
    col.add_child(_title)
    var holder := CenterContainer.new()
    holder.custom_minimum_size = Vector2(0, 120)
    col.add_child(holder)
    _chest = TextureRect.new()
    _chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _chest.custom_minimum_size = Vector2(110, 110)
    _chest.pivot_offset = Vector2(55, 55)
    _chest.mouse_filter = Control.MOUSE_FILTER_STOP
    _chest.gui_input.connect(_on_chest_input)
    holder.add_child(_chest)
    _chest_fallback = Label.new()
    _chest_fallback.add_theme_font_size_override("font_size", 72)
    _chest_fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _chest_fallback.custom_minimum_size = Vector2(110, 110)
    _chest_fallback.pivot_offset = Vector2(55, 55)
    _chest_fallback.mouse_filter = Control.MOUSE_FILTER_STOP
    _chest_fallback.gui_input.connect(_on_chest_input)
    holder.add_child(_chest_fallback)
    _hint = Label.new()
    _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _hint.add_theme_font_size_override("font_size", 14)
    _hint.add_theme_color_override("font_color", Color("#b9c6d3"))
    col.add_child(_hint)
    _list = VBoxContainer.new()
    _list.add_theme_constant_override("separation", 6)
    col.add_child(_list)
    _claim = Button.new()
    _claim.text = "NHẬN"
    _claim.custom_minimum_size = Vector2(0, 50)
    _claim.add_theme_font_size_override("font_size", 18)
    _claim.add_theme_color_override("font_color", Color("#241a12"))
    var bs := StyleBoxFlat.new()
    bs.bg_color = Color("#f1b85b")
    bs.set_corner_radius_all(14)
    _claim.add_theme_stylebox_override("normal", bs)
    var bh := bs.duplicate()
    bh.bg_color = Color("#f6c979")
    _claim.add_theme_stylebox_override("hover", bh)
    _claim.pressed.connect(claim)
    col.add_child(_claim)

func _on_chest_input(event: InputEvent) -> void:
    if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
        tap_chest()
