extends CanvasLayer
## Vào bên trong công trình đã xây xong (acc2 22/12/2026, chủ yêu cầu). Chạm khu đã xong trên màn nhà hàng -> open(khu).
## Mỗi khu có 2 việc theo giờ thật, tắt game vẫn tính:
##   "nhat": cứ PICK_SEC giây (10 phút) có vài thứ để nhặt/bắt; chưa nhặt hết thì vẫn nằm đó, không cộng dồn.
##   "viec": bấm bắt đầu (thả lưới, cấy lúa...) -> JOB_SEC giây (30 phút) sau thu hoạch.
##   Vườn rau (tưới nước) và trường làng (làm toán): làm là có thưởng ngay, 30 phút 1 lần.
## Lưu: {"<khu>": [giờ có đồ mới, còn mấy món, giờ việc xong (0 = chưa bắt đầu)]}. main.gd: nối rewarded, changed.

signal rewarded(energy: int, coins: int)
signal changed()
signal leave_pressed()   # nút Ra ngoài (main.gd chạy hoạt ảnh rồi mới close)

const B := preload("res://bang.gd")
const Town := preload("res://town.gd")
const Chains := preload("res://merge_chains.gd")
const Orders := preload("res://order_panel.gd")
const Vai := preload("res://vai.gd")
const PICK_SEC := 600
## Hình 3D (dựng Blender) thay cho ký tự trong KHU; "d:" = assets/do/, "c:" = hình món assets/chains/.
const HINH := {"⚡": "d:nangluong", "🐛": "d:sau", "🥬": "d:bapcai", "🌿": "d:raula", "🐟": "d:ca", "🐠": "d:cavang", "🎣": "d:cancau",
    "💰": "d:tuixu", "🍎": "d:tao", "💵": "d:tien", "🐦": "d:chimse", "🌱": "d:ma", "✏️": "d:butchi", "🐚": "d:so", "🛶": "d:thung",
    "🦀": "d:cua", "🍂": "d:larung", "🏮": "d:denlong", "🎁": "d:qua", "🥕": "c:rau_3", "🍲": "c:rau_7", "🍜": "c:dacbiet_4", "🌾": "c:comtam_1"}
const JOB_SEC := 1800

