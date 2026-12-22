extends CanvasLayer
## Sổ món (acc3 22/12/2026, vợ chủ yêu cầu): máy đã mở / chưa mở, từng chuỗi món (đã mở/tổng); món chưa ghép ra hiện "?".
## Chạm món đã mở -> item_tapped (main.gd mở dish_info.gd). Dữ liệu: game.found[k] = cấp cao nhất từng có của chuỗi k.

signal item_tapped(kind: int, tier: int)

const Chains = preload("res://merge_chains.gd")
const Gens = preload("res://generator_tile.gd")
const INK := Color("#8a4a2a")

var _game: Node
var _root: Control
var _list: VBoxContainer
var _scroll: ScrollContainer
var _title: Label


func _init() -> void:
    layer = 22


func setup(game: Node) -> void:
    _game = game
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.6)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
            close())
    _root.add_child(dim)
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.offset_left = 22
    panel.offset_right = -22
    panel.offset_top = 70
    panel.offset_bottom = -70
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fdeed3")
    sb.border_color = Color("#a5623f")
    sb.set_border_width_all(7)
    sb.set_corner_radius_all(22)
    sb.set_content_margin_all(14)
    panel.add_theme_stylebox_override("panel", sb)
    _root.add_child(panel)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 8)
    panel.add_child(v)
    _title = _label("Sổ món", 24, INK)
    v.add_child(_title)
    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    v.add_child(_scroll)
    _list = VBoxContainer.new()
    _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _list.add_theme_constant_override("separation", 8)
    _scroll.add_child(_list)
    var b := Button.new()
    b.text = "Đóng"
    b.custom_minimum_size = Vector2(180, 52)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    b.add_theme_font_size_override("font_size", 20)
    for st in ["font_color", "font_hover_color", "font_pressed_color"]:
        b.add_theme_color_override(st, Color.WHITE)
    var s := StyleBoxFlat.new()
    s.bg_color = Color("#3fae3a")
    s.set_corner_radius_all(16)
    for st in ["normal", "hover", "pressed"]:
        b.add_theme_stylebox_override(st, s)
    b.pressed.connect(close)
    v.add_child(b)


func is_open() -> bool:
    return _root != null and _root.visible


func close() -> void:
    _root.visible = false


func open() -> void:
    for c in _list.get_children():
        _list.remove_child(c)
        c.queue_free()
    var level := int(_game.kitchen_level)
    # máy tạo nguyên liệu
    var opened := 0
    var grid := _grid()
    for g in Gens.DEFAULT_LAYOUT:
        var on := level >= int(g["unlock"])
        if on:
            opened += 1
        var names := []
        for k in g["kinds"]:
            names.append(Chains.chain_name(int(k)))
        var path := "res://assets/machines/%d.png" % int(g["kinds"][0])
        var tex: Texture2D = load(path) if ResourceLoader.exists(path) else Chains.icon(int(g["kinds"][0]), 1)
        grid.add_child(_tile(tex if on else null, " + ".join(names) if on else "Bếp cấp %d" % int(g["unlock"])))
    _list.add_child(_section("Máy tạo nguyên liệu (%d/%d)" % [opened, Gens.DEFAULT_LAYOUT.size()]))
    _list.add_child(grid)
    # từng chuỗi món
    var total := 0
    for k in Chains.chain_count():
        var top := clampi(int(_game.found[k]), 0, Chains.MAX_TIER)
        total += top
        _list.add_child(_section("%s (%d/%d)" % [Chains.chain_name(k), top, Chains.MAX_TIER]))
        if level < int(Chains.CHAINS[k]["unlock"]):
            _list.add_child(_label("🔒 Mở ở bếp cấp %d" % int(Chains.CHAINS[k]["unlock"]), 14, INK))
        var gr := _grid()
        for t in range(1, Chains.MAX_TIER + 1):
            var tile := _tile(Chains.icon(k, t) if t <= top else null, Chains.name_of(k, t) if t <= top else "Cấp %d" % t)
            if t <= top:
                tile.mouse_filter = Control.MOUSE_FILTER_PASS
                tile.gui_input.connect(_on_tile_input.bind(k, t, tile))
            gr.add_child(tile)
        _list.add_child(gr)
    _title.text = "Sổ món · đã mở %d/%d" % [total, Chains.chain_count() * Chains.MAX_TIER]
    _scroll.scroll_vertical = 0
    _root.visible = true


var _press := Vector2.INF

## Chạm (không phải vuốt cuộn) món đã mở.
func _on_tile_input(e: InputEvent, kind: int, tier: int, _tile_node: Control) -> void:
    if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
        if e.pressed:
            _press = e.global_position
        elif _press.distance_to(e.global_position) < 12.0:
            item_tapped.emit(kind, tier)


func _grid() -> GridContainer:
    var g := GridContainer.new()
    g.columns = 4
    g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    g.mouse_filter = Control.MOUSE_FILTER_IGNORE
    g.add_theme_constant_override("h_separation", 8)
    g.add_theme_constant_override("v_separation", 8)
    return g


func _tile(tex: Texture2D, caption: String) -> PanelContainer:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(88, 0)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#f8d9ac") if tex != null else Color("#f5c795")
    sb.set_corner_radius_all(12)
    sb.set_content_margin_all(4)
    p.add_theme_stylebox_override("panel", sb)
    var v := VBoxContainer.new()
    v.mouse_filter = Control.MOUSE_FILTER_IGNORE
    v.add_theme_constant_override("separation", 0)
    p.add_child(v)
    if tex != null:
        var r := TextureRect.new()
        r.texture = tex
        r.custom_minimum_size = Vector2(0, 52)
        r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        r.mouse_filter = Control.MOUSE_FILTER_IGNORE
        v.add_child(r)
    else:
        var q := _label("?", 34, Color("#e0a56a"))
        q.custom_minimum_size = Vector2(0, 52)
        q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        v.add_child(q)
    var l := _label(caption, 12, INK)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.custom_minimum_size = Vector2(80, 0)
    v.add_child(l)
    return p


func _section(t: String) -> Label:
    var l := _label(t, 17, INK)
    var s := StyleBoxFlat.new()
    s.bg_color = Color("#fbd9a0")
    s.set_corner_radius_all(8)
    s.set_content_margin_all(4)
    l.add_theme_stylebox_override("normal", s)
    return l


func _label(t: String, size: int, color: Color) -> Label:
    var l := Label.new()
    l.text = t
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    return l
