extends PanelContainer
## Thanh tiến trình bếp + bản đồ cấp (acc3 viết, file riêng).
## Thanh: "Bếp cấp N" + thanh đầy dần theo số đơn đã giao trong cấp + "Còn K đơn → 🎁 cấp N+1".
## Chạm thanh -> bản đồ cấp: các mốc từ cấp 1 tới cấp hiện tại + 4, mỗi mốc ghi phần thưởng rương, chuỗi ghép và
## máy tạo mới mở; mốc đã qua có dấu ✔, mốc hiện tại sáng viền vàng.
##
## Gắn (xem README_LEVEL_MAP.md):
##   var level_bar = preload("res://level_map.gd").new()
##   layout.add_child(level_bar)                    # dưới hàng năng lượng/xu
##   level_bar.set_progress(kitchen_level, orders_on_level, ORDERS_PER_LEVEL)   # gọi trong _refresh()

signal map_opened

const Chains = preload("res://merge_chains.gd")
const Chest = preload("res://chest_reward.gd")
const Gens = preload("res://generator_tile.gd")
const AHEAD := 4
const BEHIND := 8          # số cấp đã qua còn hiện trên bản đồ

var _level := 1
var _done := 0
var _need := 4
var _title: Label
var _bar: ProgressBar
var _next: Label
var _popup: CanvasLayer
var _popup_list: VBoxContainer

func _init() -> void:
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.12, 0.08, 0.05, 0.66)
    sb.set_corner_radius_all(12)
    sb.content_margin_left = 10
    sb.content_margin_right = 10
    sb.content_margin_top = 6
    sb.content_margin_bottom = 6
    add_theme_stylebox_override("panel", sb)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 3)
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(col)
    var top := HBoxContainer.new()
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(top)
    _title = _label("", 14, Color("#ffe4a3"))
    _title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(_title)
    _next = _label("", 14, Color("#e6edf4"))
    top.add_child(_next)
    _bar = ProgressBar.new()
    _bar.show_percentage = false
    _bar.custom_minimum_size = Vector2(0, 12)
    _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color("#1a2130")
    bg.set_corner_radius_all(6)
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color("#f1b85b")
    fill.set_corner_radius_all(6)
    _bar.add_theme_stylebox_override("background", bg)
    _bar.add_theme_stylebox_override("fill", fill)
    col.add_child(_bar)
    gui_input.connect(_on_input)
    _redraw()

## level: cấp bếp; done: số đơn đã giao trong cấp; need: số đơn cần để lên cấp.
func set_progress(level: int, done: int, need: int) -> void:
    var leveled := level > _level
    _level = maxi(1, level)
    _need = maxi(1, need)
    _done = clampi(done, 0, _need)
    _redraw()
    if leveled and is_inside_tree():
        var tw := create_tween()
        tw.tween_property(self, "modulate", Color(1.4, 1.3, 0.9), 0.12)
        tw.tween_property(self, "modulate", Color.WHITE, 0.3)

## Mô tả các mốc (dùng cho bản đồ và cho test): [{level, text, state: "done"|"now"|"next"}]
func milestones() -> Array:
    var out := []
    # acc3 21/12 (soát lỗi 2 #1): chỉ tạo cửa sổ quanh cấp hiện tại, cấp rất cao không treo game.
    for lv in range(maxi(1, _level - BEHIND), _level + AHEAD + 1):
        var parts := []
        if lv >= 2:
            var r := Chest.rewards_for(lv)
            parts.append("🎁 %d xu, %d năng lượng" % [int(r["coins"]), int(r["energy"])])
        for k in Chains.kinds_unlocked_at(lv):
            parts.append("🔓 chuỗi %s" % Chains.chain_name(int(k)))
        for g in Gens.DEFAULT_LAYOUT:
            if int(g["unlock"]) == lv:
                var names := []
                for k2 in g["kinds"]:
                    names.append(Chains.chain_name(int(k2)))
                parts.append("⚙ máy %s" % ", ".join(names))
        if parts.is_empty():
            parts.append("Bắt đầu mở bếp")
        out.append({"level": lv, "text": " · ".join(parts), "state": "done" if lv < _level else ("now" if lv == _level else "next")})
    return out

func open_map() -> void:
    if _popup == null:
        _build_popup()
    for c in _popup_list.get_children():
        c.queue_free()
    for m in milestones():
        _popup_list.add_child(_milestone_row(m))
    _popup.visible = true
    map_opened.emit()

func close_map() -> void:
    if _popup != null:
        _popup.visible = false

func _redraw() -> void:
    _title.text = "🍳 Bếp cấp %d" % _level
    _bar.max_value = _need
    _bar.value = _done
    var left := _need - _done
    _next.text = "Còn %d đơn → 🎁 cấp %d" % [left, _level + 1]

func _on_input(event: InputEvent) -> void:
    if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
        open_map()

func _milestone_row(m: Dictionary) -> Control:
    var p := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    var state: String = m["state"]
    sb.bg_color = Color("#2f3a4f") if state != "done" else Color("#243028")
    sb.set_corner_radius_all(10)
    sb.content_margin_left = 10
    sb.content_margin_right = 10
    sb.content_margin_top = 6
    sb.content_margin_bottom = 6
    if state == "now":
        sb.border_color = Color("#f4d35e")
        sb.set_border_width_all(2)
    p.add_theme_stylebox_override("panel", sb)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    p.add_child(row)
    var mark := "✔" if state == "done" else ("▶" if state == "now" else "·")
    var lv := _label("%s Cấp %d" % [mark, int(m["level"])], 14, Color("#ffe4a3") if state != "done" else Color("#9fd1a8"))
    lv.custom_minimum_size = Vector2(78, 0)
    row.add_child(lv)
    var t := _label(m["text"], 12, Color("#dfe7ee") if state != "next" else Color("#9aa7b5"))
    t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    row.add_child(t)
    return p

func _build_popup() -> void:
    _popup = CanvasLayer.new()
    _popup.layer = 40
    _popup.visible = false
    add_child(_popup)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _popup.add_child(root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.65)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
            close_map())
    root.add_child(dim)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
        margin.add_theme_constant_override(side, 22 if side in ["margin_left", "margin_right"] else 70)
    margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(margin)
    var card := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#1d2536")
    sb.set_corner_radius_all(18)
    sb.border_color = Color("#f1b85b")
    sb.set_border_width_all(2)
    sb.content_margin_left = 14
    sb.content_margin_right = 14
    sb.content_margin_top = 12
    sb.content_margin_bottom = 12
    card.add_theme_stylebox_override("panel", sb)
    margin.add_child(card)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    card.add_child(col)
    var head := _label("HÀNH TRÌNH BẾP NHỎ", 20, Color("#ffe4a3"))
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(head)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)
    _popup_list = VBoxContainer.new()
    _popup_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _popup_list.add_theme_constant_override("separation", 6)
    scroll.add_child(_popup_list)
    var close := Button.new()
    close.text = "ĐÓNG"
    close.custom_minimum_size = Vector2(0, 46)
    close.add_theme_font_size_override("font_size", 16)
    close.pressed.connect(close_map)
    col.add_child(close)

func _label(text: String, size_px: int, color: Color) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size_px)
    l.add_theme_color_override("font_color", color)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l