## Toạ độ là phần của màn (0..1). do = [ảnh, x giữa, y đáy, rộng]; nhat = [hình, chữ, ít nhất, nhiều nhất, năng lượng, xu, kiểu động, vùng rơi]
## ai = [[mấy người, [số khách được chọn, rỗng = ai cũng được]], ...]; ngoi = chỗ khách ngồi sau bàn. Vùng di + nhat phải nằm ngoài chân đồ vật.
## viec = [nút bắt đầu, đang chờ, nút thu, năng lượng, xu, [hình lúc nghỉ, đang chờ, xong], số hình, vùng bày]; di = vùng người đi lại.
const KHU := [
    {"ta": "Khách ra vào ăn cơm, nhân viên nấu nướng luôn tay.", "tren": "#f6dfb4", "duoi": "#e9b98a", "chan": 0.36,
        "do": [["k1_4", 0.26, 0.6, 0.44], ["k1_4", 0.75, 0.6, 0.44]],
        "nhat": ["⚡", "Nhặt năng lượng rơi dưới sàn", 1, 2, 1, 0, "yen", Rect2(0.08, 0.66, 0.84, 0.13)],
        "viec": ["🍲 Nấu nồi súp", "Nồi súp đang ninh", "🍲 Múc súp mời khách", 5, 0, ["🥕", "🍲", "🍜"], 3, Rect2(0.3, 0.3, 0.4, 0.05)],
        "ai": [[3, []]], "ngoi": [[0.2, 0.55], [0.7, 0.55]],
        "di": Rect2(0.08, 0.66, 0.84, 0.14), "noi": ["😋", "🍜", "💗", "👍"]},
    {"ta": "Vườn của nhà mình. Bắt sâu, tưới nước cho rau xanh tốt.", "tren": "#bfe6f7", "duoi": "#8fd06a", "chan": 0.27,
        "do": [["k2_5", 0.18, 0.33, 0.4], ["k2_3", 0.76, 0.4, 0.4], ["k2_4", 0.24, 0.47, 0.34]],
        "nhat": ["🐛", "Bắt sâu", 2, 4, 1, 0, "bo", Rect2(0.12, 0.5, 0.76, 0.22)],
        "viec": ["💧 Tưới nước", "Đất còn ẩm, chưa cần tưới", "💧 Tưới nước", 5, 0, ["", "🥬", "🌿"], 12, Rect2(0.12, 0.52, 0.76, 0.2)],
        "ai": [],
        "di": Rect2(0.1, 0.485, 0.8, 0.015), "noi": ["🌿", "💧", "😊"]},
    {"ta": "Gió mát, nước trong. Cá thỉnh thoảng nhảy lên mặt nước.", "tren": "#bfe6f7", "duoi": "#5fb4ea", "chan": 0.3,
        "do": [["k3_4", 0.16, 0.37, 0.42], ["k3_5", 0.75, 0.39, 0.4], ["k3_2", 0.32, 0.52, 0.56], ["k3_3", 0.74, 0.66, 0.44]],
        "nhat": ["🐟", "Bắt cá nhảy", 2, 3, 1, 0, "nhay", Rect2(0.06, 0.58, 0.46, 0.1)],
        "viec": ["🎣 Cắm cần câu", "Cần câu đang chờ cá cắn", "🐠 Kéo cá lên", 5, 0, ["", "🎣", "🐠"], 4, Rect2(0.1, 0.76, 0.8, 0.04)],
        "ai": [[2, [10, 13, 17, 24]]],
        "di": Rect2(0.1, 0.395, 0.8, 0.015), "noi": ["🎣", "😌", "🎶"]},
    {"ta": "Người mua kẻ bán rộn ràng. Bày hàng ra rồi quay lại thu tiền.", "tren": "#ffe3b0", "duoi": "#d9b98f", "chan": 0.3,
        "do": [["k4_2", 0.27, 0.44, 0.48], ["k4_3", 0.75, 0.45, 0.46], ["k4_4", 0.24, 0.72, 0.36]],
        "nhat": ["💰", "Nhặt xu khách đánh rơi", 2, 3, 0, 5, "yen", Rect2(0.1, 0.5, 0.8, 0.09)],
        "viec": ["🧺 Bày hàng ra bán", "Hàng đang bán", "💵 Thu tiền hàng", 2, 40, ["", "🍎", "💵"], 5, Rect2(0.46, 0.66, 0.46, 0.05)],
        "ai": [[4, [9, 11, 13, 14, 19, 20, 21]]],
        "di": Rect2(0.08, 0.48, 0.84, 0.1), "noi": ["🍎", "🥬", "🐟", "😄"]},
    {"ta": "Lúa rì rào trong gió. Đuổi chim sẻ kẻo nó ăn hết thóc!", "tren": "#cdeaf7", "duoi": "#a9cf5a", "chan": 0.28,
        "do": [["k5_3", 0.2, 0.42, 0.36], ["k5_6", 0.76, 0.38, 0.4], ["k5_4", 0.52, 0.45, 0.22], ["k5_5", 0.74, 0.79, 0.36]],
        "nhat": ["🐦", "Đuổi chim sẻ", 2, 4, 1, 0, "bay", Rect2(0.1, 0.46, 0.8, 0.26)],
        "viec": ["🌱 Cấy lúa", "Lúa đang trổ bông", "🌾 Gặt lúa", 5, 0, ["", "🌱", "🌾"], 15, Rect2(0.1, 0.5, 0.8, 0.2)],
        "ai": [[2, [10, 11, 17, 24]]],
        "di": Rect2(0.1, 0.465, 0.8, 0.015), "noi": ["🌾", "🎶", "😊"]},
    {"ta": "Giờ ra chơi vui như hội. Làm đúng bài toán thì được thưởng.", "tren": "#cdeaf7", "duoi": "#b7d98a", "chan": 0.3,
        "do": [["k6_1", 0.36, 0.4, 0.66], ["k6_5", 0.8, 0.46, 0.36], ["k6_6", 0.36, 0.72, 0.52]],
        "nhat": ["✏️", "Nhặt bút chì rơi", 2, 3, 1, 0, "yen", Rect2(0.1, 0.49, 0.8, 0.07)],
        "viec": ["📖 Làm bài toán", "Nghỉ giải lao", "📖 Làm bài toán", 5, 0, ["", "", ""], 0, Rect2(0, 0, 0, 0)],
        "ai": [[4, [6, 8, 12, 14, 16, 22]], [1, [9, 19]]],
        "di": Rect2(0.08, 0.49, 0.84, 0.07), "noi": ["📚", "⚽", "😄", "🎶"]},
    {"ta": "Sóng vỗ rì rào, cát vàng, nắng ấm. Nhặt vỏ sò nào!", "tren": "#9fdcf5", "duoi": "#f5dc9a", "chan": 0.3,
        "do": [["k7_3", 0.16, 0.42, 0.36], ["k7_5", 0.72, 0.45, 0.56], ["k7_2", 0.27, 0.62, 0.5], ["k7_4", 0.77, 0.62, 0.4]],
        "nhat": ["🐚", "Nhặt vỏ sò", 2, 4, 1, 0, "yen", Rect2(0.1, 0.65, 0.8, 0.1)],
        "viec": ["🛶 Thả thúng ra khơi", "Thúng đang ngoài khơi", "🦀 Đón thúng cá về", 5, 0, ["🛶", "", "🦀"], 4, Rect2(0.15, 0.78, 0.7, 0.04)],
        "ai": [[4, []]],
        "di": Rect2(0.08, 0.65, 0.84, 0.1), "noi": ["🏖", "😎", "🍉", "🎶"]},
    {"ta": "Sân đình râm mát, tiếng trống hội vọng xa. Quét lá giúp ông từ nhé.", "tren": "#ffe0b8", "duoi": "#d8a878", "chan": 0.2,
        "do": [["k8_3", 0.17, 0.44, 0.42], ["k8_2", 0.63, 0.455, 0.74]],
        "nhat": ["🍂", "Quét lá rụng", 3, 4, 1, 0, "yen", Rect2(0.1, 0.54, 0.8, 0.2)],
        "viec": ["🏮 Thắp đèn lồng", "Đèn đang sáng, chờ hội", "🎁 Nhận quà hội làng", 5, 10, ["", "🏮", "🎁"], 5, Rect2(0.12, 0.47, 0.76, 0.03)],
        "ai": [[4, [6, 8, 10, 11, 19, 24]]],
        "di": Rect2(0.08, 0.58, 0.84, 0.2), "noi": ["🙏", "😊", "🥁", "🎶"]},
]
const VUON := 1     # vườn nhà mình: không có khách, tưới nước là có thưởng ngay
const TRUONG := 5   # khu có việc là làm toán
const LAM_NGAY := [VUON, TRUONG]   # làm xong thưởng liền, JOB_SEC sau mới làm lại (khu khác: bắt đầu -> chờ -> thu)

