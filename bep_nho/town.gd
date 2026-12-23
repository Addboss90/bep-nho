extends CanvasLayer
const SpinWheel := preload("res://spin_wheel.gd")
## Màn NHÀ HÀNG / XÂY DỰNG (Claude acc2, 21/12/2026 — chủ yêu cầu, tham khảo cơ chế game gốc, hình tự vẽ bằng code).
## - Mở game là vào màn này: khu đang sửa (quán hư hỏng), mây che khu chưa mở.
## - Nút NHIỆM VỤ x/5 -> hộp "Xây dựng": ảnh xem trước, phần thưởng, thanh 0/5 tới rương, nút "Bắt đầu · N xu".
## - Xong 1 nhiệm vụ: trừ xu, +năng lượng, hình quán đổi ngay. Xong 5/5: mở rương + sang khu mới.
## - Nút NẤU ĂN -> đóng màn này, vào bàn ghép món để kiếm xu.
## Lưu: get_state() -> {"area": int, "done": int}; main.gd ghi vào save "build".

signal cook_pressed
signal task_completed(energy_reward: int, area_finished: bool)
signal shop_pressed
signal opened
signal wheel_pressed
signal update_pressed
signal settings_pressed
signal book_pressed
signal map_pressed
signal weekly_pressed
signal inside_pressed(area_index: int)   # chạm khu đã xây xong -> vào bên trong (ben_trong.gd)
signal extra_pressed(id: String)   # khach / tiec / trangtri / album (0.9.0)

const Khay := preload("res://khay.gd")
const Nut3D := preload("res://nut3d.gd")
const ENERGY_REWARD := 15
## ===== LỢI ÍCH KHI XÂY XONG KHU (22/12 chủ) =====
## Mỗi khu xây xong cho 1 lợi ích vĩnh viễn, cộng dồn. Loại: "coin" = % xu thêm mỗi đơn,
## "energy" = % hồi năng lượng nhanh hơn, "machine" = % cơ hội máy ra món cấp 2 (22/12: máy hết giới hạn lượt). Đổi số ở đây.
const AREA_BONUS := [
    ["coin", 3],      # 1 Quán cơm nhà mình
    ["energy", 5],    # 2 Vườn rau sau nhà
    ["machine", 5],   # 3
    ["coin", 3],      # 4 Chợ quê
    ["energy", 5],    # 5 Ruộng lúa
    ["coin", 4],      # 6 Trường làng
    ["machine", 5],   # 7 Bãi biển
    ["energy", 5],    # 8 Đình làng
]
const BONUS_TEXT := {"coin": "+%d%% xu mỗi đơn", "energy": "+%d%% tốc độ hồi năng lượng", "machine": "+%d%% cơ hội máy ra món cấp 2"}
const AREAS := [
    {"name": "Quán cơm nhà mình", "tasks": [
        {"name": "Dọn rác trước quán", "cost": 10},
        {"name": "Sửa mái ngói", "cost": 25},
        {"name": "Sơn lại tường", "cost": 35},
        {"name": "Kê bàn ghế", "cost": 45},
        {"name": "Treo đèn lồng + biển quán", "cost": 60}]},
    {"name": "Vườn rau sau nhà", "tasks": [
        {"name": "Nhổ cỏ dại", "cost": 60},
        {"name": "Làm luống rau", "cost": 75},
        {"name": "Dựng giàn mướp", "cost": 90},
        {"name": "Xây giếng nước", "cost": 105},
        {"name": "Rào tre quanh vườn", "cost": 120}]},
    {"name": "Bến sông quê", "tasks": [
        {"name": "Dọn bờ sông", "cost": 120},
        {"name": "Bắc cầu tre", "cost": 140},
        {"name": "Thả thuyền nhỏ", "cost": 160},
        {"name": "Trồng hàng dừa", "cost": 180},
        {"name": "Đặt ghế đá ngắm sông", "cost": 200}]},
    {"name": "Chợ quê", "tasks": [
        {"name": "Dọn bãi chợ", "cost": 200},
        {"name": "Dựng sạp hàng", "cost": 230},
        {"name": "Căng mái che", "cost": 260},
        {"name": "Gánh hàng rong", "cost": 290},
        {"name": "Xây cổng chợ", "cost": 320}]},
    {"name": "Ruộng lúa đầu làng", "tasks": [
        {"name": "Đắp bờ ruộng", "cost": 340},
        {"name": "Cấy lúa", "cost": 380},
        {"name": "Dựng chòi canh", "cost": 420},
        {"name": "Cắm bù nhìn", "cost": 460},
        {"name": "Thả đàn vịt", "cost": 500}]},
    {"name": "Trường làng", "tasks": [
        {"name": "Xây cổng trường", "cost": 520},
        {"name": "Xây phòng đọc sách", "cost": 570},
        {"name": "Xây dãy lớp học", "cost": 620},
        {"name": "Kê ghế đá + tủ sách", "cost": 670},
        {"name": "Làm sân chơi", "cost": 720}]},
    {"name": "Bãi biển", "tasks": [
        {"name": "Nhặt rác bãi cát", "cost": 740},
        {"name": "Cắm dù che nắng", "cost": 800},
        {"name": "Dựng chòi cứu hộ", "cost": 860},
        {"name": "Đậu thuyền thúng", "cost": 920},
        {"name": "Mở quán hải sản", "cost": 980}]},
    {"name": "Đình làng", "tasks": [
        {"name": "Phát quang sân đình", "cost": 1000},
        {"name": "Lát gạch sân", "cost": 1080},
        {"name": "Dựng mái đình cong", "cost": 1160},
        {"name": "Trồng cây đa", "cost": 1240},
        {"name": "Treo đèn lồng hội làng", "cost": 1320}]},
]

var area := 0
var done := 0
var cook_button: Button
var task_button: Button

var _game: Node
var _scene: TownScene
var _energy_lbl: Label
var _coin_lbl: Label
var _gem_lbl: Label
var _wheel_b: Button
var _wheel_chu: Label
var _wheel_cham: Control
var _weekly_cham: Control
var _upd_b: Button
var _tick := 0.0
var _area_lbl: Label
var _task_bar: ProgressBar
var _task_lbl: Label
var _hammer: Button
var _dlg: Control
var _dlg_preview: TownScene
var _dlg_name: Label
var _dlg_reward: Label
var _dlg_bar: ProgressBar
var _dlg_bar_lbl: Label
var _dlg_btn: Button
var _dlg_msg: Label
var _root: Control
var san_holder: Control
var pets: Control   # thú cưng đồng hành (pets.gd)
var _khay_trai: Khay         # sổ món, bản đồ, cài đặt
var _khay_phai: Khay         # khách quen, đặt tiệc, trang trí, album
var event_button: Button
var _event_ui := {}
var weekly_button: Button   # Thử thách tuần (ẩn tới khi main.gd gọi show_weekly)
const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
var chong_button: Button   # nút Chồng góc trên (chóng mặt khi chồng kiệt sức)


func _init() -> void:
    layer = 15


func setup(game: Node) -> void:
    _game = game
    _build()
    refresh()


func get_state() -> Dictionary:
    var s := {"area": area, "done": done}
    if pets != null:
        s["pet"] = pets.get_state()
    return s


func set_state(s: Variant) -> void:
    if s is Dictionary:
        area = clampi(int((s as Dictionary).get("area", 0)), 0, AREAS.size())
        done = clampi(int((s as Dictionary).get("done", 0)), 0, 5)
        if area >= AREAS.size():
            area = AREAS.size()
            done = 0
        if pets != null and (s as Dictionary).has("pet"):
            pets.set_state((s as Dictionary)["pet"])
    refresh()


## Số khu đã xây xong trong 1 trạng thái lưu (dùng được cả khi town chưa tạo).
static func finished_from_state(s: Variant) -> int:
    if not (s is Dictionary):
        return 0
    return clampi(int((s as Dictionary).get("area", 0)), 0, AREAS.size())

## Tổng % của 1 loại lợi ích với n khu đã xong.
static func bonus_for(finished: int, kind: String) -> float:
    var total := 0
    for i in mini(finished, AREA_BONUS.size()):
        if AREA_BONUS[i][0] == kind:
            total += int(AREA_BONUS[i][1])
    return total / 100.0

func bonus(kind: String) -> float:
    return bonus_for(area, kind)

static func bonus_line(i: int) -> String:
    if i < 0 or i >= AREA_BONUS.size():
        return ""
    return String(BONUS_TEXT[AREA_BONUS[i][0]]) % int(AREA_BONUS[i][1])

## Tóm tắt các lợi ích đang có, vd "+6% xu · +5% năng lượng".
func bonus_summary() -> String:
    var parts := []
    for k in ["coin", "energy", "machine"]:
        var v := int(round(bonus(k) * 100.0))
        if v > 0:
            parts.append({"coin": "+%d%% xu", "energy": "+%d%% năng lượng", "machine": "+%d%% máy"}[k] % v)
    return " · ".join(parts)

func all_done() -> bool:
    return area >= AREAS.size()


func open() -> void:
    _root.visible = true
    _scene.center_on_area.call_deferred()
    _dlg.visible = false
    refresh()
    opened.emit()


func close() -> void:
    _root.visible = false
    thu_khay()


## Bản đồ -> Xem: đưa camera tới khu đã xây.
func look_at_area(i: int) -> void:
    _scene.center_on_plot(i)


## Hiện nút Thử thách tuần; dot = có thưởng chờ nhận.
func show_weekly(dot: bool) -> void:
    weekly_button.visible = true
    _weekly_cham.visible = dot


## Nút sự kiện lễ: ten rỗng = không có dịp nào -> ẩn.
func show_event(ten: String, dot: bool) -> void:
    event_button.visible = ten != ""
    _event_ui["chu"].text = ten
    _event_ui["cham"].visible = dot


## Chấm đỏ báo mục có gì mới (khay đang ẩn thì tay kéo chớp đỏ).
func set_dot(id: String, on: bool) -> void:
    for k in [_khay_trai, _khay_phai]:
        k.dat_cham(id, on)


## Thu 2 khay lại. true = vừa có khay đang mở.
func thu_khay() -> bool:
    var co: bool = _khay_trai.mo or _khay_phai.mo
    _khay_trai.dat(false)
    _khay_phai.dat(false)
    return co


func bao(chu: String, hinh := "") -> void:
    _toast(chu, hinh)


## Gắn sân trang trí vào cảnh; look_at_yard đưa camera tới đó.
func attach_yard(yard: Control, gifts: Callable) -> void:
    san_holder.add_child(yard)
    yard.call("attach", _scene, gifts)


func _on_plot_tapped(i: int) -> void:
    if i < area:
        inside_pressed.emit(i)
    else:
        _toast("Xây xong khu này là vào bên trong được nha!", "🔨 ")


func attach_marks(marks: Control) -> void:
    san_holder.add_child(marks)
    marks.call("attach", _scene)


func look_at_yard() -> void:
    var c: Vector2 = preload("res://trang_tri.gd").San.TAM
    _scene.look_at_grid(c)


func is_open() -> bool:
    return _root != null and _root.visible


func refresh() -> void:
    if _root == null:
        return
    if _game != null:
        _energy_lbl.text = "⚡ %d" % int(_game.get("energy"))
        _coin_lbl.text = "%d xu" % int(_game.get("coins"))
        _gem_lbl.text = "💎 %d" % int(_game.get("gems"))
        _update_wheel()
    var a: int = mini(area, AREAS.size() - 1)
    var moved := _scene.area != a
    _scene.area = a
    _scene.done = 5 if all_done() else done
    if moved:
        _scene.center_on_area.call_deferred()
    _scene.queue_redraw()
    if all_done():
        _area_lbl.text = Vai.t("Đã xây xong cả %d khu! Chờ khu mới nhé mẹ") % AREAS.size()
        _task_lbl.text = "Xong hết"
        _task_bar.value = 5
        _hammer.visible = false
    else:
        _area_lbl.text = "Bếp cấp %d · Khu %d/%d · %s" % [int(_game.get("kitchen_level")) if _game != null else 1, area + 1, AREAS.size(), AREAS[area]["name"]]
        _area_lbl.text += "\nXây xong: " + bonus_line(area)
        _task_lbl.text = "Nhiệm vụ %d/5" % done
        _task_bar.value = done
        _hammer.visible = true
        _hammer.text = "🔨 %d%%" % int(done * 20)
    var bs := bonus_summary()
    if bs != "":
        _area_lbl.text += "\n🏆 Đang có: " + bs
    _place_hammer.call_deferred()


# ------------------------------------------------------------------ giao diện

