extends "res://bang.gd"
## Sự kiện lễ (acc2tabA 23/12/2026, chủ yêu cầu). Mỗi dịp có 6 món lễ nấu từ nguyên liệu trên bàn / trong kho,
## mỗi món 1 lần mỗi ngày -> sao; giao đơn cũng được sao; đủ sao thì nhận mốc thưởng, mốc cuối tặng cây trưng ở sân.
## Thêm dịp mới: thêm 1 mục CUỐI bảng LE + hình assets/le/<hinh>_1..6.png, <hinh>_cay.png. Không cần đổi máy chủ.
## Lưu riêng từng dịp nên chỉnh đồng hồ qua lại không làm lại được từ đầu. Dịp đã qua mà mốc chưa bấm nhận thì tự trả.

signal rewarded(energy: int, coins: int, gems: int)
signal cooked(ten: String)
signal changed()

const Chains := preload("res://merge_chains.gd")
const SAO_MON := 10
const SAO_DON := 3
const NANG_LUONG_MON := 5
const CAP_MO := 3   # bếp cấp 3 mới hiện nút (món dễ nhất mở ở cấp 3)
## [sao cần, năng lượng, xu, kim cương]; mốc cuối tặng thêm cây.
const MOC := [[30, 20, 60, 1], [90, 30, 120, 2], [170, 40, 200, 3], [260, 50, 300, 5], [360, 80, 500, 10]]

## mon: [tên, [[chuỗi, cấp], ...], câu giới thiệu]
const LE := [
    {"id": "noel26", "ten": "Giáng Sinh", "hinh": "noel", "tu": "2026-12-20", "den": "2027-01-03", "mau": "#d8262c", "cay": "Cây thông Giáng Sinh", "mon": [
        ["Sữa trứng nóng", [[2, 1], [4, 1], [5, 1]], "Uống ấm bụng đêm lạnh"],
        ["Bánh quy gừng", [[1, 2], [2, 1], [5, 2], [6, 1]], "Hai bạn bánh nắm tay nhau"],
        ["Súp kem cà rốt", [[0, 4], [4, 1], [6, 2]], "Rắc bánh mì giòn lên trên"],
        ["Vòng bánh mì bơ", [[1, 3], [4, 2], [6, 1]], "Tròn như vòng hoa treo cửa"],
        ["Bánh khúc cây", [[1, 2], [2, 1], [4, 2], [5, 2]], "Bánh cuộn phủ tuyết đường"],
        ["Cây thông rau củ", [[0, 3], [3, 1], [3, 1], [4, 3]], "Rau cũng đẹp như cây thông"]]},
    {"id": "tet27", "ten": "Tết Đinh Mùi", "hinh": "tet", "tu": "2027-01-22", "den": "2027-02-14", "mau": "#e0452a", "cay": "Chậu mai vàng", "mon": [
        ["Dưa món", [[0, 3], [0, 3], [5, 1], [6, 2]], "Giòn giòn ăn kèm bánh chưng"],
        ["Mứt cà rốt", [[0, 3], [5, 1], [5, 1]], "Mời khách nhâm nhi đầu năm"],
        ["Bánh thuẫn", [[1, 1], [2, 1], [2, 1], [5, 1]], "Nở bung như hoa, may mắn cả năm"],
        ["Trứng kho", [[2, 1], [2, 1], [5, 1], [6, 3]], "Nồi kho thơm cả nhà"],
        ["Bánh chưng", [[7, 2], [7, 2], [6, 1], [6, 2]], "Gói lá xanh, buộc lạt vuông"],
        ["Chả giò tôm", [[10, 1], [8, 2], [0, 3], [2, 1]], "Vàng giòn, chấm nước mắm"]]},
]

var data := {}                 # id dịp -> {"sao", "nhan": [0/1], "ngay", "nau": [0/1]}
var clock: Callable = day_now  # bài thử thay bằng ngày giả
var _game: Node


func setup(game: Node) -> void:
    _game = game
    make("Sự kiện", Color("#d8262c"))
    var t := Timer.new()   # đang chơi mà qua 0h
    t.wait_time = 20.0
    t.autostart = true
    t.timeout.connect(roll)
    add_child(t)


static func ngay(s: String) -> int:
    return floori(Time.get_unix_time_from_datetime_string(s) / 86400.0)


## Dịp đang diễn ra: chỉ số trong LE, -1 = không có.
func le_now() -> int:
    var d := int(clock.call())
    for i in LE.size():
        if d >= ngay(LE[i]["tu"]) and d <= ngay(LE[i]["den"]):
            return i
    return -1


func active() -> bool:
    return le_now() >= 0


func ten() -> String:
    var i := le_now()
    return String(LE[i]["ten"]) if i >= 0 else ""


func con_lai() -> int:
    var i := le_now()
    return ngay(LE[i]["den"]) - int(clock.call()) + 1 if i >= 0 else 0


static func _moi() -> Dictionary:
    return {"sao": 0, "nhan": [0, 0, 0, 0, 0], "ngay": 0, "nau": [0, 0, 0, 0, 0, 0]}


