extends PanelContainer
## Thùng bán món (acc3 viết, file riêng). KÉO món từ bàn THẢ vào thùng -> bán lấy xu (giá merge_chains.sell_value).
## Rê món qua thùng: thùng sáng vàng và hiện "+N xu". Món cấp 5 trở lên phải thả HAI LẦN (lần 1 chỉ hỏi lại,
## món bay về chỗ cũ; thả lại trong 4 giây mới bán) để không bán nhầm món quý. Không nhận ô máy (board <= 0).
##
## Gắn (xem README_TRASH_SELL.md):
##   var trash = preload("res://trash_sell.gd").new()
##   some_row.add_child(trash)                     # cạnh bàn, ví dụ hàng nút dưới bàn
##   trash.setup(self)                             # self có board, board_kinds
##   trash.item_sold.connect(_on_item_sold)        # (source_cell, coins) -> xoá món, cộng xu, lưu

signal item_sold(source_cell: int, coins: int)

const Chains = preload("res://merge_chains.gd")
const Nut3D := preload("res://nut3d.gd")
const CONFIRM_FROM_TIER := 5
const CONFIRM_SECONDS := 4.0

var _game: Node = null
var _label: Label
var _hinh: TextureRect
var _armed_cell := -1
var _armed_until := 0.0
var _hovering := false

func _init() -> void:
    custom_minimum_size = Vector2(96, Nut3D.CAO)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var cot := VBoxContainer.new()
    cot.alignment = BoxContainer.ALIGNMENT_CENTER
    cot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cot.add_theme_constant_override("separation", -2)
    add_child(cot)
    _hinh = TextureRect.new()
    _hinh.texture = preload("res://assets/nut/banmon.png")
    _hinh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _hinh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _hinh.custom_minimum_size = Vector2(46, 46)
    _hinh.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cot.add_child(_hinh)
    _label = Label.new()
    _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _label.add_theme_font_size_override("font_size", 13)
    _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _label.add_theme_constant_override("line_spacing", -2)
    cot.add_child(_label)
    set_drag_forwarding(Callable(), Callable(self, "_can_drop"), Callable(self, "_drop"))
    _idle()

## game: node có board, board_kinds (Array[int]).
func setup(game: Node) -> void:
    _game = game

## Giá bán món ở ô (0 nếu không bán được).
func value_of(cell: int) -> int:
    if _game == null or cell < 0 or cell >= _game.board.size():
        return 0
    var tier := int(_game.board[cell])
    if tier <= 0:
        return 0
    return Chains.sell_value(int(_game.board_kinds[cell]), tier)

## Bán món ở ô (dùng cho chạm-chọn rồi bấm thùng). Trả true nếu đã bán; false nếu không bán được hoặc mới hỏi lại.
func sell(cell: int) -> bool:
    var coins := value_of(cell)
    if coins <= 0:
        return false
    var tier := int(_game.board[cell])
    var now := Time.get_ticks_msec() / 1000.0
    if tier >= CONFIRM_FROM_TIER and not (_armed_cell == cell and now <= _armed_until):
        _armed_cell = cell
        _armed_until = now + CONFIRM_SECONDS
        _show("Bán %s?\nThả lần nữa" % Chains.name_of(int(_game.board_kinds[cell]), tier), Color("#f2a33a"), Color("#2b1a08"))
        return false
    _armed_cell = -1
    item_sold.emit(cell, coins)
    _show("+%d xu" % coins, Color("#8dffb0"), Color("#0f2a18"))
    var tw := create_tween()
    tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.08)
    tw.tween_property(self, "scale", Vector2.ONE, 0.12)
    tw.tween_interval(0.6)
    tw.tween_callback(_idle)
    return true

func _can_drop(_pos: Vector2, data: Variant) -> bool:
    if not (data is Dictionary and data.has("from")):
        return false
    var cell := int(data["from"])
    var coins := value_of(cell)
    if coins <= 0:
        return false
    if not _hovering:
        _hovering = true
        _show("Bán +%d xu" % coins, Color("#f4d35e"), Color("#2b2208"))
    return true

func _drop(_pos: Vector2, data: Variant) -> void:
    _hovering = false
    sell(int(data["from"]))

func _notification(what: int) -> void:
    if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
        if _hovering:
            _hovering = false
            if _armed_cell < 0:
                _idle()
    elif what == NOTIFICATION_RESIZED:
        pivot_offset = size / 2.0

func _process(_delta: float) -> void:
    if _armed_cell >= 0 and Time.get_ticks_msec() / 1000.0 > _armed_until:
        _armed_cell = -1
        _idle()

func _idle() -> void:
    _show("Bán món", Color("#4b5a6e"), Color.WHITE)

func _show(text: String, bg: Color, fg: Color) -> void:
    _label.text = text
    _hinh.visible = not "\n" in text   # câu hỏi lại 2-3 dòng thì nhường chỗ cho chữ
    _label.add_theme_color_override("font_color", fg)
    add_theme_stylebox_override("panel", Nut3D.khung(bg))
