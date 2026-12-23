extends PanelContainer
## Bảng đơn hàng nhiều khách (Claude viết, file riêng).
## 3 khách xếp hàng, mỗi khách đặt 1 món cụ thể (loại + cấp). Người chơi KÉO món từ bàn THẢ vào thẻ khách để giao.
## Món khớp thì thẻ sáng xanh khi rê qua; giao xong thẻ nảy "Cảm ơn!" rồi khách mới đến.
##
## Gắn (xem README_ORDER_PANEL.md):
##   var orders = preload("res://order_panel.gd").new()
##   layout.add_child(orders)                       # thay cho order_card cũ
##   orders.setup(self, FOOD_NAMES, Callable(self, "_food_texture"))
##   orders.order_delivered.connect(_on_order_delivered)   # (source_cell, reward) -> xoá món ở ô, cộng xu, lưu
##   orders.set_max_tier(order_tier)                # mỗi khi order_tier đổi
## Lưu/nạp: orders.get_state() -> Array; orders.set_state(arr)

signal order_delivered(source_cell: int, reward: int)
signal doi_khach()   # vừa mời khách khác -> main.gd lưu game
signal story_tapped()   # chạm dải báo "khách kể chuyện mới"
signal dish_tapped(kind: int, tier: int, customer: String)   # chạm thẻ khách -> main.gd mở dish_info.gd

const SLOTS := 3
## 1-a 23/12: đơn dễ xen kẽ + mời khách khác (số đo: bao_cao/gameplay_1a_20261223.md)
const BAC_KHO := 5            # đơn từ bậc này trở lên là đơn khó
const SO_DON_KHO := 2         # giao đủ ngần này đơn khó mà 2 khách kia vẫn đòi món khó thì khách mới gọi món dễ
const DOI_GIAY := 600         # mời khách khác: 10 phút 1 lần, chung cho cả 3 thẻ
const DOI_PATH := "user://bep_nho_doi_khach.txt"   # tệp riêng, KHÔNG vào bản lưu chính nên máy chủ khỏi đổi
var _kho := 0                 # số đơn khó vừa giao liên tiếp
var _doi_luc := 0             # lần mời gần nhất (unix)
var _doi_btns: Array = [null, null, null]
var _doi_t := 0.0
var last_who := -1   # khách vừa được giao (đặt trước khi phát order_delivered)
var _avfx: Array = []

## Lên cấp: mọi khách đang chờ cười tươi + vệt sáng quanh ảnh.
func celebrate() -> void:
    for fx in _avfx:
        if is_instance_valid(fx):
            fx.call("level_up")
    _avfx = _avfx.filter(func(x: Variant) -> bool: return is_instance_valid(x))

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const CUSTOMERS := [
    ["Bé Na", Color("#f29bb2")], ["Ông Tư", Color("#8fb3d9")], ["Cô Mai", Color("#f2c46d")],
    ["Chú Bảy", Color("#8fd19e")], ["Bà Ba", Color("#c9a3e6")], ["Anh Khoa", Color("#f0a070")],
    # 21/12 chủ thêm 27 khách (ảnh assets/customers/6..32.svg). Thứ tự KHÔNG được đổi: bản lưu giữ số "who".
    ["Nhi Anh", Color("#f7b6c8")], ["Minh Hải", Color("#9ec5f0")], ["Minh Luân", Color("#9fe0d6")],
    ["Mẹ Trâm", Color("#f5a3a3")], ["Cậu Viêm", Color("#d9c3a5")], ["Má", Color("#e7c3a0")],
    ["Long Lùn", Color("#b8e0a0")], ["Đạt Hói", Color("#cfd8e0")], ["Su Su", Color("#ffd59e")],
    ["SuBin", Color("#a9d8ff")], ["Chị Gà", Color("#fff0a0")], ["Cậu Thái", Color("#c8c0e8")],
    ["Cậu Quang", Color("#a8e6ff")], ["Mợ Thuỷ", Color("#a8c8f0")], ["Anh 6", Color("#f0b090")],
    ["Anh 7", Color("#a0d8b0")], ["Bảo Long", Color("#ffe08a")], ["Anh Lộc", Color("#e0c8a8")],
    ["Anh Sen", Color("#c0e0c0")], ["Chuột", Color("#d8dce8")], ["Bơ", Color("#fff0c0")],
    ["Gạo", Color("#e6eef5")], ["Mì", Color("#ffd8b0")], ["Mi Mi", Color("#f5e0e8")],
    ["Mây Mây", Color("#dfe7ef")], ["Gấu", Color("#e8d2b8")], ["Vằn", Color("#f0e0c0")], ["Xoài", Color("#fff2b0")], ["Bò", Color("#eae4dc")],
]
const OK_COLOR := Color("#8dffb0")
## 21/12 tối: chủ bỏ 6 khách cũ (0..5). Giữ chỗ trong mảng để số "who" của bản lưu không lệch;
## khách mới chỉ lấy từ FIRST_ACTIVE; đơn cũ còn khách 0..5 được đổi sang khách mới tương ứng (+6).
const FIRST_ACTIVE := 6