func _d(i: int) -> Dictionary:
    var id := String(LE[i]["id"])
    if not data.has(id):
        data[id] = _moi()
    return data[id]


## Sang ngày mới: nấu lại được đủ món (lùi đồng hồ thì không). Dịp đã qua: trả nốt mốc chưa nhận.
func roll() -> void:
    var now := int(clock.call())
    var i := le_now()
    var dirty := false
    if i >= 0:
        var d := _d(i)
        if now > int(d["ngay"]):
            d["ngay"] = now
            d["nau"] = [0, 0, 0, 0, 0, 0]
            dirty = true
    for k in LE.size():
        if data.has(LE[k]["id"]) and now > ngay(LE[k]["den"]):
            for m in MOC.size():
                if nhan_moc(k, m):
                    dirty = true
    if dirty:
        refresh()
        changed.emit()


func sao() -> int:
    var i := le_now()
    return int(_d(i)["sao"]) if i >= 0 else 0


## Cấp bếp cần để có đủ nguyên liệu của món.
static func cap_mo(le: int, m: int) -> int:
    var c := 1
    for n in LE[le]["mon"][m][1]:
        c = maxi(c, int(Chains.CHAINS[int(n[0])]["unlock"]))
    return c


static func xu_mon(le: int, m: int) -> int:
    var t := 0
    for n in LE[le]["mon"][m][1]:
        t += Chains.order_reward(int(n[0]), int(n[1]))
    return t


func nau_duoc(m: int) -> bool:
    var i := le_now()
    return i >= 0 and int(_d(i)["nau"][m]) == 0 and int(_game.kitchen_level) >= cap_mo(i, m) \
            and (_game.tim_nguyen_lieu(LE[i]["mon"][m][1])["thieu"] as Array).is_empty()


func nau(m: int) -> bool:
    roll()
    if m < 0 or m >= 6 or not nau_duoc(m):
        return false
    var i := le_now()
    var d := _d(i)
    d["nau"][m] = 1   # đánh dấu trước: bấm dồn không nấu 2 lần
    d["sao"] = int(d["sao"]) + SAO_MON
    _game.lay_nguyen_lieu(_game.tim_nguyen_lieu(LE[i]["mon"][m][1]))
    cooked.emit(String(LE[i]["mon"][m][0]))
    rewarded.emit(NANG_LUONG_MON, xu_mon(i, m), 0)
    refresh()
    return true


## Giao 1 đơn cho khách.
func giao_don() -> void:
    var i := le_now()
    if i >= 0:
        roll()
        _d(i)["sao"] = int(_d(i)["sao"]) + SAO_DON
        refresh()


func nhan_duoc(i: int, m: int) -> bool:
    return data.has(LE[i]["id"]) and int(_d(i)["nhan"][m]) == 0 and int(_d(i)["sao"]) >= int(MOC[m][0])


func nhan_moc(i: int, m: int) -> bool:
    if not nhan_duoc(i, m):
        return false
    _d(i)["nhan"][m] = 1
    rewarded.emit(int(MOC[m][1]), int(MOC[m][2]), int(MOC[m][3]))
    refresh()
    return true


## Hình các cây đã được tặng (sân quán vẽ).
func cay() -> Array:
    var out := []
    for i in LE.size():
        if data.has(LE[i]["id"]) and int(_d(i)["nhan"][MOC.size() - 1]) == 1:
            out.append(hinh(i, "cay"))
    return out


func has_ready() -> bool:
    var i := le_now()
    if i < 0:
        return false
    for m in MOC.size():
        if nhan_duoc(i, m):
            return true
    for m in 6:
        if nau_duoc(m):
            return true
    return false


static func hinh(i: int, so: Variant) -> Texture2D:
    var p := "res://assets/le/%s_%s.png" % [LE[i]["hinh"], so]
    return load(p) if ResourceLoader.exists(p) else null


func get_state() -> Dictionary:
    return data.duplicate(true)


func set_state(v: Variant) -> void:
    data = {}
    if v is Dictionary:
        for i in LE.size():
            var s: Variant = (v as Dictionary).get(LE[i]["id"])
            if s is Dictionary:
                var d := _d(i)
                d["sao"] = clampi(to_int(s.get("sao"), 0), 0, 99999)
                d["ngay"] = clampi(to_int(s.get("ngay"), 0), 0, ngay(LE[i]["den"]))
                for k in ["nhan", "nau"]:
                    var a: Variant = s.get(k)
                    for x in (d[k] as Array).size():
                        d[k][x] = 1 if a is Array and x < (a as Array).size() and to_int(a[x], 0) == 1 else 0
    refresh()


# ------------------------------------------------------------------ giao diện

func open() -> void:
    roll()
    super.open()