var khu := -1
var state := {}              # khu -> [pick_at, left, job_at]
var bong := Bong.new()       # dấu ! trên các khu đang có đồ (gắn vào màn nhà hàng)
var _town: Node
var _rng := RandomNumberGenerator.new()
var _root: Control
var _stage: Control
var _pick_lbl: Label
var _job_lbl: Label
var _job_b: Button
var _quiz: PanelContainer
var _crops: Array[TextureRect] = []
var _picks: Array[Button] = []
var _t := 0.0
var _acc := 0.0
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func _init() -> void:
    layer = 18


func setup(town: Node) -> void:
    _town = town
    _rng.randomize()
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_STOP
    _root.visible = false
    add_child(_root)
    bong.trong = self


# ------------------------------------------------------------------ luật + lưu

func finished(i: int) -> bool:
    return i >= 0 and i < KHU.size() and i < int(_town.area)


func _st(i: int) -> Array:
    if not state.has(i):
        state[i] = [0, 0, 0]
    var s: Array = state[i]
    var now := int(clock.call())   # đồng hồ bị chỉnh lùi: chờ tối đa 1 lượt, không kẹt mãi
    s[0] = mini(int(s[0]), now + PICK_SEC)
    s[2] = mini(int(s[2]), now + JOB_SEC)
    return s


## Tới giờ và đã nhặt hết đợt trước thì rải đợt mới. true = vừa rải.
func _spawn(i: int) -> bool:
    var s := _st(i)
    var now := int(clock.call())
    if int(s[1]) > 0 or now < int(s[0]):
        return false
    var n: Array = KHU[i]["nhat"]
    s[1] = _rng.randi_range(int(n[2]), int(n[3]))
    return true


func job_ready(i: int) -> bool:
    var s := _st(i)
    var now := int(clock.call())
    return now >= int(s[2]) if i in LAM_NGAY else (int(s[2]) > 0 and now >= int(s[2]))


func has_ready(i: int) -> bool:
    if not finished(i):
        return false
    var s := _st(i)
    return int(s[1]) > 0 or int(clock.call()) >= int(s[0]) or job_ready(i)


func take_pick(i: int) -> bool:
    var s := _st(i)
    if not finished(i) or int(s[1]) <= 0:
        return false
    s[1] = int(s[1]) - 1   # trừ trước khi thưởng
    if int(s[1]) == 0:   # nhặt hết mới bắt đầu đếm 10 phút
        s[0] = int(clock.call()) + PICK_SEC
    var n: Array = KHU[i]["nhat"]
    rewarded.emit(int(n[4]), int(n[5]))
    return true


## Bắt đầu việc nếu đang nghỉ; thu hoạch nếu đã xong. Trả "start" / "done" / "".
func do_job(i: int) -> String:
    if not finished(i) or i == TRUONG:
        return ""
    var s := _st(i)
    if i in LAM_NGAY:
        return "done" if _instant(i) else ""
    if int(s[2]) == 0:
        s[2] = int(clock.call()) + JOB_SEC
        changed.emit()
        return "start"
    if not job_ready(i):
        return ""
    s[2] = 0
    rewarded.emit(int(KHU[i]["viec"][3]), int(KHU[i]["viec"][4]))
    return "done"


func quiz_done() -> bool:
    return _instant(TRUONG)


func _instant(i: int) -> bool:
    if not finished(i) or not job_ready(i):
        return false
    _st(i)[2] = int(clock.call()) + JOB_SEC
    rewarded.emit(int(KHU[i]["viec"][3]), int(KHU[i]["viec"][4]))
    return true


func get_state() -> Dictionary:
    var out := {}
    for i in state:
        out[str(i)] = (state[i] as Array).duplicate()
    return out


func set_state(v: Variant) -> void:
    state = {}
    if not (v is Dictionary):
        return
    for i in KHU.size():
        var a: Variant = (v as Dictionary).get(str(i))
        if a is Array and (a as Array).size() == 3:
            state[i] = [maxi(0, B.to_int(a[0], 0)), clampi(B.to_int(a[1], 0), 0, int(KHU[i]["nhat"][3])), maxi(0, B.to_int(a[2], 0))]
    if is_open():
        _place_picks()
        _update()


# ------------------------------------------------------------------ mở / đóng

func is_open() -> bool:
    return _root != null and _root.visible


func close() -> void:
    _root.visible = false
    khu = -1
    _clear()
    bong.queue_redraw()


func open(i: int) -> void:
    if not finished(i):
        return
    khu = i
    _root.visible = true
    _clear()
    _build()
    if _spawn(i):
        changed.emit()
    _place_picks()
    _update()


func _clear() -> void:
    _picks.clear()
    _crops.clear()
    _quiz = null
    for c in _root.get_children():
        _root.remove_child(c)
        c.queue_free()


# ------------------------------------------------------------------ dựng cảnh