static func _active_who(w: int) -> int:
    if w < FIRST_ACTIVE:
        w += FIRST_ACTIVE
    return clampi(w, FIRST_ACTIVE, CUSTOMERS.size() - 1)

var _game: Node = null
var _names: Array = []
var _icon: Callable
var _max_tier := 2
var _orders: Array = []        # mỗi phần tử: {"kind": int, "tier": int, "who": int}
var _cards: Array[PanelContainer] = []
var _rng := RandomNumberGenerator.new()
var _kinds: Array = []         # chuỗi khách được đòi (rỗng = mọi loại trong _names)
var _name_fn: Callable         # tuỳ chọn: (kind, tier) -> tên món theo cấp
## Nút ✓ giao ngay trên thẻ khách khi bàn đã có món (kiểu game gốc, acc2 21/12).
var _ready_btns: Array = [null, null, null]
var _reward_lbls: Array = [null, null, null]
var _san: Array = [false, false, false]        # bàn đã có món khách cần (2-a 23/12: bấm đâu trên thẻ cũng giao)
var _hoi: Array = [null, null, null]           # nút ? xem công thức

## main.gd gọi mỗi lần _refresh: hiện ✓ trên thẻ nào đã có món trên bàn.
func update_ready() -> void:
    if _game == null:
        return
    for i in mini(SLOTS, _orders.size()):
        var b = _ready_btns[i]
        var l = _reward_lbls[i]
        if b == null or not is_instance_valid(b):
            continue
        var ok := find_match(i) >= 0
        b.visible = ok
        if ok != _san[i]:
            _san[i] = ok
            _set_glow(i, false)
        if l != null and is_instance_valid(l):
            l.visible = not ok

## Chạm (nhấc tay trong thẻ) = xem món cần nguyên liệu gì. Nút ✓ Giao tự nhận chạm riêng nên không lẫn.
func _on_card_input(e: InputEvent, i: int) -> void:
    if not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT or e.pressed:
        return
    if i >= _orders.size() or not Rect2(Vector2.ZERO, _cards[i].size).has_point(e.position):
        return
    var q: Control = _hoi[i]
    var bam_hoi := q != null and is_instance_valid(q) and q.get_global_rect().grow(8).has_point(_cards[i].get_global_transform() * e.position)
    if not bam_hoi and find_match(i) >= 0:
        _tap_ready(i)
        return
    var o: Dictionary = _orders[i]
    dish_tapped.emit(int(o["kind"]), int(o["tier"]), Vai.ten_khach(int(o["who"]), CUSTOMERS[int(o["who"])][0]))

func _tap_ready(i: int) -> void:
    var c := find_match(i)
    if c >= 0:
        deliver(i, c)