func fill() -> void:
    var i := le_now()
    if i < 0:
        _title.text = "Sự kiện"
        _sub.text = ""
        _list.add_child(label("Chưa tới dịp lễ. Khi nào có lễ, bếp mình sẽ có món mới nha!", 18, INK))
        return
    var L: Dictionary = LE[i]
    var d := _d(i)
    _title.text = "Bếp %s" % L["ten"]
    _sub.text = "Còn %d ngày · Mỗi món 1 lần/ngày · Giao đơn +%d ⭐" % [con_lai(), SAO_DON]
    _list.add_child(label("⭐ %d" % int(d["sao"]), 26, Color(String(L["mau"]))))
    var bar := ProgressBar.new()
    bar.custom_minimum_size = Vector2(0, 14)
    bar.max_value = int(MOC[MOC.size() - 1][0])
    bar.value = int(d["sao"])
    bar.show_percentage = false
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_theme_stylebox_override("background", box(Color("#ead9b8"), 7, 0))
    bar.add_theme_stylebox_override("fill", box(Color("#ffb347"), 7, 0))
    _list.add_child(bar)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 4)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _list.add_child(row)
    for m in MOC.size():
        row.add_child(_nut_moc(i, m))
    var g := card(Color("#fff0c9"))
    g[1].add_child(picture(hinh(i, "cay"), 74, 74))
    g[1].add_child(label("Đủ %d ⭐ được tặng %s, trưng ở sân quán hoài luôn!" % [int(MOC[MOC.size() - 1][0]), L["cay"]], 15, INK, HORIZONTAL_ALIGNMENT_LEFT))
    _list.add_child(g[0])
    for m in 6:
        _list.add_child(_the_mon(i, m))


func _nut_moc(i: int, m: int) -> Button:
    var t: Array = MOC[m]
    var ok := nhan_duoc(i, m)
    var got := int(_d(i)["nhan"][m]) == 1
    var b := button("%s\n⚡%d\n%d xu\n💎%d" % ["Đã nhận" if got else ("NHẬN" if ok else "%d ⭐" % int(t[0])), int(t[1]), int(t[2]), int(t[3])], 12,
            DONE if got else (GREEN if ok else CARD), Color.WHITE if ok else INK)
    b.custom_minimum_size = Vector2(0, 88)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.disabled = not ok
    b.pressed.connect(func() -> void:
        if nhan_moc(i, m):
            changed.emit())
    return b


func _the_mon(i: int, m: int) -> Control:
    var mon: Array = LE[i]["mon"][m]
    var done := int(_d(i)["nau"][m]) == 1
    var khoa := int(_game.kitchen_level) < cap_mo(i, m)
    var c := card(DONE if done else CARD)
    var h := picture(hinh(i, m + 1), 84, 84)
    h.modulate.a = 0.45 if khoa else 1.0
    c[1].add_child(h)
    var v := column()
    c[1].add_child(v)
    v.add_child(label(String(mon[0]), 17, INK, HORIZONTAL_ALIGNMENT_LEFT))
    v.add_child(label(String(mon[2]), 12, SOFT, HORIZONTAL_ALIGNMENT_LEFT))
    v.add_child(label("+%d ⭐   +%d xu   +%d ⚡" % [SAO_MON, xu_mon(i, m), NANG_LUONG_MON], 13, INK, HORIZONTAL_ALIGNMENT_LEFT))
    var r := HBoxContainer.new()
    r.add_theme_constant_override("separation", 2)
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    v.add_child(r)
    var con := {}   # đếm để 2 nguyên liệu giống nhau thì thiếu cái nào mờ cái đó
    for n in _game.tim_nguyen_lieu(mon[1])["thieu"]:
        con[str(n)] = int(con.get(str(n), 0)) + 1
    for x in range(mon[1].size() - 1, -1, -1):
        var n: Array = mon[1][x]
        var thieu := int(con.get(str(n), 0)) > 0
        if thieu:
            con[str(n)] -= 1
        var o := PanelContainer.new()
        o.mouse_filter = Control.MOUSE_FILTER_IGNORE
        o.add_theme_stylebox_override("panel", box(Color("#f3d9cf") if thieu and not done else Color("#cdeec0"), 8, 2))
        var p := picture(Chains.icon(int(n[0]), int(n[1])), 34, 34)
        p.modulate.a = 0.5 if thieu and not done else 1.0
        o.add_child(p)
        r.add_child(o)
        r.move_child(o, 0)
    if not done and not khoa and not nau_duoc(m):
        v.add_child(label("Thiếu: %s" % Chains.names_of(_game.tim_nguyen_lieu(mon[1])["thieu"]), 12, Color("#b0402a"), HORIZONTAL_ALIGNMENT_LEFT))
    var ok := nau_duoc(m)
    var b := button("Mai nấu\ntiếp" if done else ("Bếp cấp\n%d" % cap_mo(i, m) if khoa else ("NẤU" if ok else "Chưa đủ")), 14, GREEN if ok else OFF, Color.WHITE if ok else SOFT)
    b.custom_minimum_size = Vector2(78, 52)
    b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    b.disabled = not ok
    b.pressed.connect(nau.bind(m))
    c[1].add_child(b)
    return c[0]