func _build() -> void:
    var k: Dictionary = KHU[khu]
    var sz := get_viewport().get_visible_rect().size
    var nen := Nen.new()
    nen.khu = khu
    nen.k = k
    nen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    nen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(nen)
    _stage = Control.new()
    _stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_stage)
    for d in k["do"]:
        var w := float(d[3]) * sz.x
        var node: Control
        var h := 0.0
        if String(d[0]).begins_with("khu"):   # khu chưa có tranh: dùng hình vẽ sẵn của bản đồ
            var ts: Control = Town.TownScene.new()
            ts.set("preview", true)
            ts.set("area", int(String(d[0]).substr(3)))
            ts.set("done", 5)
            ts.clip_contents = true
            h = w * 0.72
            node = ts
        else:
            var tex: Texture2D = load("res://assets/town/%s.png" % d[0])
            h = w * tex.get_height() / tex.get_width()
            node = B.picture(tex, w, h)
        node.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _stage.add_child(node)
        node.size = Vector2(w, h)
        node.position = Vector2(float(d[1]) * sz.x - w * 0.5, float(d[2]) * sz.y - h)
        node.z_index = 1 if h > sz.y * 0.3 else int(float(d[2]) * 1000.0)
    var v: Array = k["viec"]
    var zone: Rect2 = v[7]
    var cols := int(v[6]) if zone.size.y < 0.1 else (4 if int(v[6]) == 12 else 5)
    for n in int(v[6]):
        var l := TextureRect.new()
        l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        l.size = Vector2(58, 58)
        l.mouse_filter = Control.MOUSE_FILTER_IGNORE
        l.z_index = 5
        _stage.add_child(l)
        var rows := ceili(float(v[6]) / cols)
        l.position = Vector2((zone.position.x + zone.size.x * (n % cols + 0.5) / cols) * sz.x - 29.0,
                (zone.position.y + zone.size.y * (int(n / float(cols)) + 0.5) / rows) * sz.y - 31.0)
        _crops.append(l)
    _add_people(sz)
    _add_ui(k)


func _add_people(sz: Vector2) -> void:
    var k: Dictionary = KHU[khu]
    if khu == VUON:   # chỉ có mình người chơi
        var minh := Nguoi.new()
        minh.setup(_than("vuon_chong" if Vai.la_ba() else "vuon_vo"), k["di"], sz, k["noi"], _rng.randi())
        _stage.add_child(minh)
        return
    if khu == 0:   # nhân viên sau quầy bếp
        for s in [["bep_vo", 0.3, "🍳"], ["bep_chong", 0.68, "🔪"]]:
            var nv := Nguoi.new()
            nv.setup(_than(s[0]), Rect2(float(s[1]) - 0.05, 0.41, 0.1, 0.0), sz, [s[2], "🔥", "🥕", "🧂"], _rng.randi())
            nv.nau = true
            nv.z_index = 2
            _stage.add_child(nv)
        var q := Quay.new()   # mặt trước quầy vẽ đè lên chân nhân viên
        q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        q.mouse_filter = Control.MOUSE_FILTER_IGNORE
        q.z_index = 3
        _stage.add_child(q)
    var used := []
    for nhom in k["ai"]:
        for n in int(nhom[0]):
            _add_guest(nhom[1], used, k["di"], sz, k["noi"])
    for c in k.get("ngoi", []):   # ngồi ăn: đứng yên sau bàn, bàn che phần chân
        var g := _add_guest([], used, Rect2(float(c[0]), float(c[1]), 0.0, 0.0), sz, ["🍜", "😋", "🍚"])
        g.ngoi = true
    var pt: Texture2D = _town.pets.tex(_town.pets.selected, "di")
    if pt != null:
        var pet := Nguoi.new()
        pet.thu = true
        pet.setup(pt, k["di"], sz, ["💗", "🐾"], _rng.randi())
        _stage.add_child(pet)


func _add_guest(from: Array, used: Array, vung: Rect2, sz: Vector2, noi: Array) -> Nguoi:
    var pool: Array = (from if not from.is_empty() else range(Orders.FIRST_ACTIVE, 25)).filter(func(w: int) -> bool: return not w in used)
    var who := int(pool[_rng.randi() % pool.size()])
    used.append(who)
    var p := Nguoi.new()
    p.setup(_than(str(Vai.so_anh_khach(who))), vung, sz, noi, _rng.randi())
    p.set_meta("who", who)
    _stage.add_child(p)
    return p


## Ảnh toàn thân (assets/than/<số khách | bep_vo | bep_chong>.png), 512 điểm ảnh = cao 1 người lớn.
func _than(ten: String) -> Texture2D:
    var path := "res://assets/than/%s.png" % ten
    return load(path) if ResourceLoader.exists(path) else null


func _add_ui(k: Dictionary) -> void:
    var ui := Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.z_index = 3000
    _root.add_child(ui)
    var top := PanelContainer.new()
    top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 10
    top.offset_right = -10
    top.offset_top = 12
    top.add_theme_stylebox_override("panel", B.box(Color(1, 0.97, 0.9, 0.94), 16, 10))
    ui.add_child(top)
    var tv := B.column()
    top.add_child(tv)
    tv.add_child(B.label(String(Town.AREAS[khu]["name"]), 22, B.TEAL))
    tv.add_child(B.label(String(k["ta"]), 14, B.INK))
    tv.add_child(B.label("🏆 Lợi ích: " + Town.bonus_line(khu), 14, Color("#c2571a")))
    var bot := PanelContainer.new()
    bot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    bot.grow_vertical = Control.GROW_DIRECTION_BEGIN
    bot.offset_left = 10
    bot.offset_right = -10
    bot.offset_bottom = -12
    bot.add_theme_stylebox_override("panel", B.box(Color(1, 0.97, 0.9, 0.96), 16, 10))
    ui.add_child(bot)
    var bv := B.column()
    bv.add_theme_constant_override("separation", 6)
    bot.add_child(bv)
    _pick_lbl = B.label("", 15, B.INK)
    bv.add_child(_pick_lbl)
    _job_lbl = B.label("", 15, B.INK)
    bv.add_child(_job_lbl)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    bv.add_child(row)
    var out := B.button("◀ Ra ngoài", 17, Color("#f5a524"), Color("#3b2005"))
    out.custom_minimum_size = Vector2(130, 54)
    out.pressed.connect(func() -> void: leave_pressed.emit())
    row.add_child(out)
    _job_b = B.button("", 17, B.GREEN, Color.WHITE)
    _job_b.custom_minimum_size = Vector2(0, 54)
    _job_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _job_b.pressed.connect(_on_job)
    row.add_child(_job_b)


