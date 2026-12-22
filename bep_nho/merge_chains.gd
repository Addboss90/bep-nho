extends RefCounted
## Chuỗi ghép theo nhóm của Bếp Nhỏ (acc3 viết, file riêng). Tên/hình tự đặt, không lấy của game nào khác.
##
## 7 chuỗi đầu khớp đúng 7 "loại" (board_kinds 0..6) mà main.gd đang dùng; mỗi chuỗi 7 cấp (board 1..7).
## Ghép 2 món CÙNG chuỗi CÙNG cấp -> món cấp kế tiếp của chuỗi đó (next_item). Cấp 7 là món cuối, không ghép nữa.
##
## Dùng (hàm tĩnh, không cần tạo đối tượng):
##   const Chains = preload("res://merge_chains.gd")
##   Chains.name_of(kind, tier)        -> "Bánh mì que"
##   Chains.icon(kind, tier)           -> Texture2D (hình assets/chains/<id>_<cấp>.svg; thiếu thì dùng hình cũ của loại)
##   Chains.next_item(kind, tier)      -> {"kind": k, "tier": t+1}  hoặc {} nếu đã tối đa
##   Chains.sell_value(kind, tier)     -> xu khi bán vào thùng (trash_sell.gd)
##   Chains.order_reward(kind, tier)   -> xu khi giao đơn
##   Chains.pick_order(rng, unlocked_kinds, min_tier, max_tier) -> {"kind","tier"} cho khách đặt
##   Chains.high_tier_items(min_tier, unlocked_kinds)           -> danh sách món cấp cao để làm đơn
##   Chains.unlocked_kinds(kitchen_level) -> các chuỗi đã mở theo cấp bếp

const MAX_TIER := 7

## id (tên file hình), tên chuỗi, màu nhấn, 7 món từ cấp 1 -> 7, cấp bếp mở chuỗi.
const CHAINS := [
    {"id": "rau", "name": "Rau củ", "color": Color("#e8893a"), "unlock": 1,
        "items": ["Hạt giống", "Mầm non", "Cà rốt", "Bó cà rốt", "Cà rốt thái", "Súp cà rốt", "Nồi súp rau củ"]},
    {"id": "banhmi", "name": "Lò bánh mì", "color": Color("#d9a557"), "unlock": 1,
        "items": ["Bột mì", "Bột nhào", "Ổ bánh nhỏ", "Bánh mì que", "Bánh mì kẹp", "Bánh mì đầy đủ", "Mâm bánh mì"]},
    {"id": "trung", "name": "Trứng", "color": Color("#f4d35e"), "unlock": 1,
        "items": ["Quả trứng", "Trứng ốp", "Trứng cuộn", "Cơm trứng", "Bánh flan", "Trứng hấp thịt", "Mâm trứng vàng"]},
    {"id": "cachua", "name": "Cà chua", "color": Color("#e0533d"), "unlock": 2,
        "items": ["Cà chua bi", "Cà chua", "Sốt cà chua", "Mì sốt cà", "Canh chua", "Lẩu cà chua", "Nồi lẩu lớn"]},
    {"id": "sua", "name": "Sữa & phô mai", "color": Color("#f2e3a0"), "unlock": 3,
        "items": ["Ly sữa", "Bơ", "Phô mai lát", "Bánh phô mai nhỏ", "Bánh mì phô mai", "Pizza", "Pizza khổng lồ"]},
    {"id": "ngot", "name": "Bánh ngọt", "color": Color("#f29bb2"), "unlock": 4,
        "items": ["Đường", "Viên kẹo", "Bánh quy", "Bánh su", "Bánh bông lan", "Bánh kem", "Tháp bánh kem"]},
    {"id": "dacbiet", "name": "Món đặc biệt", "color": Color("#7fc8a9"), "unlock": 5,
        "items": ["Lá thơm", "Gia vị", "Nước dùng", "Bát phở", "Phở đặc biệt", "Mâm cỗ", "Tiệc Bếp Nhỏ"]},
    # 0.9.0 (acc2 22/12): món Việt. Thêm chuỗi thì thêm CUỐI mảng (bản lưu giữ số thứ tự) và nâng MAX_KIND ở server.py TRƯỚC khi phát.
    {"id": "comtam", "name": "Cơm tấm", "color": Color("#e0b04a"), "unlock": 7,
        "items": ["Bông lúa", "Gạo tấm", "Cơm trắng", "Cơm tấm bì", "Cơm tấm sườn", "Cơm tấm đặc biệt", "Mâm cơm tấm"]},
    {"id": "bun", "name": "Bún & hải sản", "color": Color("#f08a5d"), "unlock": 10,
        "items": ["Con tép", "Con tôm", "Cua biển", "Chả cá", "Bún riêu", "Bún hải sản", "Lẩu hải sản"]},
    {"id": "che", "name": "Chè & trà sữa", "color": Color("#b98ad6"), "unlock": 13,
        "items": ["Lá trà", "Ly trà", "Trà sữa", "Trà sữa trân châu", "Chè đậu", "Chè ba màu", "Mâm chè"]},
    {"id": "banhque", "name": "Bánh quê", "color": Color("#8cbf5a"), "unlock": 16,
        "items": ["Bột gạo", "Lá chuối", "Bánh ít", "Bánh bèo", "Bánh cuốn", "Bánh xèo", "Mâm bánh quê"]},
]