func _init() -> void:
    _rng.randomize()
    if FileAccess.file_exists(DOI_PATH):
        _doi_luc = int(FileAccess.get_file_as_string(DOI_PATH))
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(1.0, 0.95, 0.85, 0.35)   # dải khách sáng kiểu game gốc
    sb.set_corner_radius_all(14)
    sb.content_margin_left = 8
    sb.content_margin_right = 8
    sb.content_margin_top = 8
    sb.content_margin_bottom = 8
    add_theme_stylebox_override("panel", sb)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    add_child(row)
    for i in SLOTS:
        var card := PanelContainer.new()
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.custom_minimum_size = Vector2(0, 142)
        card.set_drag_forwarding(Callable(), Callable(self, "_can_drop").bind(i), Callable(self, "_drop").bind(i))
        card.gui_input.connect(_on_card_input.bind(i))
        row.add_child(card)
        _cards.append(card)

## game: node có board, board_kinds (Array[int]); names: tên món theo loại; icon_fn: Callable(kind:int)->Texture2D
func setup(game: Node, names: Array, icon_fn: Callable) -> void:
    _game = game
    _names = names
    _icon = icon_fn
    if _orders.is_empty():
        for i in SLOTS:
            _orders.append(_new_order())
    _redraw_all()

## Tuỳ chọn (acc3 21/12): chỉ đòi các chuỗi đã mở + tên món theo cấp. icon_fn ở setup có thể nhận (kind, tier).
## Khách đang đòi chuỗi chưa mở (đơn cũ / save cũ) thì thay khách mới, để người chơi không bị kẹt.
func set_kinds(kinds: Array, name_fn: Callable = Callable()) -> void:
    if name_fn.is_valid():
        _name_fn = name_fn
    if kinds == _kinds:
        return
    _kinds = kinds.duplicate()
    for i in _orders.size():
        if not _kinds.is_empty() and not (int(_orders[i]["kind"]) in _kinds):
            _orders[i] = _new_order()
            if _game != null:
                _redraw(i)

## Cấp cao nhất khách có thể đòi (tăng dần theo tiến trình của main.gd).
func set_max_tier(tier: int) -> void:
    _max_tier = clampi(tier, 1, 7)

func get_state() -> Array:
    return _orders.duplicate(true)

func set_state(state: Variant) -> void:
    if not (state is Array) or state.size() != SLOTS:
        return
    var ok := []
    for o in state:
        if not (o is Dictionary):
            return
        ok.append({"kind": clampi(int(o.get("kind", 0)), 0, maxi(_names.size() - 1, 0)),
                "tier": clampi(int(o.get("tier", 1)), 1, 7), "who": _active_who(int(o.get("who", FIRST_ACTIVE)))})
    _orders = ok
    if _game != null:
        _redraw_all()

## Ô nào trên bàn khớp với đơn i (để main.gd tự làm nút "giao" khi chạm nếu muốn). -1 nếu không có.
func find_match(i: int) -> int:
    var o: Dictionary = _orders[i]
    for c in _game.board.size():
        if _game.has_method("is_locked") and _game.is_locked(c):
            continue
        if _game.board[c] == o["tier"] and _game.board_kinds[c] == o["kind"]:
            return c
    return -1

## Giao món ở ô source cho đơn i (dùng cho cả kéo thả lẫn chạm). Trả về true nếu giao được.
func deliver(i: int, source: int) -> bool:
    if not _matches(i, source):
        return false
    var o: Dictionary = _orders[i]
    var reward: int = _reward(o)
    last_who = int(o["who"])
    _kho = _kho + 1 if int(o["tier"]) >= BAC_KHO else 0
    if _game != null and _game.get("hu") != null:
        _game.hu.giao(self, i, source)
    else:
        _thank(i)
    # acc3 21/12 (Codex soát lỗi #1): thay khách TRƯỚC khi báo, để main.gd lưu game thấy đơn mới chứ không phải đơn đã giao.
    _orders[i] = _don_ke(i)
    order_delivered.emit(source, reward)
    get_tree().create_timer(1.05).timeout.connect(func(): _redraw(i))
    return true