func _build() -> void:
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_root)
    _scene = TownScene.new()
    _scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _scene.mouse_filter = Control.MOUSE_FILTER_STOP
    _scene.view_changed.connect(_place_hammer)
    _scene.locked_tapped.connect(_toast)
    _scene.plot_tapped.connect(_on_plot_tapped)
    _root.add_child(_scene)
    san_holder = Control.new()   # sân trang trí (trang_tri.gd) nằm giữa cảnh và thú cưng
    san_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    san_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(san_holder)
    pets = preload("res://pets.gd").new()
    pets.set("scene", _scene)
    pets.set("game", _game)
    pets.message.connect(func(t: String) -> void: _toast(t, ""))
    _root.add_child(pets)

    # thanh trên: năng lượng · xu · Chồng
    var top := HBoxContainer.new()
    top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 10
    top.offset_right = -10
    top.offset_top = 14
    top.add_theme_constant_override("separation", 8)
    _root.add_child(top)
    _energy_lbl = _pill(Color("#2f6fc0"))
    top.add_child(_energy_lbl)
    _coin_lbl = _pill(Color("#c98a12"))
    top.add_child(_coin_lbl)
    _gem_lbl = _pill(Color("#9a6bff"))
    _gem_lbl.custom_minimum_size.x = 70
    _gem_lbl.size_flags_horizontal = Control.SIZE_FILL
    top.add_child(_gem_lbl)
    var shop_b := _btn(Vai.t("Chồng"), Color("#7ec8f0"), Color("#10283a"))
    shop_b.icon = load(Vai.anh_ban_doi())
    shop_b.expand_icon = true
    shop_b.add_theme_constant_override("icon_max_width", 34)
    shop_b.custom_minimum_size = Vector2(96, 46)
    shop_b.pressed.connect(func() -> void: shop_pressed.emit())
    chong_button = shop_b
    top.add_child(shop_b)

    _area_lbl = Label.new()
    _area_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    _area_lbl.offset_top = 70
    _area_lbl.offset_bottom = 160
    _area_lbl.offset_left = 112    # chừa chỗ nút Vòng quay / Thú cưng bên trái
    _area_lbl.offset_right = -8
    _area_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _area_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _area_lbl.add_theme_font_size_override("font_size", 15)
    _area_lbl.add_theme_color_override("font_color", Color("#fff8e6"))
    _area_lbl.add_theme_color_override("font_outline_color", Color("#3b2a14"))
    _area_lbl.add_theme_constant_override("outline_size", 6)
    _root.add_child(_area_lbl)

    # vòng quay may mắn (trái, dưới thanh trên) + bánh răng cài đặt (trái, trên nút Nhiệm vụ)
    _wheel_b = _btn("", Color("#ffb347"), Color("#3b2005"))
    _wheel_b.custom_minimum_size = Vector2.ZERO
    _wheel_b.position = Vector2(8, 104)
    _wheel_b.size = Vector2(100, 114)
    var w3 := Nut3D.lap(_wheel_b, preload("res://assets/nut/vongquay.png"), "Vòng quay", 2)
    _wheel_chu = w3["chu"]
    _wheel_cham = w3["cham"]
    _wheel_b.pressed.connect(func() -> void: wheel_pressed.emit())
    _root.add_child(_wheel_b)
    var pet_b := _btn("", Color("#ffd0e0"), Color("#7a2a4a"))
    pet_b.custom_minimum_size = Vector2.ZERO
    pet_b.position = Vector2(8, 222)
    pet_b.size = Vector2(100, 94)
    Nut3D.lap(pet_b, preload("res://assets/nut/thucung.png"), "Thú cưng")
    pet_b.pressed.connect(func() -> void: pets.open_panel())
    _root.add_child(pet_b)
    # 2 khay trượt ở mép (khay.gd): trái = sổ món, bản đồ, cài đặt; phải = khách quen, đặt tiệc, trang trí, album
    _khay_trai = Khay.new()
    _root.add_child(_khay_trai)
    _khay_trai.setup(true, [
        ["so", preload("res://assets/nut/so.png"), "Sổ món", func() -> void: book_pressed.emit()],
        ["bando", preload("res://assets/nut/bando.png"), "Bản đồ", func() -> void: map_pressed.emit()],
        ["caidat", preload("res://assets/nut/caidat.png"), "Cài đặt", func() -> void: settings_pressed.emit()]])
    _khay_phai = Khay.new()
    _root.add_child(_khay_phai)
    _khay_phai.setup(false, [
        ["khach", preload("res://assets/nut/khach.png"), "Khách", func() -> void: extra_pressed.emit("khach")],
        ["tiec", preload("res://assets/nut/tiec.png"), "Đặt tiệc", func() -> void: extra_pressed.emit("tiec")],
        ["trangtri", preload("res://assets/nut/trangtri.png"), "Trang trí", func() -> void: extra_pressed.emit("trangtri")],
        ["album", preload("res://assets/nut/album.png"), "Album", func() -> void: extra_pressed.emit("album")]])
    _scene.gui_input.connect(func(e: InputEvent) -> void:   # chạm ra ngoài thì khay thu vào
        if e is InputEventMouseButton and e.pressed:
            thu_khay())
    weekly_button = _btn("", Color("#e8584f"), Color.WHITE)
    weekly_button.custom_minimum_size = Vector2.ZERO
    weekly_button.position = Vector2(8, 320)   # dưới nút Thú cưng, không đè lên nhau
    weekly_button.size = Vector2(100, 94)
    _weekly_cham = Nut3D.lap(weekly_button, preload("res://assets/nut/thuthach.png"), "Thử thách tuần")["cham"]
    weekly_button.visible = false
    weekly_button.pressed.connect(func() -> void: weekly_pressed.emit())
    _root.add_child(weekly_button)
    event_button = _btn("", Color("#e8584f"), Color.WHITE)   # sự kiện lễ: chỉ hiện khi đang có dịp
    event_button.custom_minimum_size = Vector2.ZERO
    event_button.position = Vector2(8, 418)
    event_button.size = Vector2(100, 94)
    _event_ui = Nut3D.lap(event_button, preload("res://assets/nut/sukien.png"), "")
    event_button.visible = false
    event_button.pressed.connect(func() -> void: extra_pressed.emit("sukien"))
    _root.add_child(event_button)

    # búa % trên công trình
    _hammer = _btn("🔨 0%", Color("#fff8e6"), Color("#3b2a14"))
    _hammer.custom_minimum_size = Vector2(86, 44)
    _hammer.pressed.connect(_open_dialog)
    _root.add_child(_hammer)

    # nút dưới: NHIỆM VỤ x/5 · NẤU ĂN
    var bottom := HBoxContainer.new()
    bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    bottom.offset_left = 10
    bottom.offset_right = -10
    bottom.offset_top = -86
    bottom.offset_bottom = -14
    bottom.add_theme_constant_override("separation", 10)
    _root.add_child(bottom)
    task_button = _btn("", Color("#f5a524"), Color("#3b2005"))
    task_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    task_button.pressed.connect(_open_dialog)
    bottom.add_child(task_button)
    var tb := VBoxContainer.new()
    tb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tb.offset_left = 14
    tb.offset_right = -14
    tb.offset_top = 6
    tb.offset_bottom = -8
    tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    task_button.add_child(tb)
    _task_lbl = Label.new()
    _task_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _task_lbl.add_theme_font_size_override("font_size", 20)
    _task_lbl.add_theme_color_override("font_color", Color("#fffbe8"))
    _task_lbl.add_theme_color_override("font_outline_color", Color("#8a4a00"))
    _task_lbl.add_theme_constant_override("outline_size", 6)
    _task_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tb.add_child(_task_lbl)
    _task_bar = _bar(Color("#6cc84a"))
    tb.add_child(_task_bar)
    cook_button = _btn("NẤU ĂN", Color("#5cc23a"), Color("#fffbe8"))
    cook_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cook_button.add_theme_font_size_override("font_size", 24)
    cook_button.add_theme_color_override("font_outline_color", Color("#1f5a10"))
    cook_button.add_theme_constant_override("outline_size", 6)
    cook_button.pressed.connect(func() -> void: cook_pressed.emit())
    bottom.add_child(cook_button)

    _build_dialog()


func _build_dialog() -> void:
    _dlg = Control.new()
    _dlg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dlg.visible = false
    _root.add_child(_dlg)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
            _dlg.visible = false)
    _dlg.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _dlg.add_child(center)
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
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)
    var head := Label.new()
    head.text = "Xây dựng"
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_theme_font_size_override("font_size", 26)
    head.add_theme_color_override("font_color", Color("#fff4dc"))
    var hs := StyleBoxFlat.new()
    hs.bg_color = Color("#b86a2c")
    hs.set_corner_radius_all(14)
    hs.set_content_margin_all(6)
    head.add_theme_stylebox_override("normal", hs)
    box.add_child(head)
    var pv := PanelContainer.new()
    var ps := StyleBoxFlat.new()
    ps.bg_color = Color("#cfe8f2")
    ps.set_corner_radius_all(10)
    pv.add_theme_stylebox_override("panel", ps)
    pv.custom_minimum_size = Vector2(0, 190)
    pv.clip_contents = true
    box.add_child(pv)
    _dlg_preview = TownScene.new()
    _dlg_preview.preview = true
    _dlg_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pv.add_child(_dlg_preview)
    _dlg_name = Label.new()
    _dlg_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _dlg_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _dlg_name.add_theme_font_size_override("font_size", 20)
    _dlg_name.add_theme_color_override("font_color", Color("#1f6a7a"))
    box.add_child(_dlg_name)
    var rt := Label.new()
    rt.text = "— Phần thưởng —"
    rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rt.add_theme_color_override("font_color", Color("#8a5a2a"))
    box.add_child(rt)
    _dlg_reward = Label.new()
    _dlg_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _dlg_reward.add_theme_font_size_override("font_size", 18)
    _dlg_reward.add_theme_color_override("font_color", Color("#3b2a14"))
    box.add_child(_dlg_reward)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 6)
    box.add_child(row)
    _dlg_bar = _bar(Color("#a35ad6"))
    _dlg_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _dlg_bar.custom_minimum_size.y = 26
    row.add_child(_dlg_bar)
    _dlg_bar_lbl = Label.new()
    _dlg_bar_lbl.add_theme_color_override("font_color", Color("#6a3a9a"))
    _dlg_bar_lbl.add_theme_font_size_override("font_size", 15)
    row.add_child(_dlg_bar_lbl)
    _dlg_btn = _btn("Bắt đầu", Color("#5cc23a"), Color("#fffbe8"))
    _dlg_btn.custom_minimum_size = Vector2(0, 58)
    _dlg_btn.add_theme_font_size_override("font_size", 22)
    _dlg_btn.pressed.connect(_do_build)
    box.add_child(_dlg_btn)
    _dlg_msg = Label.new()
    _dlg_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _dlg_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _dlg_msg.add_theme_font_size_override("font_size", 14)
    _dlg_msg.add_theme_color_override("font_color", Color("#b0442a"))
    box.add_child(_dlg_msg)
    var close_b := Button.new()
    close_b.text = "Đóng"
    close_b.flat = true
    close_b.add_theme_color_override("font_color", Color("#8a6a4a"))
    close_b.pressed.connect(func() -> void: _dlg.visible = false)
    box.add_child(close_b)


func _open_dialog() -> void:
    if all_done():
        return
    var t: Dictionary = AREAS[area]["tasks"][done]
    _dlg_preview.area = area
    _dlg_preview.done = done + 1
    _dlg_preview.focus = done
    _dlg_preview.queue_redraw()
    _dlg_name.text = "Hãy bắt đầu: %s!" % t["name"]
    _dlg_reward.text = "⚡ +%d năng lượng" % ENERGY_REWARD + ("  ·  Rương thưởng" if done == 4 else "")
    _dlg_bar.value = done
    _dlg_bar_lbl.text = "%d/5 → Rương" % done
    _dlg_btn.text = "Bắt đầu  ·  %d xu" % int(t["cost"])
    var enough: bool = _game == null or int(_game.get("coins")) >= int(t["cost"])
    _dlg_msg.text = "" if enough else Vai.t("Chưa đủ xu rồi mẹ ơi. Bấm NẤU ĂN để kiếm thêm nha!")
    _dlg.visible = true