## Rải đồ nhặt theo số còn lại.
func _place_picks() -> void:
    for b in _picks:
        if is_instance_valid(b):
            b.queue_free()
    _picks.clear()
    var n: Array = KHU[khu]["nhat"]
    var zone: Rect2 = n[7]
    var sz := get_viewport().get_visible_rect().size
    var left := int(_st(khu)[1])
    for i in left:
        var b := Button.new()
        b.flat = true
        b.focus_mode = Control.FOCUS_NONE
        b.icon = hinh(String(n[0]))
        b.expand_icon = true
        b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        for st in ["normal", "hover", "pressed", "focus", "disabled"]:
            b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
        b.add_theme_color_override("icon_disabled_color", Color.WHITE)
        b.custom_minimum_size = Vector2(68, 68)
        b.size = Vector2(68, 68)
        b.pivot_offset = Vector2(34, 34)
        b.z_index = 2000
        # mỗi món 1 làn riêng theo chiều ngang nên không đè nhau
        var at := Vector2(zone.position.x + zone.size.x * (i + _rng.randf_range(0.25, 0.75)) / left, zone.position.y + zone.size.y * _rng.randf()) * sz - Vector2(34, 34)
        b.position = at
        b.set_meta("at", at)
        b.set_meta("pha", _rng.randf() * TAU)
        b.pressed.connect(_on_pick.bind(b))
        _stage.add_child(b)
        _picks.append(b)