# ------------------------------------------------------------------ kéo thả

func _can_drop(_pos: Vector2, data: Variant, i: int) -> bool:
    if not (data is Dictionary and data.has("from")):
        return false
    var ok := _matches(i, int(data["from"]))
    _set_glow(i, ok)
    return ok

func _drop(_pos: Vector2, data: Variant, i: int) -> void:
    _set_glow(i, false)
    var fx = _game.get("fx") if _game != null else null
    if fx != null and fx.has_method("dropped"):
        fx.dropped()
    deliver(i, int(data["from"]))

func _notification(what: int) -> void:
    if what == NOTIFICATION_DRAG_END:
        for i in SLOTS:
            _set_glow(i, false)

func _matches(i: int, source: int) -> bool:
    if _game == null or i < 0 or i >= _orders.size() or source < 0 or source >= _game.board.size():
        return false
    var o: Dictionary = _orders[i]
    return _game.board[source] == o["tier"] and _game.board_kinds[source] == o["kind"]

# ------------------------------------------------------------------ vẽ

## Xu thật sự nhận được (main.gd order_value: gồm % lợi ích khu); game không có hàm đó thì dùng công thức cũ.
func _reward(o: Dictionary) -> int:
    if _game != null and _game.has_method("order_value"):
        return int(_game.order_value(int(o["kind"]), int(o["tier"])))
    return 6 + int(o["tier"]) * 6

func _new_order() -> Dictionary:
    var lo := maxi(1, _max_tier - 1)
    var kind := _rng.randi_range(0, maxi(_names.size() - 1, 0))
    if not _kinds.is_empty():
        kind = int(_kinds[_rng.randi_range(0, _kinds.size() - 1)])
    # khách không trùng người đang chờ (6 khách, 3 ô)
    var free := []
    for w in range(FIRST_ACTIVE, CUSTOMERS.size()):
        var used := false
        for o in _orders:
            if int(o["who"]) == w:
                used = true
        if not used:
            free.append(w)
    var who: int = free[_rng.randi_range(0, free.size() - 1)] if not free.is_empty() else _rng.randi_range(FIRST_ACTIVE, CUSTOMERS.size() - 1)
    return {"kind": kind, "tier": _rng.randi_range(lo, _max_tier), "who": who}

## Đơn thay cho thẻ i vừa giao: bình thường ngẫu nhiên như cũ; vừa cày SO_DON_KHO đơn khó mà 2 thẻ kia vẫn khó thì gọi món bậc 3-4.
func _don_ke(i: int) -> Dictionary:
    var o := _new_order()
    if _max_tier < BAC_KHO or _kho < SO_DON_KHO:
        return o
    for j in _orders.size():
        if j != i and int(_orders[j]["tier"]) < BAC_KHO:
            return o
    o["tier"] = _rng.randi_range(BAC_KHO - 2, BAC_KHO - 1)
    return o

## Còn bao nhiêu giây mới được mời khách khác. Giờ máy lùi về trước thì coi như hết chờ, không bao giờ kẹt.
func doi_con_lai() -> int:
    var q := int(Time.get_unix_time_from_system()) - _doi_luc
    return DOI_GIAY - q if q >= 0 and q < DOI_GIAY else 0

