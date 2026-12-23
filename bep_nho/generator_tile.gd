extends Node
## Máy tạo nguyên liệu NẰM TRÊN BÀN (acc3 viết, file riêng).
##
## Mỗi máy chiếm 1 ô của bàn 7x7. Chạm máy -> nhả 1 món cấp 1 (đôi khi cấp 2) của chuỗi máy đó ra Ô TRỐNG GẦN NHẤT,
## tốn 1 năng lượng. 22/12 chủ: máy KHÔNG GIỚI HẠN lượt, không nghỉ hồi (UNLIMITED = true; false = luật cũ 8 lượt / 90 giây).
## Giữa 2 lần chạm có hồi chiêu ngắn 0.25 giây để không bấm đúp nhầm. Thời gian tính theo giờ hệ thống nên tắt
## game vẫn hồi. Máy mới mở theo cấp bếp (dùng merge_chains.gd).
##
## Ô có máy được đánh dấu GENERATOR_MARK (-1) trong board để main.gd không đặt/ghép/kéo món vào đó.
## Gắn: xem README_GENERATOR_TILE.md.

signal produced(cell: int, slot: int, kind: int, tier: int)

const Chains = preload("res://merge_chains.gd")
const GENERATOR_MARK := -1
const TAP_COOLDOWN := 0.12   # 23/12: 0.25 nuốt mất cú chạm khi bấm nhanh
const UNLIMITED := true
const DEFAULT_CHARGES := 8
const DEFAULT_RECHARGE := 90.0
const TIER2_CHANCE := 0.12
## Vị trí máy mặc định (ô 0..48 trên bàn 7x7) và chuỗi máy tạo ra, mở theo cấp bếp.
const DEFAULT_LAYOUT := [
    {"cell": 0, "kinds": [0, 1], "unlock": 1},     # góc trên trái: Rau củ + Lò bánh mì
    {"cell": 6, "kinds": [2], "unlock": 1},        # góc trên phải: Trứng
    {"cell": 42, "kinds": [3], "unlock": 2},       # góc dưới trái: Cà chua
    {"cell": 48, "kinds": [4], "unlock": 3},       # góc dưới phải: Sữa & phô mai
    {"cell": 24, "kinds": [5, 6], "unlock": 4},    # giữa bàn: Bánh ngọt + Món đặc biệt
    {"cell": 3, "kinds": [7, 8], "unlock": 7},     # giữa hàng trên: Cơm tấm + Bún & hải sản (cấp 10)
    {"cell": 45, "kinds": [9, 10], "unlock": 13},  # giữa hàng dưới: Chè & trà sữa + Bánh quê (cấp 16)
]

var columns := 7
var rows := 7
var _gens: Array = []      # {"cell", "kinds", "charges", "max", "recharge", "refill_at" (unix, 0 = không chờ)}
var _last_tap := 0.0
var recharge_mult := 1.0   # >1 = máy nạp lượt nhanh hơn (chỉ dùng khi UNLIMITED = false)
var kitchen_level := 999   # máy 2 chuỗi chỉ nhả chuỗi đã mở ở cấp bếp này (ensure_layout đặt)
var nhan_doi: Button = null   # nút x2 / x4 (main.gd đặt), null = luôn x1
var tier2_bonus := 0.0     # cộng thêm cơ hội ra món cấp 2 (lợi ích khu đã xây, main.gd đặt)
var _rng := RandomNumberGenerator.new()

func _init() -> void:
    _rng.randomize()

func setup(cols: int, row_count: int) -> void:
    columns = cols
    rows = row_count

## Thêm máy (bỏ qua nếu ô đã có máy). kinds: các chuỗi máy nhả ra (chọn ngẫu nhiên mỗi lần).
func add_generator(cell: int, kinds: Array, max_charges := DEFAULT_CHARGES, recharge := DEFAULT_RECHARGE) -> void:
    if is_generator(cell) or cell < 0 or cell >= columns * rows or kinds.is_empty():
        return
    _gens.append({"cell": cell, "kinds": kinds.duplicate(), "charges": max_charges, "max": max_charges,
            "recharge": recharge, "refill_at": 0})