func _on_pick(b: Button) -> void:
    if not _picks.has(b) or not take_pick(khu):
        return
    _picks.erase(b)
    b.disabled = true
    _float(b.position + Vector2(8, 0), _reward_text(int(KHU[khu]["nhat"][4]), int(KHU[khu]["nhat"][5])))
    var tw := b.create_tween()
    if String(KHU[khu]["nhat"][6]) == "bay":   # chim bị đuổi thì bay vút đi
        tw.tween_property(b, "position", b.position + Vector2(160, -420), 0.7).set_ease(Tween.EASE_IN)
        tw.parallel().tween_property(b, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
    else:
        tw.tween_property(b, "scale", Vector2(1.5, 1.5), 0.1)
        tw.tween_property(b, "scale", Vector2.ZERO, 0.18)
    tw.tween_callback(b.queue_free)
    _update()


func _on_job() -> void:
    if khu == TRUONG:
        if job_ready(TRUONG):
            _open_quiz()
        return
    var r := do_job(khu)
    var v: Array = KHU[khu]["viec"]
    var sz := get_viewport().get_visible_rect().size
    if r == "done":
        _float(Vector2(sz.x * 0.4, sz.y * 0.6), _reward_text(int(v[3]), int(v[4])))
    if r == "done" and khu == VUON:   # tưới: mưa giọt nước
        for i in 16:
            var d := _float(Vector2(sz.x * _rng.randf_range(0.1, 0.85), sz.y * _rng.randf_range(0.42, 0.55)), "💧", 90.0)
            d.add_theme_font_size_override("font_size", 24)
    _update()


func _open_quiz() -> void:
    if _quiz != null and is_instance_valid(_quiz):
        _quiz.queue_free()
    var a := _rng.randi_range(2, 9)
    var c := _rng.randi_range(2, 9)
    var kind := _rng.randi_range(0, 2)
    var q := "%d + %d = ?" % [a, c]
    var right := a + c
    if kind == 1:
        q = "%d - %d = ?" % [a + c, a]
        right = c
    elif kind == 2:
        q = "%d × %d = ?" % [a, c]
        right = a * c
    var opts := [right, right + _rng.randi_range(1, 3), maxi(0, right - _rng.randi_range(1, 2))]
    opts.shuffle()
    _quiz = PanelContainer.new()
    _quiz.z_index = 3500
    _quiz.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _quiz.grow_horizontal = Control.GROW_DIRECTION_BOTH
    _quiz.grow_vertical = Control.GROW_DIRECTION_BOTH
    _quiz.custom_minimum_size = Vector2(340, 0)
    var sb: StyleBoxFlat = B.box(Color("#2f6b4a"), 16, 16)   # bảng phấn
    sb.border_color = Color("#b9793f")
    sb.set_border_width_all(8)
    _quiz.add_theme_stylebox_override("panel", sb)
    _root.add_child(_quiz)
    var v := B.column()
    v.add_theme_constant_override("separation", 12)
    _quiz.add_child(v)
    var msg := B.label("Đố bạn:", 18, Color("#d9f2cf"))
    v.add_child(msg)
    v.add_child(B.label(q, 40, Color.WHITE))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    v.add_child(row)
    for o in opts:
        var b := B.button(str(o), 26, Color("#fff7ea"), B.INK)
        b.custom_minimum_size = Vector2(0, 64)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.pressed.connect(func() -> void:
            if int(o) != right:
                msg.text = "Chưa đúng, thử lại nha!"
                b.disabled = true
                b.modulate.a = 0.4
            elif quiz_done():
                _quiz.queue_free()
                _quiz = null
                var sz := get_viewport().get_visible_rect().size
                _float(sz * Vector2(0.3, 0.45), "Giỏi quá! " + _reward_text(int(KHU[TRUONG]["viec"][3]), 0))
                _update())
        row.add_child(b)


func _float(at: Vector2, t: String, dy := -70.0) -> Label:
    var l := Label.new()
    l.text = t
    l.z_index = 2500
    l.position = at
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", 26)
    l.add_theme_color_override("font_color", Color("#fff6cf"))
    l.add_theme_color_override("font_outline_color", Color("#5a3410"))
    l.add_theme_constant_override("outline_size", 8)
    _stage.add_child(l)
    var tw := l.create_tween()
    tw.tween_property(l, "position:y", at.y + dy, 0.9)
    tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
    tw.tween_callback(l.queue_free)
    return l


static func _reward_text(e: int, c: int) -> String:
    var p := PackedStringArray()
    if e > 0: p.append("⚡+%d" % e)
    if c > 0: p.append("+%d xu" % c)
    return " ".join(p)


static func _clock_text(sec: int) -> String:
    return "%d:%02d" % [int(sec / 60.0), sec % 60]


# ------------------------------------------------------------------ cập nhật

func _process(delta: float) -> void:
    _acc += delta
    if _acc >= 1.0:
        _acc = 0.0
        if is_open():
            if _spawn(khu):
                _place_picks()
                changed.emit()
            _update()
        elif bong.is_visible_in_tree():
            bong.queue_redraw()
    if not is_open():
        return
    _t += delta
    var kieu := String(KHU[khu]["nhat"][6])
    for b in _picks:
        var at: Vector2 = b.get_meta("at")
        var p: float = _t + float(b.get_meta("pha"))
        match kieu:
            "bo":
                b.position = at + Vector2(sin(p * 0.7) * 26.0, 0)
                b.scale = Vector2(1.0 + sin(p * 6.0) * 0.12, 1.0)
            "nhay":
                b.position = at + Vector2(0, -absf(sin(p * 1.8)) * 46.0)
                b.rotation = cos(p * 1.8) * 0.5
            "bay":
                b.position = at + Vector2(sin(p * 0.9) * 40.0, sin(p * 2.3) * 16.0)
            _:
                b.scale = Vector2.ONE * (1.0 + sin(p * 3.0) * 0.08)


func _update() -> void:
    if khu < 0:
        return
    var s := _st(khu)
    var now := int(clock.call())
    var n: Array = KHU[khu]["nhat"]
    var v: Array = KHU[khu]["viec"]
    if int(s[1]) > 0:
        _pick_lbl.text = "%s: còn %d · mỗi lần %s" % [n[1], int(s[1]), _reward_text(int(n[4]), int(n[5]))]
    else:
        _pick_lbl.text = "%s: có lại sau %s" % [n[1], _clock_text(maxi(0, int(s[0]) - now))]
    var ready := job_ready(khu)
    var idle := int(s[2]) == 0 and not khu in LAM_NGAY
    var gift := _reward_text(int(v[3]), int(v[4]))
    if ready:
        _job_lbl.text = ("Làm đúng được %s" if khu == TRUONG else ("Rau khát nước rồi! Tưới được %s" if khu == VUON else "Xong rồi! Nhận %s")) % gift
        _job_b.text = String(v[2])
    elif idle:
        _job_lbl.text = "Bấm nút bên dưới, 30 phút sau nhận %s" % gift
        _job_b.text = String(v[0])
    else:
        _job_lbl.text = "%s · còn %s" % [v[1], _clock_text(maxi(0, int(s[2]) - now))]
        _job_b.text = "⏳ " + _clock_text(maxi(0, int(s[2]) - now))
    _job_b.disabled = not ready and not idle
    _job_b.modulate = Color.WHITE if not _job_b.disabled else Color(0.75, 0.75, 0.75)
    var ve := hinh(String(v[5][2 if ready else (0 if idle else 1)]))
    for c in _crops:
        c.texture = ve


## Hình 3D của một ký tự trong KHU; không có thì null.
static func hinh(kt: String) -> Texture2D:
    if not HINH.has(kt):
        return null
    var p: String = HINH[kt]
    return load("res://assets/%s/%s.png" % ["do" if p[0] == "d" else "chains", p.substr(2)]) as Texture2D


# ------------------------------------------------------------------ hình

## Phông nền: trời/tường phía trên, đất/sàn phía dưới; quán ăn vẽ thêm cửa sổ, kệ, quầy bếp.
class Nen extends Control:
    var khu := 0
    var k := {}

    func _draw() -> void:
        var w := size.x
        var h := size.y
        var y := float(k["chan"]) * h
        var tren := Color(String(k["tren"]))
        var duoi := Color(String(k["duoi"]))
        draw_rect(Rect2(0, 0, w, y), tren)
        draw_rect(Rect2(0, y, w, h - y), duoi)
        if khu == 0:
            for r in 14:
                for c in 8:
                    if (r + c) % 2 == 0:
                        draw_rect(Rect2(c * w / 8.0, y + r * w / 8.0, w / 8.0, w / 8.0), duoi.lightened(0.18))
            for x in [0.06, 0.78]:   # cửa sổ
                var f := Rect2(x * w, h * 0.17, w * 0.16, h * 0.09)
                draw_rect(f.grow(5), Color("#8a5a2b"))
                draw_rect(f, Color("#a8def5"))
                draw_line(f.position + Vector2(f.size.x * 0.5, 0), f.position + Vector2(f.size.x * 0.5, f.size.y), Color("#8a5a2b"), 4)
            draw_rect(Rect2(w * 0.28, h * 0.2, w * 0.44, 7), Color("#8a5a2b"))   # kệ chén bát
            for i in 6:
                draw_texture_rect(Chains.icon([0, 6, 2, 3, 5, 4][i], [6, 4, 5, 4, 6, 6][i]), Rect2(w * (0.3 + i * 0.072) - 5.0, h * 0.2 - 37.0, 42, 42), false)
            return
        for c in [Vector2(0.2, 0.17), Vector2(0.62, 0.2), Vector2(0.9, 0.165)]:   # mây
            for o in [Vector2(-22, 4), Vector2.ZERO, Vector2(24, 5)]:
                draw_circle(Vector2(c.x * w, c.y * h) + o, 20, Color(1, 1, 1, 0.75))
        var rng := RandomNumberGenerator.new()
        rng.seed = khu + 11
        for i in 26:
            draw_circle(Vector2(rng.randf() * w, rng.randf_range(y + 30, h)), rng.randf_range(16, 46), Color(duoi.lightened(0.15) if i % 2 == 0 else duoi.darkened(0.05), 0.5))
        if khu == 2:   # bờ cỏ phía trên sông + gợn sóng
            draw_rect(Rect2(0, y, w, h * 0.12), Color("#8fd06a"))
            draw_rect(Rect2(0, y + h * 0.12, w, 10), Color("#f5dc9a"))
            for i in 16:
                draw_arc(Vector2(rng.randf() * w, rng.randf_range(h * 0.48, h * 0.95)), 14, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.6), 2)
        elif khu == 3:   # tấm bạt bày hàng
            var bat := _luong()
            bat.bg_color = Color("#e8d6b0")
            bat.border_color = Color("#b98a4c")
            draw_style_box(bat, Rect2(w * 0.45, h * 0.65, w * 0.48, h * 0.07))
        elif khu == 7:   # dây treo đèn lồng
            draw_line(Vector2(w * 0.08, h * 0.468), Vector2(w * 0.92, h * 0.468), Color("#7a5230"), 3)
        elif khu == 1:   # luống đất
            for r in 3:
                draw_texture_rect(preload("res://assets/do/luong.png"), Rect2(w * 0.06, h * (0.525 + r * 0.066), w * 0.88, h * 0.062), false)
        elif khu == 4:   # ruộng nước
            var sb := _luong()
            sb.bg_color = Color("#8fc7d6")
            sb.border_color = Color("#7a9a3a")
            draw_style_box(sb, Rect2(w * 0.06, h * 0.49, w * 0.88, h * 0.225))

    func _luong() -> StyleBoxFlat:
        var s := StyleBoxFlat.new()
        s.bg_color = Color("#9a6a42")
        s.border_color = Color("#7a4f2e")
        s.set_border_width_all(4)
        s.set_corner_radius_all(14)
        return s