## Mời khách khác vào thẻ i: đổi sang món loại khác, bậc thấp hơn trần 1 bậc. Trả false nếu chưa hết giờ chờ hoặc đang có sẵn món để giao.
func moi_khach_khac(i: int) -> bool:
    if i < 0 or i >= _orders.size() or doi_con_lai() > 0 or find_match(i) >= 0:
        return false
    var cu: Dictionary = _orders[i]
    var moi := _new_order()
    for _k in 20:
        if int(moi["kind"]) != int(cu["kind"]):
            break
        moi = _new_order()
    moi["tier"] = maxi(1, _max_tier - 1)
    _orders[i] = moi
    _doi_luc = int(Time.get_unix_time_from_system())
    var f := FileAccess.open(DOI_PATH, FileAccess.WRITE)
    if f != null:
        f.store_string(str(_doi_luc))
    _redraw(i)
    doi_khach.emit()
    return true

## Nút chỉ hiện khi: đã hết chờ, khách đòi món khó, trên bàn chưa có món đó.
func _cap_nhat_doi() -> void:
    for i in mini(SLOTS, _orders.size()):
        var b = _doi_btns[i]
        if b != null and is_instance_valid(b):
            b.visible = int(_orders[i]["tier"]) >= BAC_KHO and doi_con_lai() == 0 and _game != null and find_match(i) < 0

func _process(d: float) -> void:
    _doi_t += d
    if _doi_t >= 1.0:
        _doi_t = 0.0
        _cap_nhat_doi()

## Dải báo nổi 5 giây trên bảng khách; chạm để đọc chuyện.
func story_note(t: String) -> void:
    var b := Button.new()
    b.text = t + "  ▶ Đọc"
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 16)
    for st in ["font_color", "font_hover_color", "font_pressed_color"]:
        b.add_theme_color_override(st, Color.WHITE)
    var s := StyleBoxFlat.new()
    s.bg_color = Color("#d9577f")
    s.set_corner_radius_all(14)
    s.set_content_margin_all(10)
    for st in ["normal", "hover", "pressed"]:
        b.add_theme_stylebox_override(st, s)
    b.z_index = 60
    b.top_level = true
    add_child(b)
    b.reset_size()
    if _game != null and _game.get("hu") != null:
        _game.hu.dat_bang(b)
    else:
        b.global_position = Vector2((get_viewport_rect().size.x - b.size.x) * 0.5, global_position.y - 26.0)
    b.pressed.connect(func() -> void:
        story_tapped.emit()
        b.queue_free())
    var tw := b.create_tween()
    tw.tween_interval(5.0)
    tw.tween_property(b, "modulate:a", 0.0, 0.4)
    tw.tween_callback(b.queue_free)

func _redraw_all() -> void:
    for i in SLOTS:
        _redraw(i)

func _card_style(border: Color, width: int) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff7ea")
    sb.set_corner_radius_all(14)
    sb.shadow_color = Color(0, 0, 0, 0.12)
    sb.shadow_size = 3
    sb.shadow_offset = Vector2(0, 2)
    sb.border_color = border
    sb.set_border_width_all(width)
    sb.content_margin_left = 4
    sb.content_margin_right = 4
    sb.content_margin_top = 4
    sb.content_margin_bottom = 4
    return sb

func _set_glow(i: int, on: bool) -> void:
    if i < _cards.size():
        _cards[i].add_theme_stylebox_override("panel", _card_style(Color("#3fc36a") if on or _san[i] else Color("#f0d9b5"), 4 if on else (3 if _san[i] else 2)))

