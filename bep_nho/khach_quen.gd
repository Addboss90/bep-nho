extends "res://bang.gd"
## Khách quen (acc2 22/12/2026): giao đủ đơn cho 1 khách -> mở từng mẩu chuyện (chuyen_khach.gd), mẩu cuối kèm quà lưu niệm
## trưng ở kệ trong sân quán (trang_tri.gd vẽ). Lưu: {"n": {"<who>": số đơn}, "d": {"<who>": đã đọc tới mẩu mấy}}.

signal unlocked(who: int, stage: int)   # vừa mở mẩu chuyện stage (1..3)
signal read_changed()                   # vừa đọc chuyện mới -> tắt chấm báo

const Chuyen := preload("res://chuyen_khach.gd")
const Orders := preload("res://order_panel.gd")
const NEED := [1, 3, 6]          # số đơn để mở mẩu 1, 2, 3
const GEMS := [1, 1, 3]

var count := {}   # who -> số đơn đã giao
var read := {}    # who -> đã đọc tới mẩu mấy
var _show := -1   # đang xem khách nào (-1 = danh sách)


func setup() -> void:
    make("Khách quen", Color("#e88aa6"))


func close() -> void:
    if _show >= 0 and is_open():   # đang đọc chuyện -> về danh sách
        _show = -1
        refresh()
        return
    super.close()


func open() -> void:
    _show = -1
    super.open()


func open_story(who: int) -> void:
    super.open()
    _show = who
    refresh()


func served(who: int) -> void:
    if not Chuyen.CHUYEN.has(who):
        return
    var before := stage(who)
    count[who] = mini(int(count.get(who, 0)) + 1, 9999)
    var now := stage(who)
    refresh()
    if now > before:
        unlocked.emit(who, now)


func stage(who: int) -> int:
    var n := int(count.get(who, 0))
    var s := 0
    for need in NEED:
        if n >= int(need):
            s += 1
    return s


func is_new(who: int) -> bool:
    return stage(who) > int(read.get(who, 0))


func has_new() -> bool:
    return Chuyen.CHUYEN.keys().any(is_new)


func total_stories() -> int:
    var t := 0
    for who in Chuyen.CHUYEN:
        t += stage(who)
    return t


## Quà đã nhận, theo thứ tự khách: [[hình, tên], ...]
func gifts() -> Array:
    var out := []
    for who in Chuyen.CHUYEN:
        if stage(who) >= NEED.size():
            out.append(Chuyen.CHUYEN[who]["q"])
    return out


func name_of(who: int) -> String:
    return Vai.ten_khach(who, String(Orders.CUSTOMERS[who][0]))


func get_state() -> Dictionary:
    var n := {}
    for who in count:
        n[str(who)] = int(count[who])
    var d := {}
    for who in read:
        d[str(who)] = int(read[who])
    return {"n": n, "d": d}


func set_state(v: Variant) -> void:
    count = {}
    var n: Variant = (v as Dictionary).get("n") if v is Dictionary else null
    if n is Dictionary:
        for who in Chuyen.CHUYEN:
            var c := clampi(to_int((n as Dictionary).get(str(who)), 0), 0, 9999)
            if c > 0:
                count[who] = c
    read = {}
    var d: Variant = (v as Dictionary).get("d") if v is Dictionary else null
    for who in count:   # bản lưu cũ chưa có "d": coi như đã đọc, không báo dồn
        var r := clampi(to_int((d as Dictionary).get(str(who)), 0), 0, stage(who)) if d is Dictionary else stage(who)
        if r > 0:
            read[who] = r
    refresh()


func fill() -> void:
    if _show >= 0:
        _fill_story(_show)
        return
    _title.text = "Khách quen"
    _sub.text = "Giao món cho khách để nghe chuyện và nhận quà lưu niệm · %d/%d mẩu chuyện" % [total_stories(), Chuyen.CHUYEN.size() * NEED.size()]
    for who in Chuyen.CHUYEN:
        var s := stage(who)
        var n := int(count.get(who, 0))
        var c := card(DONE if s == NEED.size() else CARD)
        var row: HBoxContainer = c[1]
        var pic := picture(customer_tex(who), 54, 54)
        if n == 0:
            pic.modulate = Color(0.3, 0.26, 0.22, 0.6)
        row.add_child(pic)
        var col := column()
        row.add_child(col)
        col.add_child(label("%s  %s" % [name_of(who), "❤️".repeat(s) + "🤍".repeat(NEED.size() - s)], 17, INK, HORIZONTAL_ALIGNMENT_LEFT))
        var t := "Đã thân thiết · %s %s" % Chuyen.CHUYEN[who]["q"] if s == NEED.size() else "Giao thêm %d đơn để mở chuyện mới" % (int(NEED[s]) - n)
        col.add_child(label(t, 13, SOFT, HORIZONTAL_ALIGNMENT_LEFT))
        if s > 0:
            var b := button("Mới!" if is_new(who) else "Đọc", 15, Color("#e5483d") if is_new(who) else GREEN, Color.WHITE)
            b.custom_minimum_size = Vector2(66, 46)
            b.pressed.connect(func() -> void:
                _show = who
                _scroll.scroll_vertical = 0
                refresh())
            row.add_child(b)
        _list.add_child(c[0])


func _fill_story(who: int) -> void:
    var s := stage(who)
    if is_new(who):
        read[who] = s
        read_changed.emit()
    var d: Dictionary = Chuyen.CHUYEN[who]
    _title.text = "Chuyện của " + name_of(who)
    _sub.text = "Bấm Đóng để về danh sách khách"
    _list.add_child(picture(customer_tex(who), 0, 150))
    for i in NEED.size():
        var c := card(CARD if i < s else OFF)
        var txt := String(d["k"][i]).replace("{ten}", name_of(who)) if i < s else "🔒 Mở khi giao đủ %d đơn" % int(NEED[i])
        c[1].add_child(label(txt, 17, INK if i < s else SOFT, HORIZONTAL_ALIGNMENT_LEFT))
        _list.add_child(c[0])
    if s == NEED.size():
        _list.add_child(label(String(d["q"][0]), 44, INK))
        _list.add_child(label("Quà lưu niệm: %s\nĐang trưng ở sân quán" % String(d["q"][1]), 16, TEAL))
