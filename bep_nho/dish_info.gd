extends CanvasLayer
## Bảng "Món này cần gì?" (acc3 22/12/2026, chủ yêu cầu): chạm thẻ khách -> hiện món khách đòi, máy ra nguyên liệu,
## số nguyên liệu cấp 1 cần, trên bàn đã có bao nhiêu và các bước ghép từ cấp 1 tới món đó.

const Chains = preload("res://merge_chains.gd")
const INK := Color("#5a3a1a")

var _game: Node
var _root: Control
var _box: VBoxContainer


func _init() -> void:
    layer = 22


func setup(game: Node) -> void:
    _game = game
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.visible = false
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
            close())
    _root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(360, 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fbf1dc")
    sb.border_color = Color("#2a9aa0")
    sb.set_border_width_all(6)
    sb.set_corner_radius_all(22)
    sb.set_content_margin_all(16)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    _box = VBoxContainer.new()
    _box.add_theme_constant_override("separation", 8)
    panel.add_child(_box)


func is_open() -> bool:
    return _root != null and _root.visible


func close() -> void:
    _root.visible = false


## Số nguyên liệu cấp 1 cần để ghép ra món cấp tier (2 món giống nhau -> 1 món cấp trên).
static func units_needed(tier: int) -> int:
    return Chains.base_value(tier)


## Món cùng chuỗi đang dùng được trên bàn, quy ra nguyên liệu cấp 1 (bỏ ô thùng/kính và món cao hơn món cần).
func units_on_board(kind: int, tier: int) -> int:
    var total := 0
    for c in _game.board.size():
        var t := int(_game.board[c])
        if t >= 1 and t <= tier and int(_game.board_kinds[c]) == kind and not _game.is_locked(c):
            total += Chains.base_value(t)
    return total


## Số món đúng cấp này đang dùng được trên bàn (số nhỏ ở góc ô).
func count_on_board(kind: int, tier: int) -> int:
    var n := 0
    for c in _game.board.size():
        if int(_game.board[c]) == tier and int(_game.board_kinds[c]) == kind and not _game.is_locked(c):
            n += 1
    return n


## Các chuỗi mà máy đang có trên bàn nhả ra, nếu máy đó ra được chuỗi kind; [] nếu chưa có máy.
func machine_kinds(kind: int) -> Array:
    for c in _game.gens.generator_cells():
        var ks: Array = _game.gens.kinds_at(c)
        if kind in ks:
            return ks
    return []


func open(kind: int, tier: int, customer: String) -> void:
    if not Chains.valid(kind, tier):
        return
    for c in _box.get_children():
        _box.remove_child(c)
        c.queue_free()
    if customer != "":   # rỗng = mở từ sổ món
        _text("%s muốn ăn" % customer, 16, Color("#1f6a7a"))
    _picture(_box, Chains.icon(kind, tier), 84)
    _text("%s (cấp %d)" % [Chains.name_of(kind, tier), tier], 22, INK)

    var need := units_needed(tier)
    var first := Chains.name_of(kind, 1)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 8)
    _box.add_child(row)
    _picture(row, Chains.icon(kind, 1), 44)
    var nl := Label.new()
    nl.text = "Cần %d %s" % [need, first] if tier > 1 else first
    nl.add_theme_font_size_override("font_size", 19)
    nl.add_theme_color_override("font_color", Color("#c2571a"))
    row.add_child(nl)

    _recipe_row(kind, tier)

    var names := []
    for k in machine_kinds(kind):
        names.append(Chains.chain_name(int(k)))
    _text(("Lấy từ máy: %s" % " + ".join(names)) if not names.is_empty() else "Chưa có máy này trên bàn", 15, INK)

    var have := units_on_board(kind, tier)
    if customer == "":
        pass
    elif have >= need:
        _text("Trên bàn đủ rồi, ghép lại và giao thôi!", 15, Color("#2f8a3a"))
    else:
        _text("Trên bàn có sẵn tương đương %d, còn thiếu %d" % [have, need - have], 15, INK)

    if tier > 1:
        _text("Ghép 2 món giống nhau để lên cấp:", 14, Color("#8a6a4a"))
        var grid := GridContainer.new()
        grid.columns = 4
        grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        grid.add_theme_constant_override("h_separation", 6)
        grid.add_theme_constant_override("v_separation", 6)
        _box.add_child(grid)
        for t in range(1, tier + 1):
            grid.add_child(_step(kind, t, t == tier, count_on_board(kind, t)))

    var b := Button.new()
    b.text = "Đã hiểu"
    b.custom_minimum_size = Vector2(0, 48)
    b.add_theme_font_size_override("font_size", 18)
    for st in ["font_color", "font_hover_color", "font_pressed_color"]:
        b.add_theme_color_override(st, Color.WHITE)
    var s := StyleBoxFlat.new()
    s.bg_color = Color("#3fae3a")
    s.set_corner_radius_all(14)
    for st in ["normal", "hover", "pressed"]:
        b.add_theme_stylebox_override(st, s)
    b.pressed.connect(close)
    _box.add_child(b)
    _root.visible = true


