extends "res://bang.gd"
## Album gia đình (acc2 22/12/2026): chạm mốc lớn thì mở 1 tấm hình. Hình ghép từ ảnh đang có;
## thả ảnh vẽ thật vào assets/album/<số 1..12>.png là tự dùng ảnh đó. Lưu: {"seen": số hình đã xem} (chấm báo hình mới).

## [tên, lời, loại mốc, cần, chữ mốc, ảnh nền, các nhân vật]. Nhân vật: "be", "vo", "chong" hoặc số khách.
const HINH := [
    ["Ngày đầu mở quán", "Bếp nhỏ đỏ lửa lần đầu tiên.", "served", 1, "Giao đơn đầu tiên", "k1_1", ["be", "vo"]],
    ["Quán có khách rồi!", "Khách vào ngồi kín bàn, bếp chạy không kịp thở.", "served", 25, "Giao 25 đơn", "k1_3", ["chong", "vo"]],
    ["Quán cơm nhà mình", "Ngày treo đèn lồng và bảng hiệu.", "area", 1, "Xây xong Quán cơm", "k1_5", ["be", "vo", "chong"]],
    ["Vườn rau xanh", "Rau tự trồng, sáng hái trưa nấu.", "area", 2, "Xây xong khu 2", "k2_2", ["be", "chong"]],
    ["Bạn của quán", "Mười câu chuyện đầu tiên được kể bên bàn ăn.", "story", 10, "Nghe 10 mẩu chuyện", "k1_4", ["be", 7, 8]],
    ["Đãi tiệc", "Bữa tiệc đầu tiên quán nấu trọn vẹn.", "party", 1, "Nấu xong 1 bữa tiệc", "k1_5", ["vo", 9, 11]],
    ["Đi chợ quê", "Cả nhà xách giỏ đi chợ từ sáng sớm.", "area", 4, "Xây xong khu 4", "k4_2", ["vo", "be"]],
    ["Cánh đồng lúa", "Gió thổi, lúa rì rào, diều bay cao.", "area", 5, "Xây xong khu 5", "k5_2", ["be", "chong"]],
    ["Trường làng", "Tan học là chạy ngay về bếp.", "area", 6, "Xây xong khu 6", "k6_1", ["be", 7]],
    ["Sân quán rực rỡ", "Đèn, hoa, bàn ghế: góc nào cũng xinh.", "decor", 6, "Sắm 6 món trang trí", "k1_4", ["vo", "chong"]],
    ["Bếp trưởng", "Một trăm năm mươi đơn, chưa ai chê mặn.", "served", 150, "Giao 150 đơn", "k1_2", ["vo"]],
    ["Cả nhà mình", "Đi đâu rồi cũng về ăn cơm nhà.", "area", 8, "Xây xong cả 8 khu", "", ["be", "vo", "chong"]],
]

var seen := 0
var stats: Callable   # () -> {"served","area","story","party","decor"}


func setup(stats_fn: Callable) -> void:
    stats = stats_fn
    make("Album gia đình", Color("#8a7ad6"))


func is_unlocked(i: int, st: Dictionary) -> bool:
    return int(st.get(HINH[i][2], 0)) >= int(HINH[i][3])


func total() -> int:
    var st: Dictionary = stats.call()
    var n := 0
    for i in HINH.size():
        if is_unlocked(i, st):
            n += 1
    return n


func has_new() -> bool:
    return total() > seen


func open() -> void:
    super.open()
    seen = maxi(seen, total())


func get_state() -> Dictionary:
    return {"seen": seen}


func set_state(v: Variant) -> void:
    seen = clampi(to_int((v as Dictionary).get("seen"), 0), 0, HINH.size()) if v is Dictionary else 0


func fill() -> void:
    var st: Dictionary = stats.call()
    _sub.text = "Mỗi mốc lớn của quán là một tấm hình · %d/%d" % [total(), HINH.size()]
    for i in HINH.size():
        _list.add_child(_photo(i, is_unlocked(i, st), int(st.get(HINH[i][2], 0))))


func _photo(i: int, on: bool, have: int) -> Control:
    var h: Array = HINH[i]
    var p := PanelContainer.new()
    p.mouse_filter = Control.MOUSE_FILTER_PASS
    p.add_theme_stylebox_override("panel", box(Color.WHITE if on else OFF, 6, 10))
    var v := column()
    p.add_child(v)
    if not on:
        v.add_child(label("🔒 " + String(h[0]), 17, SOFT))
        v.add_child(label("%s (%d/%d)" % [h[4], mini(have, int(h[3])), int(h[3])], 14, SOFT))
        return p
    var art := "res://assets/album/%d.png" % (i + 1)
    if ResourceLoader.exists(art):
        v.add_child(picture(load(art), 0, 240))
    else:
        v.add_child(_compose(String(h[5]), h[6]))
    v.add_child(label(String(h[0]), 19, INK))
    v.add_child(label(String(h[1]), 14, SOFT))
    return p


func _compose(bg: String, people: Array) -> Control:
    var f := Control.new()
    f.custom_minimum_size = Vector2(0, 220)
    f.clip_contents = true
    f.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var path := "res://assets/town/%s.png" % bg
    var parts: Array = [[Color("#bfe6f7"), 0.0, 0.62], [Color("#a9d98a"), 0.62, 1.0]]
    if bg == "":   # tấm cuối: cảnh cả làng
        path = ""
        parts = [[Color("#ffd9a8"), 0.0, 0.55], [Color("#8fcf86"), 0.55, 1.0]]
    for q in parts:
        var r := ColorRect.new()
        r.color = q[0]
        r.anchor_right = 1.0
        r.anchor_top = q[1]
        r.anchor_bottom = q[2]
        r.mouse_filter = Control.MOUSE_FILTER_IGNORE
        f.add_child(r)
    var backs := [path] if path != "" else ["res://assets/town/k1_5.png", "res://assets/town/k1_3.png", "res://assets/town/k6_1.png"]
    for k in backs.size():
        if ResourceLoader.exists(backs[k]):
            var b := picture(load(backs[k]), 0, 0)
            b.anchor_left = float(k) / backs.size()
            b.anchor_right = float(k + 1) / backs.size()
            b.anchor_bottom = 0.86
            f.add_child(b)
    var n := people.size()
    for k in n:
        var t := _person(people[k])
        if t == null:
            continue
        var im := picture(t, 0, 0)
        var cx := (k + 1.0) / (n + 1.0)
        im.anchor_left = cx - 0.17
        im.anchor_right = cx + 0.17
        im.anchor_top = 0.42
        im.anchor_bottom = 1.0
        f.add_child(im)
    return f


func _person(who: Variant) -> Texture2D:
    if who is int:
        return customer_tex(who)
    match String(who):
        "be":
            return load(Vai.anh_be())
        "vo":
            return load("res://assets/vo.png")
        _:
            return load("res://assets/chong.png")