func _do_build() -> void:
    if all_done() or _game == null:
        return
    var t: Dictionary = AREAS[area]["tasks"][done]
    var cost: int = int(t["cost"])
    if not bool(_game.call("spend_coins", cost)):
        _dlg_msg.text = Vai.t("Chưa đủ xu rồi mẹ ơi. Bấm NẤU ĂN để kiếm thêm nha!")
        var tw := create_tween()
        tw.tween_property(_dlg_btn, "modulate", Color(1, 0.5, 0.5), 0.1)
        tw.tween_property(_dlg_btn, "modulate", Color.WHITE, 0.2)
        return
    _dlg.visible = false
    var sx: Variant = _game.get("sfx")
    if sx != null:
        sx.call("play", "build")   # búa gõ + máy khoan khi bắt đầu xây
    done += 1
    var finished := false
    if done >= 5:
        finished = true
    var new_done := done
    if finished:
        area += 1
        done = 0
    # lưu ngay (không mất tiến độ nếu tắt game giữa hoạt cảnh)
    _hammer.visible = false
    # hoạt cảnh xây: vật liệu bay vào chất đống, giàn giáo dựng lên, búa gõ, bụi bốc, công trình hiện ra
    _scene.focus = new_done - 1
    _scene.build_t = 0.0
    var tw2 := create_tween()
    tw2.tween_property(_scene, "build_t", 0.62, BUILD_ANIM * 0.62)
    tw2.tween_callback(func() -> void:
        _scene.done = new_done
        _scene.pop = 1.0)
    tw2.tween_property(_scene, "build_t", 1.0, BUILD_ANIM * 0.38)
    tw2.parallel().tween_property(_scene, "pop", 0.0, BUILD_ANIM * 0.38).set_trans(Tween.TRANS_SINE)
    tw2.tween_callback(func() -> void:
        _scene.build_t = -1.0
        if finished:
            get_tree().create_timer(0.8).timeout.connect(refresh)
        else:
            refresh()
        task_completed.emit(ENERGY_REWARD, finished))
    if _game != null and _game.has_method("_save_game"):
        _game.call_deferred("_save_game")


## Có bản mới: hiện nút cam dưới tên khu (bấm -> main tự tải trong game).
## Thông báo nổi ngắn giữa màn (vd "Khu đang quy hoạch" khi chạm/xây vào đất khóa).
func _toast(msg: String, icon: String = "🔒 ") -> void:
    if _root == null:
        return
    var old := _root.get_node_or_null("Toast")
    if old != null:
        old.queue_free()
    var l := Label.new()
    l.name = "Toast"
    l.text = icon + msg
    # câu ngắn để 1 dòng, KHÔNG tự xuống dòng: tự xuống dòng mà không có bề ngang tối thiểu -> mỗi chữ 1 dòng (hàng dọc)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if msg.length() > 22 else TextServer.AUTOWRAP_OFF
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.custom_minimum_size.x = minf(_root.size.x - 40.0, 380.0) if msg.length() > 22 else 0.0
    l.add_theme_font_size_override("font_size", 17)
    l.add_theme_color_override("font_color", Color("#7a4b22"))
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff6e3")
    sb.border_color = Color("#c08a52")
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(14)
    sb.content_margin_left = 16
    sb.content_margin_right = 16
    sb.content_margin_top = 8
    sb.content_margin_bottom = 8
    l.add_theme_stylebox_override("normal", sb)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(l)
    l.reset_size()
    l.position = Vector2((_root.size.x - l.size.x) * 0.5, _root.size.y * 0.3)
    var tw := l.create_tween()
    tw.tween_interval(1.4)
    tw.tween_property(l, "modulate:a", 0.0, 0.4)
    tw.tween_callback(l.queue_free)

func set_update(version_name: String) -> void:
    if _root == null:
        return
    if _upd_b == null:
        _upd_b = _btn("", Color("#ff7a3d"), Color.WHITE)
        _upd_b.custom_minimum_size = Vector2(0, 44)
        _upd_b.add_theme_font_size_override("font_size", 15)
        _upd_b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
        _upd_b.offset_top = 104
        _upd_b.offset_bottom = 148
        _upd_b.offset_left = -130
        _upd_b.offset_right = 130
        _upd_b.pressed.connect(func() -> void: update_pressed.emit())
        _root.add_child(_upd_b)
    _upd_b.text = "Có bản mới %s · Cập nhật" % version_name
    _upd_b.visible = true


func _process(d: float) -> void:
    if _root == null or not _root.visible:
        return
    _tick += d
    if _tick >= 1.0:
        _tick = 0.0
        _update_wheel()


func _update_wheel() -> void:
    if _wheel_b == null or _game == null:
        return
    var left := maxi(0, int(_game.get("spin_next")) - int(Time.get_unix_time_from_system()))
    _wheel_chu.text = "Vòng quay\n" + ("Miễn phí!" if left <= 0 else SpinWheel.fmt(left))
    _wheel_cham.visible = left <= 0


func _place_hammer() -> void:
    if _scene == null:
        return
    var p: Vector2 = _scene.hammer_point()
    _hammer.position = p - Vector2(_hammer.size.x / 2.0, _hammer.size.y)
    # búa trôi ra ngoài màn (đang phóng to) thì ẩn
    var vp := _scene.size
    _hammer.modulate.a = 1.0 if Rect2(Vector2(-20, 60), vp + Vector2(40, -60)).has_point(p) else 0.0


func _pill(c: Color) -> Label:
    var l := Label.new()
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    l.custom_minimum_size.y = 46
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", 19)
    l.add_theme_color_override("font_color", Color("#3b2a14"))
    var s := StyleBoxFlat.new()
    s.bg_color = Color("#fff8e6")
    s.border_color = c
    s.set_border_width_all(3)
    s.set_corner_radius_all(20)
    l.add_theme_stylebox_override("normal", s)
    return l


func _btn(t: String, bg: Color, fg: Color) -> Button:
    var b := Button.new()
    b.text = t
    b.custom_minimum_size = Vector2(0, 72)
    b.add_theme_font_size_override("font_size", 18)
    b.add_theme_color_override("font_color", fg)
    b.add_theme_color_override("font_hover_color", fg)
    b.add_theme_color_override("font_pressed_color", fg)
    for st in ["normal", "hover", "pressed", "focus"]:
        var s := StyleBoxFlat.new()
        s.bg_color = bg if st != "pressed" else bg.darkened(0.15)
        if st == "hover":
            s.bg_color = bg.lightened(0.08)
        s.set_corner_radius_all(18)
        s.border_color = Color(1, 1, 1, 0.85)
        s.set_border_width_all(3)
        s.shadow_color = Color(0, 0, 0, 0.25)
        s.shadow_size = 4
        s.shadow_offset = Vector2(0, 3)
        b.add_theme_stylebox_override(st, s)
    return b


func _bar(fill: Color) -> ProgressBar:
    var pb := ProgressBar.new()
    pb.min_value = 0
    pb.max_value = 5
    pb.show_percentage = false
    pb.custom_minimum_size = Vector2(0, 14)
    pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color("#6b4a2a")
    bg.set_corner_radius_all(8)
    var fg := StyleBoxFlat.new()
    fg.bg_color = fill
    fg.set_corner_radius_all(8)
    pb.add_theme_stylebox_override("background", bg)
    pb.add_theme_stylebox_override("fill", fg)
    return pb


# ================================================================== hình vẽ khu (tự vẽ, kiểu isometric)

const BUILD_ANIM := 2.6


