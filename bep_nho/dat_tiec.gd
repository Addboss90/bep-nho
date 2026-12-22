extends "res://bang.gd"
## Khách đặt tiệc (acc2 22/12/2026): mỗi ngày 1 đơn lớn 3-4 món, giao dần từng món, đủ món thì nhận thưởng lớn.
## Tiệc chưa xong KHÔNG mất khi sang ngày mới; xong rồi thì hôm sau mới có tiệc mới (lùi đồng hồ không ra tiệc sớm).
## main.gd: game có board, board_kinds, is_locked, kitchen_level, order_tier; nối delivered / finished.

signal delivered(cell: int)                          # món ở ô này đã giao -> main xoá món + lưu
signal finished(who: int, coins: int, energy: int, gems: int)

const Chains := preload("res://merge_chains.gd")
const Orders := preload("res://order_panel.gd")
const DIP := ["Tiệc sinh nhật", "Tiệc tân gia", "Họp mặt gia đình", "Tiệc cuối tuần", "Liên hoan xóm", "Tiệc mừng thọ", "Liên hoan lớp"]
const TRE_EM := [6, 8, 12, 14, 16, 22]   # khách là trẻ em
const LON_TUOI := [10, 11, 24]
const ENERGY := 25
const GEMS := 3
const MIN_LEVEL := 3

var day := 0           # ngày nhận tiệc hiện tại
var who := 6
var dip := 0
var items: Array = []  # [kind, tier, đã giao 0/1]
var paid := false
var count := 0         # tổng số tiệc đã xong (album dùng)
var _game: Node
var _rng := RandomNumberGenerator.new()


func setup(game: Node) -> void:
    _game = game
    _rng.randomize()
    make("Khách đặt tiệc", Color("#f0a040"))


func unlocked() -> bool:
    return int(_game.kitchen_level) >= MIN_LEVEL


## Tạo tiệc mới khi tới ngày. Gọi trước khi xem / đếm.
func roll(now := day_now()) -> void:
    if not unlocked() or (not items.is_empty() and not paid) or now <= day:
        return
    day = now
    paid = false
    who = _rng.randi_range(Orders.FIRST_ACTIVE, 24)   # khách là người
    var hop := dip_cho(who)
    dip = int(hop[_rng.randi() % hop.size()])
    var kinds := Chains.unlocked_kinds(int(_game.kitchen_level))
    kinds.shuffle()
    items = []
    var hi := clampi(int(_game.order_tier), 2, 6)
    for i in mini(3 if int(_game.kitchen_level) < 8 else 4, kinds.size()):
        items.append([int(kinds[i]), _rng.randi_range(maxi(2, hi - 1), hi), 0])


## Dịp hợp tuổi: trẻ em sinh nhật / liên hoan lớp; chỉ người lớn tuổi mới mừng thọ.
static func dip_cho(w: int) -> Array:
    if w in TRE_EM:
        return [0, 6]
    return [0, 2, 4, 5] if w in LON_TUOI else [0, 1, 2, 3, 4]


func reward() -> int:
    var t := 0
    for it in items:
        t += Chains.order_reward(int(it[0]), int(it[1]))
    return int(t * 1.5)


func find_cell(i: int) -> int:
    for c in _game.board.size():
        if int(_game.board[c]) == int(items[i][1]) and int(_game.board_kinds[c]) == int(items[i][0]) and not _game.is_locked(c):
            return c
    return -1


## Có món đang nằm trên bàn giao được ngay.
func has_ready() -> bool:
    if paid:
        return false
    for i in items.size():
        if int(items[i][2]) == 0 and find_cell(i) >= 0:
            return true
    return false


func deliver(i: int) -> bool:
    if paid or i < 0 or i >= items.size() or int(items[i][2]) == 1:
        return false
    var c := find_cell(i)
    if c < 0:
        return false
    items[i][2] = 1   # đánh dấu trước: bấm dồn không giao 2 lần
    var all := items.all(func(it: Array) -> bool: return int(it[2]) == 1)
    if all:
        paid = true
        count += 1
    delivered.emit(c)
    if all:
        finished.emit(who, reward(), ENERGY, GEMS)
    refresh()
    return true


func get_state() -> Dictionary:
    return {"day": day, "who": who, "dip": dip, "items": items.duplicate(true), "paid": paid, "count": count}


func set_state(v: Variant) -> void:
    if not (v is Dictionary):
        return
    var s: Dictionary = v
    count = clampi(to_int(s.get("count"), 0), 0, 99999)
    items = []
    paid = false
    day = to_int(s.get("day"), 0)
    if day < 0 or day > day_now() + 3650:
        day = 0
    who = clampi(to_int(s.get("who"), 6), Orders.FIRST_ACTIVE, 24)
    dip = clampi(to_int(s.get("dip"), 0), 0, DIP.size() - 1)
    var a: Variant = s.get("items")
    if a is Array and (a as Array).size() <= 4:
        for it in a:
            if not (it is Array) or (it as Array).size() != 3 or not Chains.valid(to_int(it[0], -1), to_int(it[1], 0)):
                items = []
                break
            items.append([to_int(it[0], 0), to_int(it[1], 1), 1 if to_int(it[2], 0) == 1 else 0])
    paid = bool(s.get("paid", false)) and not items.is_empty()
    if not paid and not items.is_empty() and items.all(func(it: Array) -> bool: return int(it[2]) == 1):
        paid = true
    refresh()


func open() -> void:
    roll()
    super.open()


func fill() -> void:
    if not unlocked():
        _sub.text = ""
        _list.add_child(label("Lên bếp cấp %d là có khách đặt tiệc mỗi ngày nha!" % MIN_LEVEL, 18, INK))
        return
    var ten := Vai.ten_khach(who, String(Orders.CUSTOMERS[who][0]))
    _sub.text = "Mỗi ngày một tiệc. Giao dần từng món, chưa xong thì mai làm tiếp."
    _list.add_child(picture(customer_tex(who), 0, 130))
    _list.add_child(label("%s của %s" % [DIP[dip], ten], 21, INK))
    if paid:
        _list.add_child(label("🎉 Tiệc xong rồi, ai cũng khen ngon!\nNgày mai có khách mới đặt tiệc.", 18, TEAL))
        return
    for i in items.size():
        var it: Array = items[i]
        var done := int(it[2]) == 1
        var c := card(DONE if done else CARD)
        var row: HBoxContainer = c[1]
        row.add_child(picture(Chains.icon(int(it[0]), int(it[1])), 54, 54))
        row.add_child(label("%s\ncấp %d" % [Chains.name_of(int(it[0]), int(it[1])), int(it[1])], 16, INK, HORIZONTAL_ALIGNMENT_LEFT))
        var ready := not done and find_cell(i) >= 0
        var b := button("Đã giao" if done else ("✓ Giao" if ready else "Chưa có"), 15, GREEN if ready else OFF, Color.WHITE if ready else SOFT)
        b.custom_minimum_size = Vector2(88, 48)
        b.disabled = not ready
        b.pressed.connect(deliver.bind(i))
        row.add_child(b)
        _list.add_child(c[0])
    _list.add_child(label("Thưởng khi đủ món:  %d xu  ·  ⚡%d  ·  💎%d" % [reward(), ENERGY, GEMS], 17, Color("#c2571a")))
