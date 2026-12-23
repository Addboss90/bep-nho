extends CanvasLayer
## Gợi ý ghép (Claude viết, file riêng): người chơi đứng yên IDLE_SECONDS giây thì 2 món ghép được sẽ nhấp nháy
## và nhún nhẹ. Chạm / kéo bất kỳ đâu là tắt gợi ý và đếm lại.
##
## Gắn vào main.gd (xem README_HINT_FX.md):
##   var hint = preload("res://hint_fx.gd").new(); add_child(hint); hint.setup(self)
## main.gd cần có: board (Array[int] cấp), board_kinds (Array[int] loại), cells (Array[Button]).
## Mỗi khi bàn thay đổi KHÔNG cần gọi gì: hint tự đọc board khi đến lúc gợi ý.

const IDLE_SECONDS := 5.0
const GLOW := Color("#fff1a6")

var _game: Node = null
var _idle := 0.0
var _marks: Array[Control] = []
var _showing := false

func _init() -> void:
    layer = 9

func setup(game: Node) -> void:
    _game = game

func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag \
            or (event is InputEventMouseMotion and event.button_mask != 0):
        poke()

## Gọi khi có thao tác (tự gọi qua _input; main.gd có thể gọi thêm sau khi tạo món bằng nút).
func poke() -> void:
    _idle = 0.0
    if _showing:
        _clear()

func _process(delta: float) -> void:
    if _game == null or _showing:
        return
    if get_viewport().gui_is_dragging():
        _idle = 0.0
        return
    _idle += delta
    if _idle >= IDLE_SECONDS:
        var cells := find_hint()
        if not cells.is_empty():
            _show_cells(cells)
        else:
            _idle = 0.0

## acc3 21/12: gợi ý theo ưu tiên — (1) món giao được ngay cho khách, (2) cặp ghép (ưu tiên chuỗi khách cần),
## (3) không còn cặp: máy ra chuỗi khách cần (còn lượt + còn năng lượng). Trả danh sách ô cần nhấp nháy; [] nếu không có.
func find_hint() -> Array:
    var want := _wanted_kinds()
    # (1) giao ngay
    if _game.get("orders") != null and _game.orders.has_method("find_match"):
        for i in 3:
            var c: int = _game.orders.find_match(i)
            if c >= 0 and not _is_gen(c):
                return [c]
    # (2) cặp ghép, ưu tiên chuỗi khách cần
    var pair := find_pair(want)
    if pair.is_empty():
        pair = find_pair()
    if pair.size() == 2:
        return pair
    # (3) máy ra món khách cần
    var gens = _game.get("gens")
    if gens != null and int(_game.get("energy")) > 0:
        var fallback := -1
        for g in gens.generator_cells():
            if gens.charges(g) <= 0:
                continue
            if fallback < 0:
                fallback = g
            for k in gens.kinds_at(g):
                if want.has(int(k)):
                    return [g]
        if fallback >= 0 and _game.board.find(0) >= 0:
            return [fallback]
    return []

## Chuỗi khách cần + chuỗi của nguyên liệu còn thiếu trong công thức các món đó.
func _wanted_kinds() -> Dictionary:
    var want := {}
    var orders = _game.get("orders")
    if orders != null and orders.has_method("get_state"):
        for o in orders.get_state():
            want[int(o["kind"])] = true
            if _game.has_method("recipe_plan"):
                for t in range(4, int(o["tier"]) + 1):
                    for n in _game.recipe_plan(int(o["kind"]), t)["thieu"]:
                        want[int(n[0])] = true
    return want

## Đủ nguyên liệu để ghép 2 ô này chưa (món có công thức).
func _du(a: int, b: int) -> bool:
    if not _game.has_method("recipe_plan"):
        return true
    return _game.recipe_plan(int(_game.board_kinds[a]), int(_game.board[a]) + 1, [a, b])["thieu"].is_empty()

## acc2 21/12: ô thùng/kính (main.fog). 0 = mở.
func _fog(cell: int) -> int:
    var f: Variant = _game.get("fog")
    if f is Array and cell < (f as Array).size():
        return int(f[cell])
    return 0

func _is_gen(cell: int) -> bool:
    var gens = _game.get("gens")
    return gens != null and gens.is_generator(cell)

## Trả về [a, b] là 2 ô ghép được (cùng cấp, cùng loại, cấp < 7), ưu tiên cấp cao nhất; [] nếu không có.
## only_kinds: nếu không rỗng thì chỉ xét các chuỗi trong đó.
func find_pair(only_kinds: Dictionary = {}) -> Array:
    var board: Array = _game.board
    var kinds: Array = _game.board_kinds
    var best := []
    var best_tier := 0
    for a in board.size():
        var t: int = board[a]
        if t <= 0 or t >= 7 or t <= best_tier:
            continue
        if not only_kinds.is_empty() and not only_kinds.has(int(kinds[a])):
            continue
        if _fog(a) >= 2:
            continue
        for b in range(a + 1, board.size()):
            if _fog(b) >= 2 or (_fog(a) != 0 and _fog(b) != 0):
                continue
            if board[b] == t and kinds[b] == kinds[a] and _du(a, b):
                best = [a, b]
                best_tier = t
                break
    return best

func _show(a: int, b: int) -> void:
    _show_cells([a, b])

func _show_cells(list: Array) -> void:
    _showing = true
    for i in list:
        var cell: Control = _game.cells[i]
        var r := cell.get_global_rect()
        var p := Panel.new()
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(GLOW, 0.12)
        sb.border_color = GLOW
        sb.set_border_width_all(3)
        sb.set_corner_radius_all(9)
        p.add_theme_stylebox_override("panel", sb)
        p.position = r.position
        p.size = r.size
        p.pivot_offset = r.size / 2
        p.modulate.a = 0.0
        add_child(p)
        _marks.append(p)
        var t := p.create_tween().set_loops()
        t.tween_property(p, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
        t.parallel().tween_property(p, "scale", Vector2.ONE * 1.08, 0.35).set_trans(Tween.TRANS_SINE)
        t.tween_property(p, "modulate:a", 0.25, 0.35).set_trans(Tween.TRANS_SINE)
        t.parallel().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)

func _clear() -> void:
    for m in _marks:
        if is_instance_valid(m):
            m.queue_free()
    _marks.clear()
    _showing = false