class TownScene extends Control:
    signal view_changed
    signal locked_tapped(name: String)
    signal plot_tapped(i: int)
    ## ===== CẤU HÌNH BẢN ĐỒ KHU NHÀ HÀNG (đơn vị = ô lưới isometric, 1 ô ~ _s điểm ảnh) =====
    ## 22/12 chủ: xây xong khu nào thì khu đó Ở LẠI trên bản đồ; khu kế tiếp xây trên lô đất riêng bên cạnh.
    ## - PLOT_POS[i] = góc lô đất của khu i (khu 1 = Quán cơm ở gốc 0,0, không dời).
    ## - "plots" = cùng các lô đó (dùng để vẽ rào "Khu đang quy hoạch" + chạm). Khu i mở khi đã xây tới khu i.
    ## - Thêm khu mới: thêm 1 vị trí vào PLOT_POS và 1 dòng vào "plots" (gx = x - 0.4, gy = y - 0.4).
    ## - Chiều rộng / cao bản đồ = "world" (khung kéo xem tối đa, tính bằng ô). Kéo được tới mép world rồi dừng.
    const PLOT_POS := [Vector2(0.0, 0.0), Vector2(11.6, 0.0), Vector2(23.2, 0.0), Vector2(34.8, 0.0), Vector2(0.0, -13.2), Vector2(11.6, -13.2), Vector2(23.2, -13.2), Vector2(34.8, -13.2)]
    const MAP_CONFIG := {
        "world": Rect2(-14.0, -17.0, 64.0, 31.0),   # x, y, rộng, cao (ô) — chỉnh để bản đồ to/nhỏ hơn
        "plots": [
            {"gx": -0.4, "gy": -0.4, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 1
            {"gx": 11.2, "gy": -0.4, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 2
            {"gx": 22.8, "gy": -0.4, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 3
            {"gx": 34.4, "gy": -0.4, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 4
            {"gx": -0.4, "gy": -13.6, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 5
            {"gx": 11.2, "gy": -13.6, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 6
            {"gx": 22.8, "gy": -13.6, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 7
            {"gx": 34.4, "gy": -13.6, "w": 8.8, "d": 8.8, "name": "Khu đang quy hoạch"},   # khu 8
        ],
    }
    var _off := Vector2.ZERO   # dời gốc vẽ sang lô đất của khu đang vẽ
    var _drawing_other := false
    var _pulse := {}          # khu khóa -> độ nảy biển báo (0..1) khi vừa kéo tới / vừa chạm
    var _seen := {}
    var _press_at := Vector2(-1, -1)
    var _moved := 0.0

    func is_plot_open(i: int) -> bool:
        var plots: Array = MAP_CONFIG["plots"]
        return i >= 0 and i < plots.size() and i <= area

    ## Đưa camera về lô đất của khu đang xây.
    func center_on_area() -> void:
        center_on_plot(area)

    func center_on_plot(i: int) -> void:
        if preview or size.x <= 0.0:
            return
        _layout()
        look_at_grid(PLOT_POS[clampi(i, 0, PLOT_POS.size() - 1)] + Vector2(PLOT_MID, PLOT_MID))

    const PLOT_MID := 4.0   # tâm mỗi lô; pan = 0 thì lô 1 nằm giữa màn

    func look_at_grid(g: Vector2) -> void:
        if size.x <= 0.0:
            return
        _layout()
        var pp := g - Vector2(PLOT_MID, PLOT_MID)
        pan = -Vector2((pp.x - pp.y) * _s, (pp.x + pp.y) * _s * 0.5)
        _clamp_pan()

    ## Ô lưới (gx, gy) thuộc khu nào (-1 = ngoài các khu).
    func plot_at_grid(g: Vector2) -> int:
        var plots: Array = MAP_CONFIG["plots"]
        for i in plots.size():
            var pl: Dictionary = plots[i]
            if Rect2(float(pl["gx"]), float(pl["gy"]), float(pl["w"]), float(pl["d"])).has_point(g):
                return i
        return -1

    func screen_to_grid(p: Vector2) -> Vector2:
        _layout()
        var v := (p - _o) / _s
        return Vector2((v.x + 2.0 * v.y) * 0.5, (2.0 * v.y - v.x) * 0.5)

    ## Có được xây tại điểm màn hình này không (khu khóa -> không).
    func can_build_at(p: Vector2) -> bool:
        var i := plot_at_grid(screen_to_grid(p))
        return i >= 0 and is_plot_open(i)

    func _tap(p: Vector2) -> void:
        var i := plot_at_grid(screen_to_grid(p))
        if i >= 0 and not is_plot_open(i):
            _bump(i)
            locked_tapped.emit(String(MAP_CONFIG["plots"][i]["name"]))
        elif i >= 0 and build_t < 0.0:
            plot_tapped.emit(i)

    func _bump(i: int) -> void:
        _pulse[i] = 1.0
        var tw := create_tween()
        tw.tween_method(func(v: float) -> void:
            _pulse[i] = v
            queue_redraw(), 1.0, 0.0, 0.6)

    func _check_seen() -> void:
        # khu khóa vừa lọt vào màn hình -> biển báo nảy nhẹ 1 lần
        _off = Vector2.ZERO
        var plots: Array = MAP_CONFIG["plots"]
        var view := Rect2(Vector2.ZERO, size)
        for i in plots.size():
            if is_plot_open(i):
                continue
            var pl: Dictionary = plots[i]
            var inside := view.has_point(_iso(float(pl["gx"]) + float(pl["w"]) * 0.5, float(pl["gy"]) + float(pl["d"]) * 0.5))
            if inside and not _seen.get(i, false):
                _bump(i)
            _seen[i] = inside

    func _draw_locked_plots() -> void:
        _off = Vector2.ZERO
        var plots: Array = MAP_CONFIG["plots"]
        for i in plots.size():
            if is_plot_open(i):
                continue
            var pl: Dictionary = plots[i]
            var gx := float(pl["gx"])
            var gy := float(pl["gy"])
            var pw := float(pl["w"])
            var pd := float(pl["d"])
            # nền đất trống hơi nhạt + mép đất
            _tile(gx + 0.3, gy + 0.6, pw, pd, Color(0, 0, 0, 0.1))
            _tile(gx, gy, pw, pd, Color("#d8c08e"))
            _quad(_iso(gx, gy + pd), _iso(gx + pw, gy + pd), _iso(gx + pw, gy + pd, -0.3), _iso(gx, gy + pd, -0.3), Color("#a8875a"))
            _quad(_iso(gx + pw, gy), _iso(gx + pw, gy + pd), _iso(gx + pw, gy + pd, -0.3), _iso(gx + pw, gy, -0.3), Color("#b8946a"))
            # vài vạch cọc quy hoạch trên đất
            for k in 3:
                var sp := _iso(gx + pw * (0.25 + k * 0.25), gy + pd * 0.5)
                draw_line(sp, sp + Vector2(0, -0.5 * _s), Color("#8a6a42"), maxf(1.5, _s * 0.06))
                draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -0.5 * _s), sp + Vector2(0.3 * _s, -0.42 * _s), sp + Vector2(0, -0.34 * _s)]), Color("#ff8a65"))
            # hàng rào gỗ quanh khu + dây cảnh báo vàng-đen
            var corners := [Vector2(gx, gy), Vector2(gx + pw, gy), Vector2(gx + pw, gy + pd), Vector2(gx, gy + pd)]
            for e in 4:
                var a: Vector2 = corners[e]
                var b: Vector2 = corners[(e + 1) % 4]
                var n := 8
                for k in n + 1:
                    var q: Vector2 = a.lerp(b, float(k) / n)
                    var bp := _iso(q.x, q.y)
                    draw_line(bp, bp + Vector2(0, -0.55 * _s), Color("#9b6b3c"), maxf(2.0, _s * 0.09))
                    draw_circle(bp + Vector2(0, -0.56 * _s), maxf(1.0, _s * 0.05), Color("#c08a52"))
                var lw := maxf(2.0, _s * 0.08)
                draw_line(_iso(a.x, a.y, 0.42), _iso(b.x, b.y, 0.42), Color("#f6c945"), lw)
                for k in 8:
                    var t0 := (k + 0.25) / 8.0
                    var t1 := (k + 0.6) / 8.0
                    var q0: Vector2 = a.lerp(b, t0)
                    var q1: Vector2 = a.lerp(b, t1)
                    draw_line(_iso(q0.x, q0.y, 0.42), _iso(q1.x, q1.y, 0.42), Color("#3b3326"), lw)
                draw_line(_iso(a.x, a.y, 0.22), _iso(b.x, b.y, 0.22), Color("#b98552"), maxf(1.5, _s * 0.06))
            # biển báo + ổ khóa ở giữa khu (nảy nhẹ khi vừa tới / vừa chạm)
            var bump := float(_pulse.get(i, 0.0))
            var c := _iso(gx + pw * 0.5, gy + pd * 0.5) + Vector2(0, -sin(bump * PI) * 0.6 * _s)
            draw_line(c, c + Vector2(0, -1.3 * _s), Color("#7a5230"), maxf(3.0, _s * 0.14))
            var fs := int(clampf(_s * 0.42, 11.0, 22.0))
            var f := ThemeDB.fallback_font
            var label := String(pl["name"])
            var tw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
            var board := Rect2(c + Vector2(-tw * 0.5 - fs * 1.9, -1.3 * _s - fs * 1.9), Vector2(tw + fs * 2.6, fs * 1.9))
            var sb := StyleBoxFlat.new()
            sb.bg_color = Color("#fff6e3")
            sb.border_color = Color("#c08a52")
            sb.set_border_width_all(int(maxf(2.0, fs * 0.16)))
            sb.set_corner_radius_all(int(fs * 0.6))
            sb.shadow_color = Color(0, 0, 0, 0.2)
            sb.shadow_size = 4
            sb.shadow_offset = Vector2(0, 2)
            draw_style_box(sb, board)
            # ổ khóa nhỏ
            var lc := board.position + Vector2(fs * 1.05, board.size.y * 0.56)
            draw_arc(lc + Vector2(0, -fs * 0.28), fs * 0.26, PI, TAU, 12, Color("#8a8f99"), maxf(2.0, fs * 0.12))
            var lb := StyleBoxFlat.new()
            lb.bg_color = Color("#f2b33d")
            lb.set_corner_radius_all(int(fs * 0.14))
            draw_style_box(lb, Rect2(lc + Vector2(-fs * 0.38, -fs * 0.3), Vector2(fs * 0.76, fs * 0.62)))
            draw_circle(lc + Vector2(0, -fs * 0.02), fs * 0.08, Color("#6b4a1f"))
            draw_string(f, Vector2(board.position.x + fs * 1.8, board.position.y + board.size.y * 0.5 + fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#7a4b22"))
    ## Hoạt cảnh xây (0..1), -1 = không chạy.
    var build_t := -1.0:
        set(v):
            build_t = v
            queue_redraw()
    var area := 0
    ## Phóng to / thu nhỏ + kéo xem (chụm 2 ngón, lăn chuột, kéo 1 ngón). Chỉ màn chính, không áp cho ảnh xem trước.
    var zoom := 1.0
    var pan := Vector2.ZERO
    const ZOOM_MIN := 0.7
    const ZOOM_MAX := 2.6
    ## Hình vẽ (ChatGPT) theo khu: [ảnh k, gx, gy, rộng (đơn vị ô), hiện từ done>=, ẩn khi done>=, là nền]
    ## Ảnh: assets/town/k<khu>_<k>.png. Nền (sàn, ruộng) vẽ trước, đồ vật vẽ theo thứ tự xa -> gần.
    const ART := {
        0: [[1, 4.8, 3.6, 8.0, 0, 2, false], [2, 4.8, 3.6, 8.0, 2, 3, false], [3, 4.8, 3.6, 8.0, 3, 99, false],
            [4, 2.2, 7.6, 4.2, 4, 99, false], [5, 7.6, 7.0, 4.2, 5, 99, false], [6, 4.2, 7.4, 4.6, 0, 1, false]],
        1: [[6, 4.4, 4.8, 6.0, 0, 1, false], [1, 4.4, 5.6, 8.5, 1, 2, true], [2, 4.4, 5.6, 8.5, 2, 99, true],
            [3, 7.4, 2.0, 4.0, 3, 99, false], [4, 1.6, 7.4, 3.6, 4, 99, false], [5, 7.8, 7.8, 4.6, 5, 99, false]],
        2: [[6, 4.2, 5.0, 5.0, 0, 1, false], [1, 4.4, 5.4, 9.5, 1, 99, true], [2, 6.8, 3.2, 5.0, 2, 99, false],
            [3, 2.4, 7.8, 4.8, 3, 99, false], [4, 1.2, 2.4, 3.8, 4, 99, false], [5, 7.8, 7.6, 4.0, 5, 99, false]],
        3: [[6, 4.2, 5.0, 5.0, 0, 1, false], [1, 4.4, 5.8, 9.0, 1, 99, true], [2, 2.6, 3.0, 4.6, 2, 99, false],
            [3, 6.6, 3.2, 4.6, 3, 99, false], [4, 3.0, 7.4, 3.8, 4, 99, false], [5, 7.6, 7.6, 4.6, 5, 99, false]],
        4: [[6, 4.2, 5.0, 4.6, 0, 1, false], [1, 4.4, 5.8, 9.0, 1, 2, true], [2, 4.4, 5.8, 9.0, 2, 99, true],
            [3, 7.2, 2.0, 3.6, 3, 99, false], [4, 4.4, 4.6, 2.2, 4, 99, false], [5, 2.0, 7.6, 3.8, 5, 99, false]],
        5: [[7, 4.2, 7.4, 4.6, 0, 1, false], [3, 2.0, 7.8, 3.8, 1, 99, false], [2, 7.6, 5.6, 4.2, 2, 99, false],
            [1, 4.6, 3.0, 7.0, 3, 99, false], [4, 5.2, 7.8, 3.2, 4, 99, false], [5, 1.2, 4.8, 2.8, 4, 99, false],
            [6, 3.8, 6.0, 3.6, 5, 99, false]],
        6: [[6, 4.2, 5.4, 5.0, 0, 1, false], [1, 4.4, 5.8, 9.0, 1, 99, true], [2, 7.7, 5.6, 4.2, 2, 99, false],
            [3, 1.4, 3.6, 3.0, 3, 99, false], [4, 3.6, 7.9, 3.8, 4, 99, false], [5, 5.6, 2.2, 4.6, 5, 99, false]],
        7: [[6, 4.2, 5.0, 5.0, 0, 1, false], [1, 4.4, 5.6, 9.0, 2, 99, true], [2, 4.9, 2.9, 7.4, 3, 99, false],
            [3, 1.3, 6.2, 4.0, 4, 99, false], [4, 7.0, 7.2, 4.4, 5, 99, false]],
    }
    static var _tex := {}

    func _art_tex(k: int) -> Texture2D:
        var path := "res://assets/town/k%d_%d.png" % [area + 1, k]
        if not _tex.has(path):
            _tex[path] = load(path) if ResourceLoader.exists(path) else null
        return _tex[path]

    func _draw_art() -> void:
        var list: Array = []
        for it in ART[area]:
            var e: Array = it
            if done >= int(e[4]) and done < int(e[5]):
                list.append(e)
        list.sort_custom(func(x: Array, y: Array) -> bool:
            if bool(x[6]) != bool(y[6]):
                return bool(x[6])
            return float(x[1]) + float(x[2]) < float(y[1]) + float(y[2]))
        for e in list:
            var tex := _art_tex(int(e[0]))
            if tex == null:
                continue
            var wpx := float(e[3]) * _s * 1.15
            var hpx := wpx * tex.get_height() / maxf(1.0, float(tex.get_width()))
            var base := _iso(float(e[1]) + 0.7, float(e[2]) - 0.7)  # dời sang phải cho cân khu đất
            # món vừa xây nảy nhẹ khi hiện ra
            var bounce := 1.0
            if pop > 0.0 and not _drawing_other and int(e[4]) == done and int(e[4]) > 0:
                bounce = 1.0 + 0.12 * sin(pop * PI)
            var sz := Vector2(wpx, hpx) * bounce
            draw_texture_rect(tex, Rect2(base - Vector2(sz.x / 2.0, sz.y * 0.86), sz), false, _hl(int(e[4]) - 1))

    var _touches := {}
    var _pinch_d := 0.0
    var done := 0
    var focus := -1
    var pop := 0.0:
        set(v):
            pop = v
            queue_redraw()
    var preview := false
    var _o := Vector2.ZERO
    var _s := 30.0

    func _notification(what: int) -> void:
        if what == NOTIFICATION_RESIZED:
            queue_redraw()

    func hammer_point() -> Vector2:
        _layout()
        _off = Vector2.ZERO if preview else PLOT_POS[clampi(area, 0, PLOT_POS.size() - 1)]
        var hp := _iso(3.5, 1.0) + Vector2(0, -_s * 3.6)
        _off = Vector2.ZERO
        return hp

    func _layout() -> void:
        var w := size.x
        var h := size.y
        if preview:
            _s = minf(w / 17.0, h / 9.5)
            _o = Vector2(w * 0.5, h * 0.6 - _s * 4.0)
        else:
            _s = minf(w / 12.5, h / 20.0) * zoom
            _o = Vector2(w * 0.5, h * 0.50 - _s * 4.0) + pan

    func _zoom_at(factor: float, at: Vector2) -> void:
        var nz := clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX)
        if is_equal_approx(nz, zoom):
            return
        # giữ điểm dưới ngón tay đứng yên khi phóng
        _layout()
        var before := (at - _o) / _s
        zoom = nz
        _layout()
        pan += at - (_o + before * _s)
        _clamp_pan()

    func _clamp_pan() -> void:
        # world (MAP_CONFIG) -> khung điểm ảnh quanh gốc _o; tâm màn hình không được ra ngoài khung đó
        _layout()
        var wr: Rect2 = MAP_CONFIG["world"]
        var lo := Vector2(INF, INF)
        var hi := Vector2(-INF, -INF)
        for g in [wr.position, Vector2(wr.end.x, wr.position.y), wr.end, Vector2(wr.position.x, wr.end.y)]:
            var v := Vector2((g.x - g.y) * _s, (g.x + g.y) * _s * 0.5)
            lo = lo.min(v)
            hi = hi.max(v)
        var base := _o - pan
        var c := size * 0.5
        var pmin := c - base - hi
        var pmax := c - base - lo
        pan = Vector2(clampf(pan.x, minf(pmin.x, pmax.x), maxf(pmin.x, pmax.x)), clampf(pan.y, minf(pmin.y, pmax.y), maxf(pmin.y, pmax.y)))
        _layout()
        _check_seen()
        queue_redraw()
        view_changed.emit()

    func _gui_input(e: InputEvent) -> void:
        if preview:
            return
        if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
            var ml := e as InputEventMouseButton
            if ml.pressed:
                _press_at = ml.position
                _moved = 0.0
            elif _press_at.x >= 0.0 and _moved < 12.0:
                _tap(ml.position)
                _press_at = Vector2(-1, -1)
        if e is InputEventMouseButton:
            var mb := e as InputEventMouseButton
            if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
                _zoom_at(1.12, mb.position)
            elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
                _zoom_at(1.0 / 1.12, mb.position)
        elif e is InputEventMagnifyGesture:
            var mg := e as InputEventMagnifyGesture
            _zoom_at(mg.factor, mg.position)
        elif e is InputEventScreenTouch:
            var st := e as InputEventScreenTouch
            if st.pressed:
                _touches[st.index] = st.position
                if _touches.size() == 1:
                    _press_at = st.position
                    _moved = 0.0
            else:
                _touches.erase(st.index)
                if _touches.is_empty() and _press_at.x >= 0.0 and _moved < 12.0:
                    _tap(st.position)
                _press_at = Vector2(-1, -1)
            _pinch_d = 0.0
        elif e is InputEventScreenDrag:
            var sd := e as InputEventScreenDrag
            _touches[sd.index] = sd.position
            if _touches.size() >= 2:
                var ps: Array = _touches.values()
                var a: Vector2 = ps[0]
                var b: Vector2 = ps[1]
                var d := a.distance_to(b)
                if _pinch_d > 0.0 and d > 0.0:
                    _zoom_at(d / _pinch_d, (a + b) * 0.5)
                _pinch_d = d
            else:
                pan += sd.relative
                _moved += sd.relative.length()
                _clamp_pan()
        elif e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and not DisplayServer.is_touchscreen_available():
            pan += (e as InputEventMouseMotion).relative
            _moved += (e as InputEventMouseMotion).relative.length()
            _clamp_pan()

    func _iso(gx: float, gy: float, gz: float = 0.0) -> Vector2:
        gx += _off.x
        gy += _off.y
        return _o + Vector2((gx - gy) * _s, (gx + gy) * _s * 0.5 - gz * _s)

    func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
        draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)

    func _tile(gx: float, gy: float, w: float, d: float, col: Color, z: float = 0.0) -> void:
        _quad(_iso(gx, gy, z), _iso(gx + w, gy, z), _iso(gx + w, gy + d, z), _iso(gx, gy + d, z), col)

    ## Khối hộp: đáy (gx,gy) rộng w (trục x) sâu d (trục y) cao h.
    func _box(gx: float, gy: float, w: float, d: float, h: float, top: Color, left: Color, right: Color, z: float = 0.0) -> void:
        # bóng đổ mềm dưới khối
        if z == 0.0 and h > 0.3:
            _quad(_iso(gx + 0.25, gy + d), _iso(gx + w + 0.25, gy + d), _iso(gx + w + 0.6, gy + d + 0.45), _iso(gx + 0.6, gy + d + 0.45), Color(0, 0, 0, 0.12))
        _quad(_iso(gx, gy + d, z), _iso(gx + w, gy + d, z), _iso(gx + w, gy + d, z + h), _iso(gx, gy + d, z + h), left)
        _quad(_iso(gx + w, gy, z), _iso(gx + w, gy + d, z), _iso(gx + w, gy + d, z + h), _iso(gx + w, gy, z + h), right)
        _tile(gx, gy, w, d, top, z + h)
        # viền tối kiểu tranh hoạt hình
        var ol := left.darkened(0.45)
        ol.a = 0.85
        var lw := maxf(1.2, _s * 0.05)
        draw_polyline(PackedVector2Array([_iso(gx, gy + d, z + h), _iso(gx, gy + d, z), _iso(gx + w, gy + d, z), _iso(gx + w, gy, z), _iso(gx + w, gy, z + h), _iso(gx, gy, z + h), _iso(gx, gy + d, z + h), _iso(gx + w, gy + d, z + h), _iso(gx + w, gy, z + h)]), ol, lw)
        draw_line(_iso(gx + w, gy + d, z), _iso(gx + w, gy + d, z + h), ol, lw)

    func _circle(p: Vector2, r: float, c: Color) -> void:
        draw_circle(p, r * _s, c)

    func _text(p: Vector2, t: String, fs: int, c: Color) -> void:
        var f := ThemeDB.fallback_font
        var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        draw_string(f, p - Vector2(tw / 2.0, -fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

    func _draw() -> void:
        _layout()
        _off = Vector2.ZERO
        var w := size.x
        var h := size.y
        # nền: cỏ có mảng sáng/tối + bụi cỏ + hoa (vẽ cố định theo seed để không nhấp nháy)
        draw_rect(Rect2(0, 0, w, h), Color("#7fca5c"))
        var rng := RandomNumberGenerator.new()
        rng.seed = 7
        for i in 28:
            var pp := Vector2(rng.randf() * w, rng.randf() * h)
            draw_circle(pp, rng.randf_range(24, 70), Color("#8fd66a") if i % 2 == 0 else Color("#74bd52"))
        if not preview:
            # vỉa hè + đường nhựa + vạch + đèn đường
            var wr: Rect2 = MAP_CONFIG["world"]
            var rx0 := wr.position.x
            var rx1 := wr.end.x
            draw_colored_polygon(PackedVector2Array([_iso(rx0, -3.0), _iso(rx1, -3.0), _iso(rx1, -0.6), _iso(rx0, -0.6)]), Color("#f1c9c9"))
            draw_colored_polygon(PackedVector2Array([_iso(rx0, -2.6), _iso(rx1, -2.6), _iso(rx1, -1.0), _iso(rx0, -1.0)]), Color("#7d808a"))
            draw_line(_iso(rx0, -1.0), _iso(rx1, -1.0), Color("#e8e2d6"), 3)
            draw_line(_iso(rx0, -2.6), _iso(rx1, -2.6), Color("#e8e2d6"), 3)
            for i in int((rx1 - rx0) / 2.0):
                draw_line(_iso(rx0 + 1 + i * 2.0, -1.8), _iso(rx0 + 1.8 + i * 2.0, -1.8), Color("#ffffff"), 3)
            for i in int((rx1 - rx0) / 3.5):
                var lp := _iso(rx0 + 1.5 + i * 3.5, -0.75)
                draw_line(lp, lp + Vector2(0, -1.6 * _s), Color("#2f5a4a"), 3)
                draw_circle(lp + Vector2(0, -1.7 * _s), 0.18 * _s, Color("#fff3b0"))
                draw_circle(lp + Vector2(0, -1.7 * _s), 0.28 * _s, Color(1, 0.95, 0.6, 0.25))
            # hàng rào cây xanh dọc đường
            for i in int((rx1 - rx0) / 0.8):
                var hp := _iso(rx0 + i * 0.8, -0.3)
                draw_circle(hp + Vector2(0, -0.25 * _s), 0.34 * _s, Color("#3e9a3a"))
                draw_circle(hp + Vector2(-0.1 * _s, -0.36 * _s), 0.16 * _s, Color("#5cb84a"))
            # bãi cát + vỏ sò + sông có sóng
            draw_colored_polygon(PackedVector2Array([_iso(rx0, 8.8), _iso(rx1, 8.8), _iso(rx1, 10.2), _iso(rx0, 10.2)]), Color("#f5dc9a"))
            for i in 9:
                var sp := _iso(-2 + i * 1.7, 9.4 + (i % 3) * 0.2)
                draw_circle(sp, 3, Color("#ffd8d0"))
            draw_colored_polygon(PackedVector2Array([_iso(rx0, 10.2), _iso(rx1, 10.2), _iso(rx1, 40), _iso(rx0, 40)]), Color("#3f9be0"))
            draw_colored_polygon(PackedVector2Array([_iso(rx0, 10.2), _iso(rx1, 10.2), _iso(rx1, 10.9), _iso(rx0, 10.9)]), Color("#7cc7f2"))
            for i in 18:
                var wp := _iso(-4 + (i % 6) * 3.0 + int(i / 6.0) * 1.2, 11.5 + int(i / 6.0) * 1.6)
                draw_arc(wp, 0.35 * _s, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.55), 2)
            # cây quanh khu
            for tp in [Vector2(-1.6, 1.0), Vector2(-1.4, 4.2), Vector2(-1.8, 7.0), Vector2(9.4, 0.4), Vector2(9.8, 3.6), Vector2(9.2, 6.8)]:
                _tree(tp.x, tp.y, 1.0)
            # hoa nhỏ
            for i in 30:
                var fp := Vector2(rng.randf() * w, rng.randf() * h)
                draw_circle(fp, 3, [Color("#ff8fb1"), Color("#fff176"), Color("#ffffff")][i % 3])
        if preview:
            _off = Vector2.ZERO
            _draw_one_area()
        else:
            _draw_locked_plots()
            # các khu đã xây xong vẫn đứng nguyên trên lô của mình; khu đang xây ở lô kế tiếp
            var cur := clampi(area, 0, PLOT_POS.size() - 1)
            var cur_done := done
            var cur_focus := focus
            var order: Array = range(cur + 1)
            order.sort_custom(func(x: int, y: int) -> bool:
                return (PLOT_POS[x] as Vector2).x + (PLOT_POS[x] as Vector2).y < (PLOT_POS[y] as Vector2).x + (PLOT_POS[y] as Vector2).y)
            for i in order:
                _off = PLOT_POS[i]
                area = i
                done = cur_done if i == cur else 5
                focus = cur_focus if i == cur else -1
                _drawing_other = i != cur
                _draw_one_area()
            area = cur
            done = cur_done
            focus = cur_focus
            _drawing_other = false
            _off = PLOT_POS[cur]
        if pop > 0.0:
            _pop_fx()
        if build_t >= 0.0 and not preview:
            _build_fx()
        if not preview:
            _clouds()
        _off = Vector2.ZERO

    func _draw_one_area() -> void:
        # nền đất của khu (có bóng)
        _tile(-0.1, 0.2, 8.8, 8.8, Color(0, 0, 0, 0.15))
        _tile(-0.4, -0.4, 8.8, 8.8, Color("#c9a86a"))
        _quad(_iso(-0.4, 8.4), _iso(8.4, 8.4), _iso(8.4, 8.4, -0.35), _iso(-0.4, 8.4, -0.35), Color("#8f6a3a"))
        _quad(_iso(8.4, -0.4), _iso(8.4, 8.4), _iso(8.4, 8.4, -0.35), _iso(8.4, -0.4, -0.35), Color("#a57c46"))
        if ART.has(area) and ResourceLoader.exists("res://assets/town/k%d_1.png" % (area + 1)):
            _draw_art()
        else:
            match area:
                0: _area_quan()
                1: _area_vuon()
                2: _area_ben()
                3: _area_cho()
                4: _area_ruong()
                5: _area_truong()
                6: _area_bien()
                _: _area_dinh()

    func _pop_fx() -> void:
        var p := _iso(3.5, 3.5, 1.5)
        for i in 10:
            var ang := TAU * i / 10.0
            var r := (1.0 - pop) * 3.2 + 0.6
            draw_circle(p + Vector2(cos(ang), sin(ang) * 0.6) * r * _s, 0.22 * _s * pop + 2, Color(1, 0.95, 0.7, pop))

    func _clouds() -> void:
        var w := size.x
        var h := size.y
        var c := Color(1, 1, 1, 0.95)
        var sh := Color(0.78, 0.86, 0.95, 0.9)
        for p in [Vector2(0.02, 0.12), Vector2(0.95, 0.08), Vector2(0.98, 0.55), Vector2(0.0, 0.62), Vector2(0.9, 0.9)]:
            var cp := Vector2(p.x * w, p.y * h)
            for k in 5:
                draw_circle(cp + Vector2((k - 2) * 26, (k % 2) * 12 + 8), 40 - abs(k - 2) * 6, sh)
            for k in 5:
                draw_circle(cp + Vector2((k - 2) * 26, (k % 2) * 12), 40 - abs(k - 2) * 6, c)
        var lock := Vector2(0.06 * w + 30, 0.62 * h)
        draw_circle(lock, 22, Color("#5aa9e6"))
        _text(lock, "🔒", 18, Color.WHITE)

    # ---- chung: rác, ván gãy, đá (trạng thái hư hỏng)
    func _rubble(spots: Array) -> void:
        for s in spots:
            var v: Vector2 = s
            var p := _iso(v.x, v.y)
            draw_colored_polygon(PackedVector2Array([p + Vector2(-0.5, 0) * _s, p + Vector2(-0.2, -0.45) * _s, p + Vector2(0.3, -0.35) * _s, p + Vector2(0.5, 0) * _s]), Color("#b89560"))
            draw_line(p + Vector2(-0.7, -0.1) * _s, p + Vector2(0.6, -0.5) * _s, Color("#7a5230"), 4)
            draw_circle(p + Vector2(0.55, -0.05) * _s, 0.18 * _s, Color("#8e8e8e"))

    func _weeds(spots: Array) -> void:
        for s in spots:
            var v: Vector2 = s
            var p := _iso(v.x, v.y)
            for k in 4:
                draw_line(p + Vector2((k - 1.5) * 0.12 * _s, 0), p + Vector2((k - 1.5) * 0.25 * _s, -0.45 * _s), Color("#4d7a2a"), 3)

    func _hl(i: int) -> Color:
        return Color(1, 1, 0.75, 1) if (preview and focus == i) else Color.WHITE

    func _tree(gx: float, gy: float, sc: float = 1.0) -> void:
        var b := _iso(gx, gy)
        var k := _s * sc
        draw_set_transform(b + Vector2(0.25 * k, 0.05 * k), 0, Vector2(1, 0.45))
        draw_circle(Vector2.ZERO, 0.7 * k, Color(0, 0, 0, 0.16))
        draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
        draw_line(b, b + Vector2(0, -1.0 * k), Color("#6b4423"), maxf(4.0, 0.2 * k))
        draw_circle(b + Vector2(0, -1.35 * k), 0.72 * k, Color("#2f7f2f"))
        draw_circle(b + Vector2(-0.38 * k, -1.05 * k), 0.5 * k, Color("#3f9a3a"))
        draw_circle(b + Vector2(0.4 * k, -1.1 * k), 0.5 * k, Color("#3a9136"))
        draw_circle(b + Vector2(-0.15 * k, -1.6 * k), 0.38 * k, Color("#5cb84a"))
        draw_circle(b + Vector2(-0.28 * k, -1.72 * k), 0.14 * k, Color("#8fdc6a"))

    # ---- Khu 1: quán cơm
    func _area_quan() -> void:
        if done >= 1:
            for i in 8:
                for j in 8:
                    _tile(i, j, 1, 1, Color("#f3e2b8") if (i + j) % 2 == 0 else Color("#e6cf98"))
        else:
            _weeds([Vector2(0.5, 6.5), Vector2(6.8, 7.0), Vector2(7.2, 1.0)])
        _tree(-0.2, 7.6, 1.1)
        # tường
        var wall_top := Color("#f6d66a") if done >= 3 else Color("#bdb6a8")
        var wall_l := Color("#e8b94a") if done >= 3 else Color("#a39c8f")
        var wall_r := Color("#f2c95a") if done >= 3 else Color("#b0a99b")
        _box(1, 0.5, 5, 3.2, 2.2, wall_top, wall_l, wall_r)
        if done < 3:
            draw_polyline(PackedVector2Array([_iso(2, 3.7, 1.8), _iso(2.4, 3.7, 1.2), _iso(2.2, 3.7, 0.7)]), Color("#5e574b"), 2)
            draw_polyline(PackedVector2Array([_iso(6, 1.5, 1.9), _iso(6, 2.0, 1.4), _iso(6, 1.8, 0.8)]), Color("#5e574b"), 2)
        # cửa + cửa sổ
        _quad(_iso(3, 3.7, 0), _iso(4, 3.7, 0), _iso(4, 3.7, 1.5), _iso(3, 3.7, 1.5), Color("#7a4a26") if done >= 3 else Color("#5a4a3a"))
        for wx in [1.5, 4.6]:
            _quad(_iso(wx, 3.7, 0.8), _iso(wx + 0.9, 3.7, 0.8), _iso(wx + 0.9, 3.7, 1.6), _iso(wx, 3.7, 1.6), Color("#9fdcf0") if done >= 3 else Color("#55606a"))
        # mái
        var rc := Color("#d9583b") if done >= 2 else Color("#7d5a46")
        var rc2 := Color("#c44a30") if done >= 2 else Color("#6a4a38")
        draw_colored_polygon(PackedVector2Array([_iso(0.6, 4.1, 2.2), _iso(6.4, 4.1, 2.2), _iso(6.4, 2.1, 3.4), _iso(0.6, 2.1, 3.4)]), rc * _hl(1))
        draw_colored_polygon(PackedVector2Array([_iso(6.4, 0.1, 2.2), _iso(6.4, 4.1, 2.2), _iso(6.4, 2.1, 3.4)]), rc2 * _hl(1))
        if done >= 2:
            for k in 7:
                var t := k / 6.0
                draw_line(_iso(0.6 + 5.8 * t, 4.1, 2.2), _iso(0.6 + 5.8 * t, 2.1, 3.4), Color("#a83a22"), 2)
        else:
            for hp in [Vector2(2.0, 3.3), Vector2(4.5, 2.8), Vector2(5.5, 3.6)]:
                var c := _iso(hp.x, hp.y, 2.2 + (4.1 - hp.y) * 0.6)
                draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 0), c + Vector2(-2, -8), c + Vector2(12, -2), c + Vector2(4, 7)]), Color("#2b2018"))
        # bàn ghế
        if done >= 4:
            for tp in [Vector2(1.6, 5.3), Vector2(3.8, 5.6), Vector2(6.0, 5.3), Vector2(2.6, 7.0), Vector2(5.0, 7.1)]:
                _box(tp.x - 0.35, tp.y - 0.35, 0.7, 0.7, 0.55, Color("#ffffff") * _hl(3), Color("#d84b4b"), Color("#e86a6a"))
                for sp in [Vector2(-0.7, 0), Vector2(0.7, 0)]:
                    _box(tp.x + sp.x - 0.15, tp.y + sp.y - 0.15, 0.3, 0.3, 0.3, Color("#c98a4a"), Color("#9a6a3a"), Color("#b07a40"))
        # đèn lồng + biển
        if done >= 5:
            for lx in [1.2, 2.6, 4.0, 5.4]:
                var top := _iso(lx, 4.1, 2.2)
                draw_line(top, top + Vector2(0, 10), Color("#5a3a1a"), 2)
                draw_circle(top + Vector2(0, 20), 9, Color("#e8302a") * _hl(4))
                draw_circle(top + Vector2(0, 20), 4, Color("#ffd23f"))
            var sa := _iso(2.2, 3.72, 1.65)
            var sb := _iso(4.8, 3.72, 1.65)
            draw_colored_polygon(PackedVector2Array([sa + Vector2(-4, -22), sb + Vector2(4, -22), sb + Vector2(4, 3), sa + Vector2(-4, 3)]), Color("#ffcf4a") * _hl(4)); draw_colored_polygon(PackedVector2Array([sa + Vector2(-1, -19), sb + Vector2(1, -19), sb, sa]), Color("#4a2410"))
            _text((sa + sb) / 2.0 + Vector2(0, -9), "QUÁN CƠM BẾP NHỎ", int(_s * 0.36) + 6, Color("#ffe27a"))
        if done < 1:
            _rubble([Vector2(1.5, 5.5), Vector2(4.2, 6.2), Vector2(6.4, 5.0), Vector2(2.8, 7.2)])

    # ---- Khu 2: vườn rau
    func _area_vuon() -> void:
        if done < 1:
            _weeds([Vector2(1, 1), Vector2(2.5, 3), Vector2(5, 2), Vector2(6, 5), Vector2(3, 6), Vector2(1.5, 7), Vector2(6.5, 7)])
            _rubble([Vector2(4, 4)])
        else:
            _tile(0.2, 0.2, 7.6, 7.6, Color("#a77a48"))
        if done >= 2:
            for r in 4:
                _box(0.6, 0.6 + r * 1.2, 3.4, 0.7, 0.2, Color("#6b4a2a"), Color("#5a3d22"), Color("#7a5530"))
                for k in 6:
                    var p := _iso(0.9 + k * 0.55, 0.95 + r * 1.2, 0.2)
                    draw_circle(p + Vector2(0, -4), 6, Color("#4fbf4a") * _hl(1))
        if done >= 3:
            for px in [4.6, 6.0, 7.4]:
                for py in [0.8, 3.2]:
                    var b := _iso(px, py)
                    draw_line(b, b + Vector2(0, -1.8 * _s), Color("#c9a24a"), 4)
            _tile(4.6, 0.8, 2.8, 2.4, Color(0.3, 0.7, 0.3, 0.85) * _hl(2), 1.8)
            for k in 5:
                draw_circle(_iso(5 + k * 0.5, 2.0, 1.5), 5, Color("#e8d23a"))
        if done >= 4:
            var c := _iso(5.8, 5.6)
            draw_rect(Rect2(c.x - 0.8 * _s, c.y - 1.0 * _s, 1.6 * _s, 1.0 * _s), Color("#9a9a9a") * _hl(3))
            draw_circle(c + Vector2(0, -1.0 * _s), 0.8 * _s, Color("#b5b5b5"))
            draw_circle(c + Vector2(0, -1.0 * _s), 0.6 * _s, Color("#3a7ab8"))
            draw_line(c + Vector2(-0.9 * _s, -1.0 * _s), c + Vector2(-0.9 * _s, -2.2 * _s), Color("#7a5230"), 4)
            draw_line(c + Vector2(0.9 * _s, -1.0 * _s), c + Vector2(0.9 * _s, -2.2 * _s), Color("#7a5230"), 4)
            draw_line(c + Vector2(-0.9 * _s, -2.2 * _s), c + Vector2(0.9 * _s, -2.2 * _s), Color("#7a5230"), 4)
        if done >= 5:
            for i in 17:
                var t := i / 16.0
                for edge in [[Vector2(0, 8), Vector2(8, 8)], [Vector2(8, 0), Vector2(8, 8)]]:
                    var a: Vector2 = edge[0]
                    var bb: Vector2 = edge[1]
                    var g := a.lerp(bb, t)
                    var p := _iso(g.x, g.y)
                    draw_line(p, p + Vector2(0, -0.9 * _s), Color("#d8b45a") * _hl(4), 4)
        _tree(-0.3, 4.0, 1.2)

    # ---- Khu 3: bến sông
    func _area_ben() -> void:
        draw_colored_polygon(PackedVector2Array([_iso(4.2, -0.4), _iso(8.4, -0.4), _iso(8.4, 8.4), _iso(4.2, 8.4)]), Color("#4aa3df"))
        for k in 6:
            draw_line(_iso(5, 1 + k * 1.2), _iso(5.8, 1 + k * 1.2), Color(1, 1, 1, 0.5), 2)
        if done < 1:
            _rubble([Vector2(1.5, 2), Vector2(3, 5), Vector2(2, 7)])
            _weeds([Vector2(3.5, 1), Vector2(0.8, 4.5)])
        else:
            _tile(-0.4, -0.4, 4.6, 8.8, Color("#ecd59a"))
        if done >= 2:
            _box(3.6, 3.4, 4.8, 1.0, 0.25, Color("#d8b45a") * _hl(1), Color("#a88440"), Color("#c09a4a"), 0.3)
            for k in 6:
                var p := _iso(3.8 + k * 0.9, 3.4, 0.3)
                draw_line(p, p + Vector2(0, 0.6 * _s), Color("#8a6a2a"), 3)
        if done >= 3:
            var c := _iso(6.3, 6.4)
            draw_colored_polygon(PackedVector2Array([c + Vector2(-1.4 * _s, -0.2 * _s), c + Vector2(1.4 * _s, -0.2 * _s), c + Vector2(0.9 * _s, 0.4 * _s), c + Vector2(-0.9 * _s, 0.4 * _s)]), Color("#8a5a2a") * _hl(2))
            draw_circle(c + Vector2(0.2 * _s, -0.7 * _s), 0.45 * _s, Color("#e9d49a"))
        if done >= 4:
            for p in [Vector2(0.4, 0.8), Vector2(0.4, 3.0), Vector2(0.4, 5.2), Vector2(0.4, 7.4)]:
                var b := _iso(p.x, p.y)
                draw_line(b, b + Vector2(0.2 * _s, -2.2 * _s), Color("#9a6a3a") * _hl(3), 6)
                var tp := b + Vector2(0.2 * _s, -2.2 * _s)
                for k in 5:
                    var ang := -PI * 0.1 - PI * 0.8 * k / 4.0
                    draw_line(tp, tp + Vector2(cos(ang), sin(ang) * 0.5 + 0.35) * 1.0 * _s, Color("#3f9a3a"), 5)
        if done >= 5:
            _box(2.2, 2.0, 1.4, 0.5, 0.45, Color("#c8c8c8") * _hl(4), Color("#9a9a9a"), Color("#b0b0b0"))
            _box(2.2, 5.6, 1.4, 0.5, 0.45, Color("#c8c8c8") * _hl(4), Color("#9a9a9a"), Color("#b0b0b0"))

    # ---- Khu 4: chợ quê
    func _area_cho() -> void:
        if done < 1:
            _rubble([Vector2(1, 1.5), Vector2(4, 2), Vector2(6, 5), Vector2(2.5, 6)])
            _weeds([Vector2(5, 7), Vector2(7, 2)])
        else:
            for i in 8:
                for j in 8:
                    _tile(i, j, 1, 1, Color("#d9d2c2") if (i + j) % 2 == 0 else Color("#c9c0ae"))
        var stalls := [Vector2(0.8, 0.8), Vector2(3.4, 0.8), Vector2(6.0, 0.8), Vector2(0.8, 4.2), Vector2(6.0, 4.2)]
        var awn := [Color("#e84a4a"), Color("#3aa0e8"), Color("#f5b82e"), Color("#5cc23a"), Color("#c36ad6")]
        if done >= 2:
            for s in stalls:
                var v: Vector2 = s
                _box(v.x, v.y, 1.6, 1.2, 0.6, Color("#c99a5a") * _hl(1), Color("#9a6a3a"), Color("#b07a40"))
                for k in 3:
                    draw_circle(_iso(v.x + 0.4 + k * 0.4, v.y + 0.6, 0.6) + Vector2(0, -4), 5, [Color("#ff6a3a"), Color("#8fd14a"), Color("#ffd23f")][k])
        if done >= 3:
            for i in stalls.size():
                var v: Vector2 = stalls[i]
                for pp in [Vector2(0, 1.2), Vector2(1.6, 1.2)]:
                    var b := _iso(v.x + pp.x, v.y + pp.y)
                    draw_line(b, b + Vector2(0, -1.5 * _s), Color("#7a5230"), 3)
                _tile(v.x - 0.1, v.y - 0.1, 1.8, 1.4, (awn[i] as Color) * _hl(2), 1.5)
        if done >= 4:
            var c := _iso(3.8, 6.2)
            draw_line(c + Vector2(-1.2 * _s, -1.2 * _s), c + Vector2(1.2 * _s, -1.4 * _s), Color("#b8863a") * _hl(3), 4)
            for sx in [-1.0, 1.0]:
                var bp := c + Vector2(sx * 1.1 * _s, -0.3 * _s)
                draw_line(c + Vector2(sx * 1.1 * _s, -1.3 * _s), bp, Color("#7a5230"), 2)
                draw_circle(bp, 0.35 * _s, Color("#d8b45a"))
            draw_circle(c + Vector2(0, -1.6 * _s), 0.28 * _s, Color("#f6cfa8"))
            draw_colored_polygon(PackedVector2Array([c + Vector2(0, -2.3 * _s), c + Vector2(-0.6 * _s, -1.75 * _s), c + Vector2(0.6 * _s, -1.75 * _s)]), Color("#e9d49a"))
        if done >= 5:
            var a := _iso(2.2, 8.2)
            var b := _iso(5.8, 8.2)
            draw_line(a, a + Vector2(0, -2.4 * _s), Color("#8a3a2a") * _hl(4), 8)
            draw_line(b, b + Vector2(0, -2.4 * _s), Color("#8a3a2a") * _hl(4), 8)
            draw_colored_polygon(PackedVector2Array([a + Vector2(-8, -2.4 * _s), b + Vector2(8, -2.4 * _s), b + Vector2(8, -2.0 * _s), a + Vector2(-8, -2.0 * _s)]), Color("#b8301e"))
            _text((a + b) / 2.0 + Vector2(0, -2.2 * _s), "CHỢ QUÊ", int(_s * 0.4) + 8, Color("#ffe27a"))

    # ---- Khu 5: ruộng lúa
    func _area_ruong() -> void:
        if done < 1:
            _weeds([Vector2(1, 1), Vector2(3, 2.5), Vector2(6, 1.5), Vector2(2, 6), Vector2(5.5, 6.5)])
            _rubble([Vector2(4, 4.5)])
            return
        for i in 4:
            for j in 4:
                var col := Color("#7fb8c8") if done < 2 else (Color("#8fd14a") if (i + j) % 2 == 0 else Color("#7cc23e"))
                _tile(i * 2 + 0.15, j * 2 + 0.15, 1.7, 1.7, col)
                if done >= 2:
                    for k in 9:
                        var pp := _iso(i * 2 + 0.4 + (k % 3) * 0.5, j * 2 + 0.4 + int(k / 3.0) * 0.5)
                        draw_line(pp, pp + Vector2(-2, -0.45 * _s), Color("#3f8f2a") * _hl(1), 2)
                        draw_line(pp, pp + Vector2(2, -0.45 * _s), Color("#4fa83a") * _hl(1), 2)
        if done >= 3:
            for pp in [Vector2(6.3, 0.4), Vector2(7.5, 0.4), Vector2(6.3, 1.6), Vector2(7.5, 1.6)]:
                var b := _iso(pp.x, pp.y)
                draw_line(b, b + Vector2(0, -1.6 * _s), Color("#7a5230"), 3)
            _box(6.2, 0.3, 1.4, 1.4, 0.15, Color("#c9a05a"), Color("#9a6a3a"), Color("#b07a40"), 1.6)
            var r := _iso(6.9, 1.0, 1.75)
            draw_colored_polygon(PackedVector2Array([r + Vector2(0, -1.0 * _s), r + Vector2(-1.1 * _s, 0.1 * _s), r + Vector2(1.1 * _s, 0.1 * _s)]), Color("#d9b85a") * _hl(2))
        if done >= 4:
            var b := _iso(3.0, 3.0)
            draw_line(b, b + Vector2(0, -1.8 * _s), Color("#6b4423"), 4)
            draw_line(b + Vector2(-0.8 * _s, -1.3 * _s), b + Vector2(0.8 * _s, -1.3 * _s), Color("#6b4423"), 4)
            draw_rect(Rect2(b + Vector2(-0.35 * _s, -1.4 * _s), Vector2(0.7 * _s, 0.7 * _s)), Color("#3a7ab8") * _hl(3))
            draw_circle(b + Vector2(0, -1.85 * _s), 0.3 * _s, Color("#f6cfa8"))
            draw_colored_polygon(PackedVector2Array([b + Vector2(0, -2.5 * _s), b + Vector2(-0.65 * _s, -1.95 * _s), b + Vector2(0.65 * _s, -1.95 * _s)]), Color("#e9d49a"))
        if done >= 5:
            for k in 5:
                var dp := _iso(1.0 + k * 0.6, 6.6 + (k % 2) * 0.3)
                draw_circle(dp, 0.22 * _s, Color("#ffffff") * _hl(4))
                draw_circle(dp + Vector2(0.18 * _s, -0.18 * _s), 0.12 * _s, Color("#ffffff"))
                draw_circle(dp + Vector2(0.3 * _s, -0.16 * _s), 0.05 * _s, Color("#f5a524"))
        _tree(-0.4, 3.8, 1.1)

    # ---- Khu 6: trường làng
    func _area_truong() -> void:
        if done < 1:
            _rubble([Vector2(1.5, 5.5), Vector2(4.5, 6.5), Vector2(6.5, 4.5)])
            _weeds([Vector2(1, 1), Vector2(6, 1.5), Vector2(3, 7)])
        else:
            _tile(0, 4.4, 8, 3.6, Color("#e0d2b0"))
        if done >= 2:
            _box(0.6, 0.6, 6.8, 2.6, 2.0, Color("#fff3c4"), Color("#f2d27a") * _hl(1), Color("#f8df94") * _hl(1))
            for k in 5:
                var wx := 1.0 + k * 1.3
                _quad(_iso(wx, 3.2, 0.7), _iso(wx + 0.8, 3.2, 0.7), _iso(wx + 0.8, 3.2, 1.5), _iso(wx, 3.2, 1.5), Color("#8fd0ef"))
            _quad(_iso(3.7, 3.2, 0), _iso(4.4, 3.2, 0), _iso(4.4, 3.2, 1.3), _iso(3.7, 3.2, 1.3), Color("#2f6fc0"))
        if done >= 3:
            draw_colored_polygon(PackedVector2Array([_iso(0.3, 3.5, 2.0), _iso(7.7, 3.5, 2.0), _iso(7.7, 1.9, 3.0), _iso(0.3, 1.9, 3.0)]), Color("#d8402e") * _hl(2))
            draw_colored_polygon(PackedVector2Array([_iso(7.7, 0.3, 2.0), _iso(7.7, 3.5, 2.0), _iso(7.7, 1.9, 3.0)]), Color("#b8301e") * _hl(2))
            _text(_iso(4.0, 3.25, 1.75), "TRƯỜNG LÀNG", int(_s * 0.32) + 6, Color("#2f4a8a"))
        if done >= 4:
            var b := _iso(4.0, 6.2)
            draw_line(b, b + Vector2(0, -3.2 * _s), Color("#d0d0d0") * _hl(3), 4)
            draw_rect(Rect2(b + Vector2(2, -3.2 * _s), Vector2(1.1 * _s, 0.7 * _s)), Color("#e8302a"))
            _text(b + Vector2(0.55 * _s + 2, -2.85 * _s), "★", int(_s * 0.45), Color("#ffd23f"))
        if done >= 5:
            for tp in [Vector2(1.2, 6.8), Vector2(6.8, 6.8)]:
                var bb := _iso(tp.x, tp.y)
                draw_line(bb, bb + Vector2(0, -1.0 * _s), Color("#6b4423"), maxf(4.0, 0.2 * _s))
                for k in 6:
                    var ang := TAU * k / 6.0
                    draw_circle(bb + Vector2(cos(ang) * 0.6 * _s, -1.4 * _s + sin(ang) * 0.3 * _s), 0.45 * _s, Color("#e8402e") * _hl(4))
                draw_circle(bb + Vector2(0, -1.45 * _s), 0.4 * _s, Color("#ff6a4a"))

    # ---- Khu 7: bãi biển
    func _area_bien() -> void:
        _tile(-0.4, -0.4, 8.8, 8.8, Color("#f5dc9a"))
        draw_colored_polygon(PackedVector2Array([_iso(5.0, -0.4), _iso(8.4, -0.4), _iso(8.4, 8.4), _iso(5.0, 8.4)]), Color("#3fb0e8"))
        draw_line(_iso(5.0, -0.4), _iso(5.0, 8.4), Color(1, 1, 1, 0.8), 3)
        for k in 7:
            draw_arc(_iso(6.3 + (k % 2) * 0.8, 0.5 + k * 1.2), 0.3 * _s, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.6), 2)
        if done < 1:
            _rubble([Vector2(1, 2), Vector2(3, 4), Vector2(2, 7), Vector2(4, 1)])
            return
        for i in 6:
            var sp := _iso(0.6 + (i % 3) * 1.5, 1.5 + int(i / 3.0) * 4.0)
            draw_circle(sp, 3, Color("#ffd8d0"))
        if done >= 2:
            var cols := [Color("#e84a4a"), Color("#3aa0e8"), Color("#f5b82e")]
            for i in 3:
                var b := _iso(1.2 + i * 1.3, 1.6 + i * 2.2)
                draw_line(b, b + Vector2(0, -1.4 * _s), Color("#7a5230"), 3)
                draw_colored_polygon(PackedVector2Array([b + Vector2(-1.0 * _s, -1.2 * _s), b + Vector2(0, -1.8 * _s), b + Vector2(1.0 * _s, -1.2 * _s)]), (cols[i] as Color) * _hl(1))
                _tile(1.0 + i * 1.3, 1.9 + i * 2.2, 0.9, 0.4, Color("#ffffff"))
        if done >= 3:
            for pp in [Vector2(3.6, 0.3), Vector2(4.6, 0.3), Vector2(3.6, 1.3), Vector2(4.6, 1.3)]:
                var b := _iso(pp.x, pp.y)
                draw_line(b, b + Vector2(0, -1.8 * _s), Color("#ffffff"), 3)
            _box(3.5, 0.2, 1.3, 1.3, 0.8, Color("#e8302a") * _hl(2), Color("#c02020"), Color("#d82a2a"), 1.8)
        if done >= 4:
            for k in 2:
                var c := _iso(6.3 + k * 0.9, 3.5 + k * 2.4)
                draw_set_transform(c, 0, Vector2(1, 0.5))
                draw_circle(Vector2.ZERO, 0.65 * _s, Color("#6b4a2a") * _hl(3))
                draw_circle(Vector2.ZERO, 0.48 * _s, Color("#9a7040"))
                draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
        if done >= 5:
            _box(0.6, 5.6, 2.6, 1.8, 1.3, Color("#f5f0e0"), Color("#3aa0e8") * _hl(4), Color("#5ab8f0") * _hl(4))
            _tile(0.4, 5.4, 3.0, 2.2, Color("#2f6fc0"), 1.3)
            _text(_iso(1.9, 7.4, 0.9), "HẢI SẢN", int(_s * 0.3) + 6, Color("#ffffff"))
        for tp in [Vector2(0.2, 0.2), Vector2(0.2, 4.0)]:
            var b := _iso(tp.x, tp.y)
            draw_line(b, b + Vector2(0.3 * _s, -2.2 * _s), Color("#9a6a3a"), 6)
            var t := b + Vector2(0.3 * _s, -2.2 * _s)
            for k in 5:
                var ang := -PI * 0.1 - PI * 0.8 * k / 4.0
                draw_line(t, t + Vector2(cos(ang), sin(ang) * 0.5 + 0.35) * _s, Color("#3f9a3a"), 5)

    # ---- Khu 8: đình làng
    func _area_dinh() -> void:
        if done < 1:
            _weeds([Vector2(1, 1), Vector2(2.5, 3), Vector2(5, 2), Vector2(6, 5), Vector2(3, 6), Vector2(1.5, 7), Vector2(6.5, 7)])
            _rubble([Vector2(4, 4), Vector2(2, 5)])
        if done >= 2:
            for i in 8:
                for j in 4:
                    _tile(i, 4 + j, 1, 1, Color("#c8644a") if (i + j) % 2 == 0 else Color("#b85a40"))
        if done >= 1:
            _box(1.2, 0.8, 5.6, 2.6, 1.6, Color("#e8d8b0"), Color("#a83a22"), Color("#c04a2a"))
            for k in 4:
                var b := _iso(1.6 + k * 1.5, 3.4)
                draw_line(b, b + Vector2(0, -1.6 * _s), Color("#7a2a1a"), 4)
        if done >= 3:
            var l := _iso(0.6, 3.9, 1.6)
            var r := _iso(7.4, 3.9, 1.6)
            var tl := _iso(1.6, 2.1, 3.2)
            var tr := _iso(6.4, 2.1, 3.2)
            draw_colored_polygon(PackedVector2Array([l + Vector2(-0.4 * _s, -0.6 * _s), r + Vector2(0.4 * _s, -0.6 * _s), tr, tl]), Color("#6a4a3a") * _hl(2))
            draw_colored_polygon(PackedVector2Array([l + Vector2(-0.4 * _s, -0.6 * _s), r + Vector2(0.4 * _s, -0.6 * _s), r, l]), Color("#4a3428") * _hl(2))
            for tip in [l + Vector2(-0.4 * _s, -0.6 * _s), r + Vector2(0.4 * _s, -0.6 * _s)]:
                var tv: Vector2 = tip
                draw_line(tv, tv + Vector2(0, -0.5 * _s), Color("#d8a040"), 4)
            draw_line(tl, tr, Color("#d8a040"), 4)
            draw_circle((tl + tr) / 2.0 + Vector2(0, -0.2 * _s), 0.25 * _s, Color("#ffd23f"))
        if done >= 4:
            var b := _iso(7.0, 6.5)
            draw_line(b, b + Vector2(0, -1.6 * _s), Color("#5a3a1a"), maxf(6.0, 0.35 * _s))
            for k in 7:
                var ang := TAU * k / 7.0
                draw_circle(b + Vector2(cos(ang) * 1.0 * _s, -2.2 * _s + sin(ang) * 0.5 * _s), 0.7 * _s, Color("#2f7f2f") * _hl(3))
            draw_circle(b + Vector2(0, -2.3 * _s), 0.8 * _s, Color("#3f9a3a"))
            for k in 4:
                draw_line(b + Vector2((k - 1.5) * 0.4 * _s, -1.6 * _s), b + Vector2((k - 1.5) * 0.5 * _s, -0.2 * _s), Color("#6b4423"), 1)
        if done >= 5:
            for k in 6:
                var p := _iso(1.4 + k * 1.0, 3.6, 1.5)
                draw_line(p, p + Vector2(0, 8), Color("#5a3a1a"), 2)
                draw_circle(p + Vector2(0, 16), 8, [Color("#e8302a"), Color("#ffd23f")][k % 2] * _hl(4))
            _text(_iso(4.0, 3.45, 1.0), "ĐÌNH LÀNG", int(_s * 0.34) + 6, Color("#ffe27a"))

    # ================================================================ hoạt cảnh xây dựng
    const PIECES := 10

    func _piece(pos: Vector2, kind: int, rot: float, sc: float) -> void:
        var k := _s * 0.62 * sc
        draw_set_transform(pos, rot, Vector2.ONE)
        match kind % 3:
            0:  # viên gạch đỏ
                draw_rect(Rect2(-k, -k * 0.5, k * 2, k), Color("#d8553a"))
                draw_rect(Rect2(-k, -k * 0.5, k * 2, k * 0.3), Color("#f07a5a"))
                draw_rect(Rect2(-k, -k * 0.5, k * 2, k), Color("#7a2a1a"), false, 2)
            1:  # tấm ván gỗ
                draw_rect(Rect2(-k * 1.6, -k * 0.3, k * 3.2, k * 0.6), Color("#c98a4a"))
                draw_line(Vector2(-k * 1.4, 0), Vector2(k * 1.4, 0), Color("#9a6a3a"), 2)
                draw_rect(Rect2(-k * 1.6, -k * 0.3, k * 3.2, k * 0.6), Color("#6b4423"), false, 2)
            _:  # ngói cam
                draw_colored_polygon(PackedVector2Array([Vector2(-k, k * 0.4), Vector2(-k * 0.7, -k * 0.5), Vector2(k * 0.7, -k * 0.5), Vector2(k, k * 0.4)]), Color("#f0a030"))
                draw_line(Vector2(-k * 0.7, -k * 0.5), Vector2(k * 0.7, -k * 0.5), Color("#ffd080"), 2)
        draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

    func _dust(c: Vector2, r: float, a: float) -> void:
        for i in 7:
            var ang := TAU * i / 7.0
            draw_circle(c + Vector2(cos(ang), sin(ang) * 0.5) * r * 0.6, r * 0.45, Color(0.96, 0.92, 0.84, a))
        draw_circle(c, r * 0.55, Color(1, 0.97, 0.9, a))

    func _build_fx() -> void:
        var t := build_t
        var target := _iso(3.5, 4.8, 0.3)
        var start := Vector2(size.x * 0.5, size.y + 40)
        # giàn giáo tre dựng quanh khu (0.08 -> 0.62), sau đó biến mất trong bụi
        var sc_a := clampf((t - 0.08) / 0.15, 0.0, 1.0) * (1.0 - clampf((t - 0.6) / 0.08, 0.0, 1.0))
        if sc_a > 0.0:
            var hgt := 3.2 * sc_a
            var col := Color(0.79, 0.62, 0.3, sc_a)
            for g in [Vector2(0.6, 0.6), Vector2(6.4, 0.6), Vector2(6.4, 6.4), Vector2(0.6, 6.4)]:
                var b := _iso(g.x, g.y)
                draw_line(b, b + Vector2(0, -hgt * _s), col, maxf(3.0, _s * 0.12))
            for z in [1.2, 2.4]:
                if hgt > z:
                    draw_polyline(PackedVector2Array([_iso(0.6, 6.4, z), _iso(6.4, 6.4, z), _iso(6.4, 0.6, z)]), col, maxf(2.0, _s * 0.08))
        # vật liệu bay theo đường cong rồi chất đống (0 -> 0.6)
        for i in PIECES:
            var t0 := 0.04 * i
            var fl := clampf((t - t0) / 0.16, 0.0, 1.0)
            if t < t0 or t > 0.64:
                continue
            var land := target + Vector2(((i % 4) - 1.5) * 0.8 * _s, -int(i / 4.0) * 0.55 * _s)
            var ctrl := (start + land) * 0.5 + Vector2((i % 2 * 2 - 1) * 60.0, -size.y * 0.45)
            var pos := start.lerp(ctrl, fl).lerp(ctrl.lerp(land, fl), fl)
            var rot := (1.0 - fl) * (6.0 + i) * (1 if i % 2 == 0 else -1)
            var sc := 1.0 + (1.0 - fl) * 0.6
            if fl >= 1.0:
                # nảy nhẹ khi rơi xuống + bụi nhỏ
                var since := t - t0 - 0.16
                pos.y -= absf(sin(since * 40.0)) * 6.0 * maxf(0.0, 1.0 - since * 12.0)
                if since < 0.06:
                    _dust(land + Vector2(0, 0.2 * _s), _s * (0.4 + since * 8.0), 0.5 * (1.0 - since / 0.06))
            _piece(pos, i, rot, sc)
        # búa gõ 3 nhịp (0.42 -> 0.62) + sao vàng
        if t > 0.42 and t < 0.64:
            var ph := (t - 0.42) / 0.2 * 3.0
            var swing := -0.9 + absf(sin(ph * PI)) * 1.2
            var hp := target + Vector2(_s * 1.4, -_s * 2.0)
            draw_set_transform(hp, swing, Vector2(1.6, 1.6))
            draw_line(Vector2.ZERO, Vector2(-_s * 1.2, _s * 0.4), Color("#8a5a2a"), maxf(4.0, _s * 0.16))
            draw_rect(Rect2(-_s * 1.5, _s * 0.1, _s * 0.6, _s * 0.5), Color("#9aa4b0"))
            draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
            if fmod(ph, 1.0) > 0.75:
                for k in 5:
                    var ang := TAU * k / 5.0 + ph
                    draw_circle(target + Vector2(cos(ang), sin(ang)) * _s * 0.9 + Vector2(0, -_s), 3.0 + _s * 0.06, Color("#ffe27a"))
        # đám bụi lớn che lúc đổi hình (0.55 -> 0.85)
        if t > 0.55 and t < 0.88:
            var k2 := (t - 0.55) / 0.33
            var a := sin(k2 * PI)
            for i in 9:
                var ang := TAU * i / 9.0
                _dust(target + Vector2(cos(ang) * 2.2, sin(ang) * 1.1 - 0.8) * _s * (0.6 + k2), _s * (1.0 + k2 * 0.8), 0.85 * a)
        # công trình mới hiện ra: vòng sáng lan + sao lấp lánh (0.62 -> 1)
        if t > 0.62:
            var k3 := (t - 0.62) / 0.38
            draw_arc(target + Vector2(0, -_s), _s * (1.0 + k3 * 5.0), 0, TAU, 40, Color(1, 0.95, 0.6, 0.7 * (1.0 - k3)), maxf(3.0, _s * 0.2))
            for i in 12:
                var ang := TAU * i / 12.0 + k3 * 2.0
                var sp := target + Vector2(cos(ang) * 3.0, sin(ang) * 1.6 - 1.2) * _s * (0.5 + k3)
                var r := (3.0 + _s * 0.1) * (1.0 - k3)
                if r < 0.8:
                    continue
                draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -r * 2), sp + Vector2(r * 0.5, 0), sp + Vector2(0, r * 2), sp + Vector2(-r * 0.5, 0)]), Color(1, 0.95, 0.5, 1.0 - k3))
                draw_colored_polygon(PackedVector2Array([sp + Vector2(-r * 2, 0), sp + Vector2(0, r * 0.5), sp + Vector2(r * 2, 0), sp + Vector2(0, -r * 0.5)]), Color(1, 0.95, 0.5, 1.0 - k3))