func _redraw(i: int) -> void:
    if _game == null or i >= _cards.size():
        return
    var card := _cards[i]
    for c in card.get_children():
        c.queue_free()
    _san[i] = false
    _set_glow(i, false)
    card.scale = Vector2.ONE
    var o: Dictionary = _orders[i]
    var who: Array = CUSTOMERS[o["who"]].duplicate()
    who[0] = Vai.ten_khach(int(o["who"]), who[0])
    var box := VBoxContainer.new()
    box.alignment = BoxContainer.ALIGNMENT_CENTER
    box.add_theme_constant_override("separation", 2)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card.add_child(box)
    # 2-a 23/12: mặt khách bên trái, món khách cần bên phải, to ngang nhau
    var hang := HBoxContainer.new()
    hang.alignment = BoxContainer.ALIGNMENT_CENTER
    hang.add_theme_constant_override("separation", 2)
    hang.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(hang)
    var cot_mat := VBoxContainer.new()
    var cot_mon := VBoxContainer.new()
    for cot in [cot_mat, cot_mon]:
        cot.alignment = BoxContainer.ALIGNMENT_END
        cot.add_theme_constant_override("separation", 2)
        cot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        hang.add_child(cot)
    # mặt khách: ảnh đại diện tự vẽ phong cách người Việt (assets/customers/<số>.svg, acc2 21/12);
    # thiếu ảnh thì quay về hình tròn màu + chữ cái đầu.
    var av_path := "res://assets/customers/%d.svg" % Vai.so_anh_khach(int(o["who"]))
    if ResourceLoader.exists(av_path.replace(".svg", ".png")):
        av_path = av_path.replace(".svg", ".png")   # ảnh vẽ mới (ve_tranh) ưu tiên
    if ResourceLoader.exists(av_path):
        var av := TextureRect.new()
        av.texture = load(av_path)
        av.custom_minimum_size = Vector2(64, 72)
        av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        av.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cot_mat.add_child(av)
        _avfx.append(preload("res://avatar_fx.gd").attach(av))
    else:
        var face := Label.new()
        face.text = String(who[0]).substr(String(who[0]).rfind(" ") + 1, 1)
        face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        face.custom_minimum_size = Vector2(26, 26)
        face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        face.add_theme_font_size_override("font_size", 13)
        face.add_theme_color_override("font_color", Color("#1b2430"))
        var fs := StyleBoxFlat.new()
        fs.bg_color = who[1]
        fs.set_corner_radius_all(13)
        face.add_theme_stylebox_override("normal", fs)
        face.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cot_mat.add_child(face)
    var nm := Label.new()
    nm.text = who[0]
    nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    nm.add_theme_font_size_override("font_size", 14 if String(who[0]).length() <= 6 else 12)
    nm.clip_text = true
    nm.custom_minimum_size.x = 62
    nm.add_theme_color_override("font_color", Color.WHITE)
    var ns := StyleBoxFlat.new()   # nhãn tên xanh bo tròn
    ns.bg_color = Color("#3d8fd6")
    ns.set_corner_radius_all(9)
    ns.content_margin_left = 3
    ns.content_margin_right = 3
    nm.add_theme_stylebox_override("normal", ns)
    nm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cot_mat.add_child(nm)
    var want := HBoxContainer.new()
    want.alignment = BoxContainer.ALIGNMENT_CENTER
    want.mouse_filter = Control.MOUSE_FILTER_IGNORE
    want.add_theme_constant_override("separation", 3)
    var tex := TextureRect.new()
    tex.texture = null
    if _icon.is_valid():
        tex.texture = _icon.call(o["kind"], o["tier"]) if _icon.get_argument_count() >= 2 else _icon.call(o["kind"])
    tex.custom_minimum_size = Vector2(58, 60)
    tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cot_mon.add_child(tex)
    cot_mon.add_child(want)
    var tl := Label.new()
    tl.text = "cấp %d" % o["tier"]
    tl.add_theme_font_size_override("font_size", 14)
    tl.add_theme_color_override("font_color", Color("#5a3a1a"))
    tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    want.add_child(tl)
    var q := Label.new()   # dấu ? nhỏ: chạm để xem nguyên liệu
    q.text = "?"
    _hoi[i] = q
    q.custom_minimum_size = Vector2(26, 26)
    q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    q.add_theme_font_size_override("font_size", 16)
    q.add_theme_color_override("font_color", Color.WHITE)
    var qs := StyleBoxFlat.new()
    qs.bg_color = Color("#2a9aa0")
    qs.set_corner_radius_all(13)
    q.add_theme_stylebox_override("normal", qs)
    q.mouse_filter = Control.MOUSE_FILTER_IGNORE
    want.add_child(q)
    var rw := Label.new()
    rw.text = "+%d xu" % _reward(o)
    rw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rw.add_theme_font_size_override("font_size", 15)
    rw.custom_minimum_size.y = 34
    rw.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    rw.add_theme_color_override("font_color", Color("#d9822b"))
    rw.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(rw)
    var ok_b := Button.new()
    ok_b.text = "✓ GIAO +%d" % _reward(o)
    ok_b.custom_minimum_size.y = 34
    ok_b.add_theme_font_size_override("font_size", 16)
    ok_b.add_theme_color_override("font_color", Color.WHITE)
    for st in ["normal", "hover", "pressed"]:
        var s := StyleBoxFlat.new()
        s.bg_color = Color("#3fae3a") if st != "pressed" else Color("#2f8a2c")
        s.set_corner_radius_all(10)
        s.content_margin_top = 2
        s.content_margin_bottom = 2
        ok_b.add_theme_stylebox_override(st, s)
    ok_b.pressed.connect(_tap_ready.bind(i))
    ok_b.visible = false
    box.add_child(ok_b)
    _ready_btns[i] = ok_b
    _reward_lbls[i] = rw
    var db := Button.new()   # góc phải trên thẻ: mời khách khác. Vùng chạm 44x44, hình tròn vẽ nhỏ hơn
    db.text = "↻"
    db.tooltip_text = "Mời khách khác (10 phút 1 lần)"
    db.focus_mode = Control.FOCUS_NONE
    db.custom_minimum_size = Vector2(44, 44)
    db.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    db.size_flags_vertical = Control.SIZE_SHRINK_END
    db.add_theme_font_size_override("font_size", 22)
    db.add_theme_color_override("font_color", Color.WHITE)
    for st in ["normal", "hover", "pressed"]:
        var ds := StyleBoxFlat.new()
        ds.bg_color = Color("#e08a2e") if st != "pressed" else Color("#b86c1c")
        ds.set_corner_radius_all(16)
        ds.border_color = Color(0, 0, 0, 0)
        ds.set_expand_margin_all(-6)
        db.add_theme_stylebox_override(st, ds)
    db.pressed.connect(moi_khach_khac.bind(i))
    db.visible = false
    card.add_child(db)
    _doi_btns[i] = db
    _cap_nhat_doi.call_deferred()
    update_ready.call_deferred()
    var dish: String = _name_fn.call(o["kind"], o["tier"]) if _name_fn.is_valid() else (_names[o["kind"]] if o["kind"] < _names.size() else "món")
    card.tooltip_text = "%s muốn %s (cấp %d)" % [who[0], dish, o["tier"]]
    # khách mới bước vào: trượt từ dưới lên
    card.modulate.a = 0.0
    var t := card.create_tween()
    t.tween_property(card, "modulate:a", 1.0, 0.25)

func _thank(i: int) -> void:
    var card := _cards[i]
    card.pivot_offset = card.size / 2
    var lbl := Label.new()
    lbl.text = "Cảm ơn!"
    lbl.add_theme_font_size_override("font_size", 14)
    lbl.add_theme_color_override("font_color", OK_COLOR)
    lbl.position = card.global_position + Vector2(card.size.x / 2 - 30, -6)
    lbl.z_index = 50
    get_tree().root.add_child(lbl)
    var t := card.create_tween()
    t.tween_property(card, "scale", Vector2.ONE * 1.12, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(card, "scale", Vector2.ONE, 0.12)
    t.tween_property(card, "modulate:a", 0.0, 0.2)
    var t2 := lbl.create_tween().set_parallel()
    t2.tween_property(lbl, "position:y", lbl.position.y - 28, 0.6).set_ease(Tween.EASE_OUT)
    t2.tween_property(lbl, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
    t2.chain().tween_callback(lbl.queue_free)