## Hàng "Nấu món này cần thêm": từng nguyên liệu của công thức, có rồi thì viền xanh, thiếu thì viền đỏ.
func _recipe_row(kind: int, tier: int) -> void:
    var list: Array = Chains.needs(kind, tier)
    if list.is_empty():
        return
    var thieu: Array = _game.recipe_plan(kind, tier)["thieu"]
    _text("Công thức: 2 %s + " % Chains.name_of(kind, tier - 1) + Chains.names_of(list), 15, Color("#c2571a"))
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 6)
    _box.add_child(row)
    for n in list:
        var du: bool = not (n in thieu)
        var p := PanelContainer.new()
        p.custom_minimum_size = Vector2(96, 0)
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#e3f6da") if du else Color("#fde4dc")
        sb.border_color = Color("#3fae3a") if du else Color("#e0533d")
        sb.set_border_width_all(2)
        sb.set_corner_radius_all(10)
        sb.set_content_margin_all(4)
        p.add_theme_stylebox_override("panel", sb)
        row.add_child(p)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 0)
        p.add_child(v)
        _picture(v, Chains.icon(int(n[0]), int(n[1])), 44)
        for d in [[Chains.name_of(int(n[0]), int(n[1])), INK], ["Có rồi" if du else "Còn thiếu", Color("#2f8a3a") if du else Color("#c2321a")]]:
            var l := Label.new()
            l.text = d[0]
            l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            l.add_theme_font_size_override("font_size", 13)
            l.add_theme_color_override("font_color", d[1])
            v.add_child(l)


func _step(kind: int, tier: int, is_goal: bool, have: int) -> Control:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(76, 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#d9f2cf") if is_goal else Color("#fff7ea")
    sb.border_color = Color("#3fae3a") if is_goal else Color("#f0d9b5")
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(10)
    sb.set_content_margin_all(4)
    p.add_theme_stylebox_override("panel", sb)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 0)
    p.add_child(v)
    _picture(v, Chains.icon(kind, tier), 40)
    var l := Label.new()
    l.text = "%d. %s" % [tier, Chains.name_of(kind, tier)]
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.custom_minimum_size = Vector2(68, 0)
    l.add_theme_font_size_override("font_size", 12)
    l.add_theme_color_override("font_color", INK)
    v.add_child(l)
    var them: Array = Chains.needs(kind, tier)
    if not them.is_empty():   # nguyên liệu bỏ thêm khi ghép ra món này
        var hr := HBoxContainer.new()
        hr.alignment = BoxContainer.ALIGNMENT_CENTER
        hr.add_theme_constant_override("separation", 0)
        v.add_child(hr)
        var plus := Label.new()
        plus.text = "+"
        plus.add_theme_font_size_override("font_size", 14)
        plus.add_theme_color_override("font_color", Color("#c2571a"))
        hr.add_child(plus)
        for m in them:
            _picture(hr, Chains.icon(int(m[0]), int(m[1])), 20)
    if have > 0:
        var n := Label.new()
        n.text = "có %d" % have
        n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        n.add_theme_font_size_override("font_size", 12)
        n.add_theme_color_override("font_color", Color("#1f7fc0"))
        v.add_child(n)
    return p


func _text(t: String, size: int, color: Color) -> void:
    var l := Label.new()
    l.text = t
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    _box.add_child(l)


func _picture(parent: Container, tex: Texture2D, side: int) -> void:
    var r := TextureRect.new()
    r.texture = tex
    r.custom_minimum_size = Vector2(side, side)
    r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    parent.add_child(r)