## Hình cũ của từng loại (main.gd FOOD_ICONS) — dùng khi chưa có hình riêng từng cấp.
const FALLBACK_ICONS := [
    "res://assets/ingredients/carrot.svg", "res://assets/ingredients/bread.svg", "res://assets/ingredients/egg.svg",
    "res://assets/ingredients/tomato.svg", "res://assets/ingredients/cheese.svg", "res://assets/ingredients/cake.svg",
    "res://assets/ingredients/meal.svg",
]

static var _icon_cache := {}

static func chain_count() -> int:
    return CHAINS.size()

static func valid(kind: int, tier: int) -> bool:
    return kind >= 0 and kind < CHAINS.size() and tier >= 1 and tier <= MAX_TIER

static func chain_name(kind: int) -> String:
    return CHAINS[kind]["name"] if kind >= 0 and kind < CHAINS.size() else "?"

static func chain_color(kind: int) -> Color:
    return CHAINS[kind]["color"] if kind >= 0 and kind < CHAINS.size() else Color.WHITE

static func name_of(kind: int, tier: int) -> String:
    if not valid(kind, tier):
        return "?"
    return CHAINS[kind]["items"][tier - 1]

static func icon_path(kind: int, tier: int) -> String:
    if not valid(kind, tier):
        return ""
    return "res://assets/chains/%s_%d.svg" % [CHAINS[kind]["id"], tier]

## Hình món; có cache. Không có hình riêng của cấp thì lấy hình cũ của loại.
static func icon(kind: int, tier: int) -> Texture2D:
    var key := "%d_%d" % [kind, tier]
    if _icon_cache.has(key):
        return _icon_cache[key]
    var tex: Texture2D = null
    var path := icon_path(kind, tier)
    if path != "" and ResourceLoader.exists(path.replace(".svg", ".png")):
        path = path.replace(".svg", ".png")   # hình vẽ mới (ve_tranh) ưu tiên hơn svg cũ
    if path != "" and ResourceLoader.exists(path):
        tex = load(path) as Texture2D
    if tex == null and kind >= 0 and kind < FALLBACK_ICONS.size() and ResourceLoader.exists(FALLBACK_ICONS[kind]):
        tex = load(FALLBACK_ICONS[kind]) as Texture2D
    _icon_cache[key] = tex
    return tex

static func can_merge(kind_a: int, tier_a: int, kind_b: int, tier_b: int) -> bool:
    return valid(kind_a, tier_a) and kind_a == kind_b and tier_a == tier_b and tier_a < MAX_TIER

static func next_item(kind: int, tier: int) -> Dictionary:
    if not valid(kind, tier) or tier >= MAX_TIER:
        return {}
    return {"kind": kind, "tier": tier + 1}

## Giá trị gốc của món = số món cấp 1 cần để làm ra nó (2^(cấp-1)).
static func base_value(tier: int) -> int:
    return 1 << clampi(tier - 1, 0, MAX_TIER - 1)

## Bán vào thùng: rẻ (khuyến khích giao đơn hơn) — cấp 1: 1 xu, cấp 7: 64 xu.
static func sell_value(kind: int, tier: int) -> int:
    if not valid(kind, tier):
        return 0
    return maxi(1, base_value(tier))

## Giao đơn: gấp ~3 lần bán + thưởng cố định (cùng công thức order_panel: 6 + 6×cấp ở cấp thấp).
static func order_reward(kind: int, tier: int) -> int:
    if not valid(kind, tier):
        return 0
    return 6 + 6 * tier + base_value(tier) * 2

## Chuỗi đã mở ở cấp bếp này (luôn có ít nhất chuỗi 0..2).
static func unlocked_kinds(kitchen_level: int) -> Array:
    var out := []
    for k in CHAINS.size():
        if kitchen_level >= int(CHAINS[k]["unlock"]):
            out.append(k)
    return out

## Chuỗi mới mở đúng ở cấp này (để chest_reward / level_map báo "Mở khoá ...").
static func kinds_unlocked_at(kitchen_level: int) -> Array:
    var out := []
    for k in CHAINS.size():
        if int(CHAINS[k]["unlock"]) == kitchen_level:
            out.append(k)
    return out

## Món cấp cao (min_tier..7) trong các chuỗi đã mở, sắp theo cấp giảm dần.
static func high_tier_items(min_tier: int, kinds: Array = []) -> Array:
    var use := kinds if not kinds.is_empty() else range(CHAINS.size())
    var out := []
    for t in range(MAX_TIER, clampi(min_tier, 1, MAX_TIER) - 1, -1):
        for k in use:
            out.append({"kind": int(k), "tier": t, "name": name_of(int(k), t)})
    return out

## Chọn món cho khách: chuỗi ngẫu nhiên trong kinds, cấp ngẫu nhiên min..max (nghiêng về cấp thấp).
static func pick_order(rng: RandomNumberGenerator, kinds: Array, min_tier: int, max_tier: int) -> Dictionary:
    var use := kinds if not kinds.is_empty() else [0]
    var lo := clampi(min_tier, 1, MAX_TIER)
    var hi := clampi(max_tier, lo, MAX_TIER)
    var a := rng.randi_range(lo, hi)
    var b := rng.randi_range(lo, hi)
    return {"kind": int(use[rng.randi_range(0, use.size() - 1)]), "tier": mini(a, b)}
