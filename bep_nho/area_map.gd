extends CanvasLayer
## Bản đồ các khu (acc3 22/12/2026, vợ chủ yêu cầu): khu đã xong (nút Xem), khu đang xây (thanh %), khu đã khóa.
## Ảnh khu = chính hình vẽ TownScene của town.gd ở chế độ xem trước.

signal view_area(index: int)
signal enter_area(index: int)   # vào bên trong khu đã xong

const Town = preload("res://town.gd")
const TEAL := Color("#2a9aa0")
const INK := Color("#8a4a2a")

var _town: Node
var _root: Control
var _list: VBoxContainer
var _scroll: ScrollContainer


func _init() -> void:
    layer = 22


func setup(town: Node) -> void:
    _town = town
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var bg := ColorRect.new()
    bg.color = Color("#45aaa6")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(bg)
    var v := VBoxContainer.new()
    v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
    v.offset_top = 30
    v.add_theme_constant_override("separation", 10)
    _root.add_child(v)
    var head := _label("Bản đồ các khu", 26, Color.WHITE)
    v.add_child(head)
    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    v.add_child(_scroll)
    _list = VBoxContainer.new()
    _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _list.add_theme_constant_override("separation", 14)
    _scroll.add_child(_list)
    var b := _button("Đóng", Color("#3fae3a"), 24)
    b.custom_minimum_size = Vector2(200, 58)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    b.pressed.connect(close)
    v.add_child(b)


func is_open() -> bool:
    return _root != null and _root.visible


func close() -> void:
    _root.visible = false
    _clear()   # không giữ 8 hình khu trong bộ nhớ khi đóng


## "done" = đã xong, "doing" = đang xây, "locked" = chưa mở.
static func status_of(index: int, area: int) -> String:
    if index < area:
        return "done"
    return "doing" if index == area else "locked"


func open() -> void:
    _clear()
    var current: Control = null
    for i in Town.AREAS.size():
        var card := _card(i)
        _list.add_child(card)
        if i == mini(int(_town.area), Town.AREAS.size() - 1):
            current = card
    _root.visible = true
    # đưa khu đang xây vào tầm mắt (chờ xếp chỗ xong mới có vị trí)
    await get_tree().process_frame
    await get_tree().process_frame
    if is_instance_valid(current) and is_open():
        _scroll.scroll_vertical = maxi(0, int(current.position.y - (_scroll.size.y - current.size.y) * 0.5))


func _clear() -> void:
    for c in _list.get_children():
        _list.remove_child(c)
        c.queue_free()


func _card(i: int) -> Control:
    var status := status_of(i, int(_town.area))
    var p := PanelContainer.new()
    p.mouse_filter = Control.MOUSE_FILTER_PASS
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff4dc")
    sb.set_corner_radius_all(18)
    sb.set_content_margin_all(8)
    sb.shadow_color = Color(0, 0, 0, 0.2)
    sb.shadow_size = 4
    p.add_theme_stylebox_override("panel", sb)
    var v := VBoxContainer.new()
    v.mouse_filter = Control.MOUSE_FILTER_IGNORE
    v.add_theme_constant_override("separation", 6)
    p.add_child(v)
    var name_l := _label("%d. %s" % [i + 1, Town.AREAS[i]["name"]], 19, Color.WHITE)
    var ns := StyleBoxFlat.new()
    ns.bg_color = TEAL
    ns.set_corner_radius_all(12)
    ns.set_content_margin_all(5)
    name_l.add_theme_stylebox_override("normal", ns)
    v.add_child(name_l)

    var frame := Control.new()
    frame.custom_minimum_size = Vector2(0, 190)
    frame.clip_contents = true
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    v.add_child(frame)
    var pic: Control = Town.TownScene.new()
    pic.preview = true
    pic.area = i
    pic.done = int(_town.done) if status == "doing" else 5
    pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_child(pic)

    match status:
        "done":
            v.add_child(_label("✔ Đã hoàn thành", 15, Color("#2f8a3a")))
            var b := _button("Xem", Color("#f0a030"), 18)
            b.custom_minimum_size = Vector2(130, 44)
            b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            b.pressed.connect(func() -> void:
                close()
                view_area.emit(i))
            v.add_child(b)
            var go := _button("Vào trong", Color("#3fae3a"), 18)
            go.custom_minimum_size = Vector2(130, 44)
            go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            go.pressed.connect(func() -> void:
                close()
                enter_area.emit(i))
            v.add_child(go)
        "doing":
            var bar := ProgressBar.new()
            bar.max_value = 100
            bar.value = int(_town.done) * 20
            bar.custom_minimum_size = Vector2(0, 26)
            bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
            bar.add_theme_font_size_override("font_size", 15)
            for st in [["background", Color("#a5623f")], ["fill", Color("#5cc23a")]]:
                var s := StyleBoxFlat.new()
                s.bg_color = st[1]
                s.set_corner_radius_all(12)
                bar.add_theme_stylebox_override(st[0], s)
            v.add_child(bar)
        _:
            pic.modulate = Color(0.42, 0.4, 0.5)
            var lock := _label("🔒", 54, Color.WHITE)
            lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            lock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            frame.add_child(lock)
            v.add_child(_label("Đã khóa · xây xong khu %d để mở" % i, 15, INK))
    return p


func _label(t: String, size: int, color: Color) -> Label:
    var l := Label.new()
    l.text = t
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    return l


func _button(t: String, color: Color, size: int) -> Button:
    var b := Button.new()
    b.text = t
    b.mouse_filter = Control.MOUSE_FILTER_PASS   # vẫn vuốt được danh sách khi ngón tay đặt lên nút
    b.add_theme_font_size_override("font_size", size)
    for st in ["font_color", "font_hover_color", "font_pressed_color"]:
        b.add_theme_color_override(st, Color.WHITE)
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(16)
    for st in ["normal", "hover", "pressed"]:
        b.add_theme_stylebox_override(st, s)
    return b