## Quầy bếp quán ăn.
class Quay extends Control:
    func _draw() -> void:
        var w := size.x
        var h := size.y
        draw_texture_rect(preload("res://assets/do/quay.png"), Rect2(w * 0.1, h * 0.41 - w * 0.8 * 0.25, w * 0.8, w * 0.8 * 0.25), false)


## Người (ảnh toàn thân, chân bước) hoặc thú cưng đi lại trong 1 vùng, thỉnh thoảng dừng và hiện hình cảm xúc.
class Nguoi extends Control:
    const CAO := 150.0   # người lớn cao bao nhiêu điểm trên màn (rộng 480)
    var thu := false
    var nau := false
    var ngoi := false
    var _tex: Texture2D
    var _vung: Rect2
    var _sz: Vector2
    var _noi: Array
    var _rng := RandomNumberGenerator.new()
    var _p: Vector2
    var _dich: Vector2
    var _nghi := 0.0
    var _t := 0.0
    var _flip := false
    var _pha := 0.0      # mỗi khách ăn lệch nhịp nhau
    var _bubble: Label

    func setup(tex: Texture2D, vung: Rect2, sz: Vector2, noi: Array, hat: int) -> void:
        _tex = tex
        _vung = vung
        _sz = sz
        _noi = noi
        _rng.seed = hat
        _pha = _rng.randf() * 3.4
        _p = _diem()
        _dich = _diem()
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        _bubble = Label.new()
        _bubble.visible = false
        _bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _bubble.add_theme_font_size_override("font_size", 24)
        _bubble.position = Vector2(10, -84.0 if thu else -CAO * _cao() - 22.0)
        add_child(_bubble)

    ## Trẻ em thấp hơn: ảnh của các bé được lưu thấp hơn 512 theo đúng tỉ lệ.
    func _cao() -> float:
        return _tex.get_height() / 512.0 if _tex != null else 1.0

    func _diem() -> Vector2:
        return Vector2(_rng.randf_range(_vung.position.x, _vung.end.x), _rng.randf_range(_vung.position.y, _vung.end.y)) * _sz

    ## Ngồi ăn (1-b 23/12): chỉ vẽ từ hông trở lên, bàn che phần dưới; cúi gắp, đưa đũa lên miệng rồi nhai.
    func _ve_ngoi(lat: float) -> void:
        const HONG := 0.54   # cắt ảnh ngang hông
        const GHE := 0.36    # hông cao bao nhiêu phần người lớn (trẻ em ngồi ghế kê cao cho bằng bàn)
        var h := CAO * _cao()
        var w := h * _tex.get_width() / _tex.get_height()
        var k := fposmod(_t + _pha, 3.4)   # 0-0.5 cúi gắp, 0.5-1 đưa lên, 1-3.4 nhai
        var cui := sin(clampf(k / 1.0, 0.0, 1.0) * PI)
        var nhai := absf(sin(_t * 7.0)) * 1.1 if k > 1.0 and k < 2.9 else 0.0
        var goc := Vector2(0, -CAO * GHE + cui * 5.0)
        draw_set_transform(goc + Vector2(0, nhai), sin(_t * 0.9 + _pha) * 0.012 + cui * 0.05 * lat, Vector2(lat, 1))
        draw_texture_rect_region(_tex, Rect2(-w * 0.5, -h * HONG, w, h * HONG), Rect2(0, 0, _tex.get_width(), _tex.get_height() * HONG))
        if k < 1.25:
            var len_mieng := smoothstep(0.45, 1.0, k)
            var bat := Vector2(16, -14)
            var mieng := Vector2(3, -h * 0.405)
            var dau := bat.lerp(mieng, len_mieng)
            var tay := dau + Vector2(20, 13)
            draw_line(dau, tay + Vector2(5, 1), Color("#8a4b1e"), 2.0, true)
            draw_line(dau + Vector2(0, 2.5), tay + Vector2(4, 5), Color("#a8622c"), 2.0, true)
            draw_circle(tay + Vector2(3, 3), 4.6, Color("#d8a07a"))
            if len_mieng > 0.02:
                draw_circle(dau, 3.2, Color("#ffe9b0"))
        draw_set_transform(Vector2.ZERO)

    func _process(delta: float) -> void:
        _t += delta
        if _nghi > 0.0:
            _nghi -= delta
            if _nghi <= 0.0:
                _bubble.visible = false
                _dich = _diem()
        else:
            var d := _dich - _p
            var step := (70.0 if thu else (30.0 if nau else 48.0)) * delta
            if d.length() <= step:
                _p = _dich
                _nghi = _rng.randf_range(1.5, 4.0)
                _bubble.visible = nau or _rng.randf() < 0.7
                _bubble.text = String(_noi[_rng.randi() % _noi.size()])
            else:
                _p += d.normalized() * step
                _flip = d.x < 0.0
        position = _p
        if not nau:
            z_index = int(_p.y / _sz.y * 1000.0)
        queue_redraw()

    func _draw() -> void:
        var di := _nghi <= 0.0
        var nhun := absf(sin(_t * 8.0)) * 4.0 if di or nau else 0.0
        if not nau and not ngoi:
            draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
            draw_circle(Vector2.ZERO, 24, Color(0, 0, 0, 0.18))
        var lat := -1.0 if _flip else 1.0
        if ngoi and _tex != null:
            _ve_ngoi(lat)
        elif thu:
            draw_set_transform(Vector2(0, -nhun), 0.0, Vector2(lat, 1))
            draw_texture_rect(_tex, Rect2(-32, -60, 64, 64), false)
        elif _tex != null:
            # hình cắt rời: 2 chân nhấc luân phiên, thân nhún và nghiêng nhẹ theo bước
            var h := CAO * _cao()
            var w := h * _tex.get_width() / _tex.get_height()
            var tw := float(_tex.get_width())
            var th := float(_tex.get_height())
            var buoc := sin(_t * 8.0) if di and not nau and not ngoi else 0.0
            var cat := 0.8   # từ đây xuống là cẳng chân
            for s in 2:
                var nhac := maxf(0.0, buoc if s == 0 else -buoc) * h * 0.035
                draw_set_transform(Vector2(0, -nhac), 0.0, Vector2(lat, 1))
                draw_texture_rect_region(_tex, Rect2(-w * 0.5 + s * w * 0.5, -h * (1.0 - cat), w * 0.5, h * (1.0 - cat)),
                        Rect2(s * tw * 0.5, th * cat, tw * 0.5, th * (1.0 - cat)))
            draw_set_transform(Vector2(0, -absf(buoc) * h * 0.012 - (absf(sin(_t * 4.0)) * 3.0 if nau else 0.0)), buoc * 0.02, Vector2(lat, 1))
            draw_texture_rect_region(_tex, Rect2(-w * 0.5, -h, w, h * cat + 2.0), Rect2(0, 0, tw, th * cat + 2.0 * th / h))
        draw_set_transform(Vector2.ZERO)


## Dấu "!" nảy trên các khu đang có đồ để nhặt/thu.
class Bong extends Control:
    var trong: Node
    var scene: Control

    func attach(s: Control) -> void:
        scene = s
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        scene.draw.connect(queue_redraw)

    func _draw() -> void:
        if scene == null:
            return
        scene.set("_off", Vector2.ZERO)
        var s := float(scene.get("_s"))
        var plots: Array = scene.get("PLOT_POS")
        for i in plots.size():
            if not trong.finished(i):
                continue
            var on: bool = trong.has_ready(i)
            var c: Vector2 = scene._iso(plots[i].x + 4.0, plots[i].y + 4.0, 5.2)
            var r := clampf(s * 0.62, 15.0, 30.0)
            draw_circle(c + Vector2(0, 2), r + 3, Color(0, 0, 0, 0.2))
            draw_circle(c, r + 3, Color.WHITE)
            draw_circle(c, r, Color("#f0442e") if on else Color("#2fb3a6"))
            var f := ThemeDB.fallback_font
            var fs := int(r * (1.4 if on else 0.8))
            var t := "!" if on else "Vào"
            var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
            draw_string(f, c + Vector2(-tw * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