## Đặt các máy mặc định đã mở ở cấp bếp này. Gọi lúc mới chơi và mỗi khi lên cấp bếp (máy đã có thì giữ nguyên).
## Trả về danh sách ô vừa đặt máy mới (main.gd cần dọn món đang nằm ở đó trước: xem relocate_items_from).
## board (tuỳ chọn): nếu ô của máy mới đang có món mà bàn không còn ô trống thì CHỜ, chưa đặt máy
## (acc3 21/12, soát lỗi 2 #2: trước đây món ở ô đó bị xoá). Gọi lại sau khi bàn có chỗ.
func ensure_layout(level: int, board: Array = []) -> Array:
    kitchen_level = level
    var added := []
    for g in DEFAULT_LAYOUT:
        if level >= int(g["unlock"]) and not is_generator(int(g["cell"])):
            var c := int(g["cell"])
            if not board.is_empty() and c < board.size() and int(board[c]) > 0 and nearest_empty(board, c) < 0:
                continue
            add_generator(int(g["cell"]), g["kinds"])
            added.append(int(g["cell"]))
    return added

func is_generator(cell: int) -> bool:
    return _find(cell) >= 0

func generator_cells() -> Array:
    var out := []
    for g in _gens:
        out.append(int(g["cell"]))
    return out

## Ghi dấu -1 vào board ở ô có máy (gọi sau khi nạp save / sau ensure_layout).
func mark_board(board: Array) -> void:
    for g in _gens:
        var c := int(g["cell"])
        if c >= 0 and c < board.size():
            board[c] = GENERATOR_MARK

## Bản sao board để LƯU / GỬI MÁY CHỦ: ô máy thành 0 (server và _apply_game_state chỉ nhận 0..7).
func board_for_save(board: Array) -> Array:
    var copy := board.duplicate()
    for g in _gens:
        var c := int(g["cell"])
        if c >= 0 and c < copy.size():
            copy[c] = 0
    return copy

## Nếu ô sắp đặt máy đang có món: chuyển món sang ô trống gần nhất. Trả false nếu bàn đầy (món bị bỏ).
func relocate_items_from(cell: int, board: Array, kinds: Array) -> bool:
    if cell < 0 or cell >= board.size() or int(board[cell]) <= 0:
        return true
    var dest := nearest_empty(board, cell)
    if dest < 0:
        board[cell] = 0
        kinds[cell] = -1
        return false
    board[dest] = board[cell]
    kinds[dest] = kinds[cell]
    board[cell] = 0
    kinds[cell] = -1
    return true

## Ô trống (board == 0) gần ô from nhất, theo khoảng cách ô (đường chéo tính 1), hoà thì ưu tiên ô trên/trái.
func nearest_empty(board: Array, from: int) -> int:
    var fx := from % columns
    var fy := from / columns
    var best := -1
    var best_d := 1 << 30
    for i in board.size():
        if int(board[i]) != 0:
            continue
        var d := maxi(absi(i % columns - fx), absi(i / columns - fy)) * 100 + absi(i % columns - fx) + absi(i / columns - fy)
        if d < best_d:
            best_d = d
            best = i
    return best

## Chạm máy. Trả {"ok": bool, "reason": String, "slot", "kind", "tier", "energy_cost"}.
## KHÔNG tự sửa board/năng lượng: main.gd làm khi ok (xem README) để giữ một chỗ ghi tiến trình.
func tap(cell: int, board: Array, energy: int) -> Dictionary:
    var gi := _find(cell)
    if gi < 0:
        return {"ok": false, "reason": "Không phải máy."}
    _update_refill(gi)
    var g: Dictionary = _gens[gi]
    if int(g["charges"]) <= 0:
        return {"ok": false, "reason": "Máy đang nghỉ, còn %s." % _fmt_time(seconds_left(cell))}
    if energy <= 0:
        return {"ok": false, "reason": preload("res://vai.gd").t("Hết năng lượng rồi, chờ hồi hoặc bấm CHỒNG để bóc lột nhé!")}
    var slot := nearest_empty(board, cell)
    if slot < 0:
        return {"ok": false, "reason": "Bàn đầy, hãy ghép, giao hoặc bán bớt món."}
    var now := Time.get_ticks_msec() / 1000.0
    if now - _last_tap < TAP_COOLDOWN:
        return {"ok": false, "reason": ""}   # bấm đúp quá nhanh: lặng lẽ bỏ qua
    _last_tap = now
    var kinds: Array = open_kinds(g["kinds"])
    var kind := int(kinds[_rng.randi_range(0, kinds.size() - 1)])
    var tier := 2 if _rng.randf() < TIER2_CHANCE + tier2_bonus else 1
    var muc: int = nhan_doi.muc_cho(kind, tier, energy) if nhan_doi != null else 0
    var bu: Dictionary = nhan_doi.bu(tier, muc) if muc > 0 else {}
    tier += muc
    if not UNLIMITED:
        g["charges"] = int(g["charges"]) - 1
    if int(g["charges"]) <= 0:
        g["refill_at"] = int(Time.get_unix_time_from_system()) + int(float(g["recharge"]) / maxf(1.0, recharge_mult))
    produced.emit(cell, slot, kind, tier)
    return {"ok": true, "reason": "Máy nhả %s." % Chains.name_of(kind, tier), "slot": slot, "kind": kind, "tier": tier, "energy_cost": 1 << muc, "bu": bu}

