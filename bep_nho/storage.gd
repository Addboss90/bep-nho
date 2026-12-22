extends CanvasLayer
## KHO 12 ô (kiểu tủ lạnh của game gốc, acc2 21/12/2026). Kéo món vào nút KHO để cất, mở kho chạm món để lấy ra bàn.
## main.gd giữ dữ liệu (main.storage: Array[[kind, tier]]), file này chỉ vẽ bảng.

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên

const SLOTS := 12

var _game: Node
var _root: Control
var _grid: GridContainer
var _info: Label


func _init() -> void:
    layer = 21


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
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fbf1dc")
    sb.border_color = Color("#f5a524")
    sb.set_border_width_all(6)
    sb.set_corner_radius_all(22)
    sb.set_content_margin_all(16)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)
    var head := Label.new()
    head.text = Vai.t("Kho của mẹ")
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_theme_font_size_override("font_size", 24)
    head.add_theme_color_override("font_color", Color("#b8501e"))
    box.add_child(head)
    _grid = GridContainer.new()
    _grid.columns = 4
    _grid.add_theme_constant_override("h_separation", 8)
    _grid.add_theme_constant_override("v_separation", 8)
    box.add_child(_grid)
    for i in SLOTS:
        var b := Button.new()
        b.custom_minimum_size = Vector2(64, 64)
        b.expand_icon = true
        b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        b.add_theme_constant_override("icon_max_width", 48)
        var s := StyleBoxFlat.new()
        s.bg_color = Color("#e6f3fb")
        s.border_color = Color("#9fd0ea")
        s.set_border_width_all(2)
        s.set_corner_radius_all(12)
        b.add_theme_stylebox_override("normal", s)
        b.add_theme_stylebox_override("hover", s)
        b.pressed.connect(_take.bind(i))
        _grid.add_child(b)
    _info = Label.new()
    _info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _info.custom_minimum_size = Vector2(290, 0)
    _info.add_theme_font_size_override("font_size", 14)
    _info.add_theme_color_override("font_color", Color("#5a3a1a"))
    _info.text = "Kéo món trên bàn thả vào nút KHO để cất. Chạm món trong kho để lấy ra bàn."
    box.add_child(_info)
    var close_b := Button.new()
    close_b.text = "Đóng"
    close_b.flat = true
    close_b.add_theme_color_override("font_color", Color("#8a6a4a"))
    close_b.pressed.connect(close)
    box.add_child(close_b)


func open() -> void:
    refresh()
    _root.visible = true


func close() -> void:
    _root.visible = false


func refresh() -> void:
    if _grid == null or _game == null:
        return
    var items: Array = _game.get("storage")
    for i in SLOTS:
        var b: Button = _grid.get_child(i)
        if i < items.size():
            var it: Array = items[i]
            b.icon = _game.call("_food_texture_at", int(it[0]), int(it[1]))
            b.tooltip_text = "Cấp %d" % int(it[1])
        else:
            b.icon = null
            b.tooltip_text = ""


func _take(i: int) -> void:
    if bool(_game.call("take_from_storage", i)):
        refresh()
    else:
        _info.text = Vai.t("Bàn hết chỗ trống rồi mẹ ơi!")