## Các chuỗi trong ks đã mở ở cấp bếp hiện tại (không có chuỗi nào thì trả nguyên ks để máy không kẹt).
func open_kinds(ks: Array) -> Array:
    var on := Chains.unlocked_kinds(kitchen_level)
    var out := ks.filter(func(k: Variant) -> bool: return int(k) in on)
    return out if not out.is_empty() else ks

func charges(cell: int) -> int:
    var gi := _find(cell)
    if gi < 0:
        return 0
    _update_refill(gi)
    return int(_gens[gi]["charges"])

## Các chuỗi (kind) máy ở ô này nhả ra; [] nếu không phải máy. (acc3: hint_fx dùng để chỉ máy ra món khách cần)
func kinds_at(cell: int) -> Array:
    var gi := _find(cell)
    return (open_kinds(_gens[gi]["kinds"]) as Array).duplicate() if gi >= 0 else []

func seconds_left(cell: int) -> int:
    var gi := _find(cell)
    if gi >= 0:
        _update_refill(gi)
    if gi < 0 or int(_gens[gi]["refill_at"]) <= 0:
        return 0
    return maxi(0, int(_gens[gi]["refill_at"]) - int(Time.get_unix_time_from_system()))

## Vẽ ô máy (gọi trong _refresh thay cho cách vẽ ô món): hình chuỗi đầu tiên + "⚙ còn/tối đa" hoặc thời gian chờ.
func decorate(button: Button, cell: int) -> void:
    var gi := _find(cell)
    if gi < 0:
        return
    _update_refill(gi)
    var g: Dictionary = _gens[gi]
    var kinds: Array = g["kinds"]
    var k := int(kinds[0])
    # ảnh máy 3D dựng Blender (assets/machines/<số chuỗi>.png, đủ 0..10); chuỗi mới chưa có ảnh thì dùng icon món
    var mpath := "res://assets/machines/%d.png" % k
    var has_art := ResourceLoader.exists(mpath)
    button.icon = load(mpath) if has_art else Chains.icon(k, 1)
    button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP   # hình trên, số lượt / giờ chờ dưới
    button.add_theme_constant_override("icon_max_width", int(maxf(24.0, button.size.x * (0.78 if has_art else 0.55))))
    button.add_theme_font_size_override("font_size", 11 if has_art else 13)
    var left := int(g["charges"])
    var info := ("⚡%d" % (1 << (nhan_doi.muc_dung() if nhan_doi != null else 0)) if UNLIMITED else "⚡1 · %d" % left) if left > 0 else ("⏳" + _fmt_time(seconds_left(cell)))
    if has_art:
        # máy to kín ô; năng lượng + lượt còn lại = nhãn nhỏ đè ở đáy ô
        button.text = ""
        button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
        button.add_theme_constant_override("icon_max_width", int(maxf(24.0, button.size.x * 0.92)))
        var badge := button.get_node_or_null("Badge") as Label
        if badge == null:
            badge = Label.new()
            badge.name = "Badge"
            badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
            badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            badge.add_theme_font_size_override("font_size", 11)
            var bs := StyleBoxFlat.new()
            bs.set_corner_radius_all(8)
            bs.content_margin_left = 4
            bs.content_margin_right = 4
            badge.add_theme_stylebox_override("normal", bs)
            button.add_child(badge)
        (badge.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color("#2f8a3a") if left > 0 else Color("#7d7a74")
        badge.add_theme_color_override("font_color", Color.WHITE)
        badge.text = info
        badge.reset_size()
        badge.position = Vector2((button.size.x - badge.size.x) * 0.5, button.size.y - badge.size.y - 1)
    else:
        button.text = info
    var names := []
    for kk in kinds:
        names.append(Chains.chain_name(int(kk)))
    button.tooltip_text = "Máy %s · chạm để tạo (1 năng lượng)" % ", ".join(names)
    if not UNLIMITED:
        button.tooltip_text += " · còn %d/%d lượt" % [left, int(g["max"])]
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff4dc") if left > 0 else Color("#d9d2c6")
    sb.set_corner_radius_all(12)
    sb.border_color = Chains.chain_color(k)
    sb.set_border_width_all(3 if left > 0 else 1)
    button.add_theme_stylebox_override("normal", sb)
    button.add_theme_stylebox_override("hover", sb)
    button.add_theme_color_override("font_color", Color("#7a4a12") if left > 0 else Color("#7d7a74"))

## Có máy nào vừa hồi xong kể từ lần gọi trước (main.gd gọi trong _process mỗi giây để vẽ lại).
func tick() -> bool:
    var changed := false
    for gi in _gens.size():
        if _update_refill(gi):
            changed = true
    return changed

func get_state() -> Array:
    var out := []
    for g in _gens:
        out.append({"cell": int(g["cell"]), "kinds": (g["kinds"] as Array).duplicate(), "charges": int(g["charges"]),
                "max": int(g["max"]), "recharge": float(g["recharge"]), "refill_at": int(g["refill_at"])})
    return out

## Nạp lại; dữ liệu sai thì bỏ qua (giữ máy hiện có).
func set_state(state: Variant) -> void:
    if not (state is Array):
        return
    var ok := []
    var seen := {}
    for g in state:
        if not (g is Dictionary):
            return
        var cell := int(g.get("cell", -1))
        var kinds: Variant = g.get("kinds", [])
        if cell < 0 or cell >= columns * rows or seen.has(cell) or not (kinds is Array) or kinds.is_empty():
            return
        var clean := []
        for k in kinds:
            clean.append(clampi(int(k), 0, Chains.chain_count() - 1))
        var mx := clampi(int(g.get("max", DEFAULT_CHARGES)), 1, 99)
        ok.append({"cell": cell, "kinds": clean, "charges": clampi(int(g.get("charges", mx)), 0, mx), "max": mx,
                "recharge": clampf(float(g.get("recharge", DEFAULT_RECHARGE)), 5.0, 3600.0), "refill_at": maxi(0, int(g.get("refill_at", 0)))})
        seen[cell] = true
    _gens = ok

func _find(cell: int) -> int:
    for i in _gens.size():
        if int(_gens[i]["cell"]) == cell:
            return i
    return -1

## Đầy lại máy nếu đã tới giờ. Trả true nếu vừa đầy.
func _update_refill(gi: int) -> bool:
    var g: Dictionary = _gens[gi]
    if UNLIMITED:   # bản lưu cũ đang nghỉ -> chạy lại ngay
        var was_resting := int(g["charges"]) <= 0
        g["charges"] = int(g["max"])
        g["refill_at"] = 0
        return was_resting
    var at := int(g["refill_at"])
    var now := int(Time.get_unix_time_from_system())
    # acc3 21/12 (Codex soát lỗi #4): đồng hồ máy bị chỉnh LÙI -> giờ chờ không được dài hơn 1 chu kỳ nghỉ.
    if at > 0 and at - now > int(g["recharge"]):
        at = now + int(g["recharge"])
        g["refill_at"] = at
    if at > 0 and now >= at:
        g["charges"] = int(g["max"])
        g["refill_at"] = 0
        return true
    return false

static func _fmt_time(sec: int) -> String:
    return "%d:%02d" % [sec / 60, sec % 60]
