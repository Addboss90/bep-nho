extends Control
## BẢN GẮN ĐẦY ĐỦ (acc3, 21/12/2026) — main.gd của Codex (bản 09:05) + gắn mọi module theo các README:
## merge_chains, generator_tile, order_panel, trash_sell, chest_reward, level_map, hint_fx, sfx, shop_panel, drag_fx, tutorial.
## KHÔNG thay main.gd của Codex: Codex so sánh rồi chép phần cần (hoặc dùng nguyên file này làm main.gd).
## Khác bản cũ: bỏ nút "TẠO NGUYÊN LIỆU" (máy nằm trên bàn), bỏ order_card (thay bằng 3 khách), năng lượng được
## vượt 30 khi nhận quà (hồi tự nhiên vẫn chỉ tới 30), lên cấp bếp mở rương thay cho "+20 xu".

const Chains = preload("res://merge_chains.gd")
const COLUMNS := 7
const ROWS := 7
const CELL_COUNT := COLUMNS * ROWS
const SAVE_PATH := "user://bep_nho_save.json"
const MAX_ENERGY := 30
const ENERGY_CAP := 9999
const ENERGY_REGEN_SECONDS := 30.0
const ORDERS_PER_LEVEL := 4
const LOI_DONG_BO := "Chưa đồng bộ được với máy chủ; tiến trình vẫn lưu trên máy."
const Nut3D := preload("res://nut3d.gd")   # nút có hình 3D
const CURRENT_VERSION_CODE := 48
const COIN_CAP := 2_000_000_000
const CLIENT_ID_PATH := "user://bep_nho_client_id.txt"
const FOOD_NAMES := ["Rau củ", "Bánh mì", "Trứng", "Cà chua", "Sữa & phô mai", "Bánh ngọt", "Món đặc biệt", "Cơm tấm", "Bún & hải sản", "Chè & trà sữa", "Bánh quê"]
const TILE_COLORS := [Color("#35505a"), Color("#467377"), Color("#4b7893"), Color("#76659c"), Color("#b57a42"), Color("#d39c39"), Color("#d76657")]

var board: Array[int] = []
var board_kinds: Array[int] = []
var energy := 30
var coins := 0
var served := 0
var kitchen_level := 1
var orders_on_level := 0
var order_tier := 3
var energy_progress := 0.0
var _o_cu: Array = []             # trạng thái đã vẽ của từng ô (_refresh)
var _o_sang: StyleBoxFlat = null  # 2 nền ô caro dùng chung
var _o_toi: StyleBoxFlat = null
var last_energy_time := 0
var selected := -1
var rng := RandomNumberGenerator.new()
var cells: Array[Button] = []
var energy_label: Label
var coin_label: Label
var hu: CanvasLayer           # hiệu ứng giao / ghép món (hieu_ung.gd)
var status_label: Label
var serve_button: Button
var update_button: Button
var gift_button: Button
var fx: CanvasLayer
var network_service: Node
var gens: Node
var orders: PanelContainer
const ViecKe := preload("res://viec_ke.gd")
var nhan_doi: Button           # nút máy x1 / x2 / x4 (nhan_doi.gd)
var trash: PanelContainer
var chest: CanvasLayer
var level_bar: PanelContainer
var hint: Node
var sfx: Node
var music: Node
var music_button: Button
var shop: Node
var tut: CanvasLayer
var energy_pop: CanvasLayer
var board_grid: GridContainer
var client_id := ""
var update_apk_url := ""
var update_version_name := ""
## 22/12 sửa lỗi cập nhật: bấm Cập nhật luôn hỏi lại máy chủ trước khi tải (mã kiểm tra cũ -> "file lỗi"),
## mở lại game thì tự kiểm tra lại, tải sai mã thì tự hỏi lại + tải lại 1 lần.
var _update_then_download := false
var _update_sha_retry := 0
var _last_update_check := 0
var updater: CanvasLayer
var town: CanvasLayer
var home_button: Button
## Thùng / ô kính che bàn (kiểu game gốc, acc2 21/12): 0 mở, 1 ô kính (thấy món, ghép món giống hệt vào để mở),
## 2 thùng thường (thành ô kính khi ô bên cạnh mở), >=3 thùng có số = mở khi bếp đạt cấp đó.
var fog: Array[int] = []
var intro: CanvasLayer
var rest_reminder: CanvasLayer
var bottom_filled := false
var board_decor: Control
var _decor_pos := Vector2(-1, -1)
## Đống quà chờ (món từ phần thưởng lên cấp) + kho 12 ô (acc2 21/12, kiểu game gốc). Mỗi phần tử [kind, tier].
var reward_stack: Array = []
var storage: Array = []
var stack_button: Button
var storage_button: Button
var storage_ui: CanvasLayer
const STORAGE_SLOTS := 12
const STACK_HINT_PATH := "user://bep_nho_stack_hint_done"
const RECIPE_HINT_PATH := "user://bep_nho_recipe_hint_done"
var wheel: CanvasLayer
var settings: CanvasLayer
var dish_info: CanvasLayer   # chạm khách -> món cần nguyên liệu gì
var area_map: CanvasLayer    # bản đồ các khu
var book: CanvasLayer        # sổ món
var weekly: CanvasLayer      # thử thách tuần (weekly_quest.gd, có file mới bật)
var guests: CanvasLayer      # khách quen: chuyện + quà lưu niệm
var party: CanvasLayer       # đơn đặt tiệc mỗi ngày
var event: CanvasLayer       # sự kiện lễ (su_kien.gd)
var hop_com: CanvasLayer     # hộp cơm để dành khi đi vắng (hop_com.gd)
var decor: CanvasLayer       # trang trí sân quán
var album: CanvasLayer       # album gia đình
var inside: CanvasLayer      # bên trong công trình đã xây xong
var canh: CanvasLayer        # hoạt ảnh chuyển khu
var party_button: Button
var found: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]   # cấp món cao nhất từng có của mỗi chuỗi (sổ món)
const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const VERSION_NAME := "0.9.6"
var gems := 0
var spin_next := 0
var found_seen := -1   # số món trong sổ lúc xem lần cuối (chấm đỏ nút Sổ món)
var _back_ms := -10000
var info_label: Label
var _glass_confirm := -1
const GLASS_GEM_COST := 5
const BOX_TEX := preload("res://assets/box.svg")
var local_state_dirty := false
var _save_revision := 0
var _shop_applied_grants: Array[String] = []
var _pending_state := {}
var _tick_accum := 0.0

func _ready() -> void:
    get_tree().set_auto_accept_quit(false)
    get_tree().set_quit_on_go_back(false)   # Godot mặc định TỰ TẮT game khi vuốt mép / bấm Back, bỏ qua _notification bên dưới -> giống bị văng
    rng.randomize()
    intro = preload("res://intro_loading.gd").new()   # màn mở đầu + loading (che mọi thứ, layer 100)
    add_child(intro)
    rest_reminder = preload("res://rest_reminder.gd").new()   # bé Nhi Anh nhắc mẹ nghỉ (5 phút rảnh tay / 60 phút chơi)
    add_child(rest_reminder)
    gens = preload("res://generator_tile.gd").new()
    add_child(gens)
    gens.setup(COLUMNS, ROWS)
    _load_game()
    _apply_offline_energy()
    if fog.size() != CELL_COUNT:
        _fog_init()
    else:
        _fog_sanitize()
    _fill_bottom_rows()
    _build_ui()
    fx = preload("res://drag_fx.gd").new()
    add_child(fx)
    hu = preload("res://hieu_ung.gd").new()
    add_child(hu)
    hu.setup(self)
    sfx = preload("res://sfx.gd").new()
    add_child(sfx)
    add_child(preload("res://tiet_kiem.gd").new())   # 3-b
    music = preload("res://music.gd").new()
    add_child(music)
    updater = preload("res://updater.gd").new()
    add_child(updater)
    updater.stale.connect(_on_update_stale)
    music_button.text = "🎵" if music.enabled else "🔇"
    music_button.pressed.connect(_on_music_button_pressed)
    hint = preload("res://hint_fx.gd").new()
    add_child(hint)
    hint.setup(self)
    chest = preload("res://levelup_fx.gd").new()   # màn "Cấp độ mới" + "Phần thưởng" kiểu game gốc
    add_child(chest)
    chest.setup(Callable(self, "_food_texture_at"))
    chest.rewards_claimed.connect(_on_chest_claimed)
    storage_ui = preload("res://storage.gd").new()
    add_child(storage_ui)
    storage_ui.setup(self)
    _setup_network()
    _restore_module_state(_pending_state)
    var waiting_for_generator := _ensure_generators()
    _refresh()
    if waiting_for_generator:
        status_label.text = "Dọn 1 ô trống để đặt máy mới."
    energy_pop = preload("res://energy_popup.gd").new()
    add_child(energy_pop)
    energy_pop.gift_pressed.connect(func() -> void: shop.open())
    # Màn NHÀ HÀNG / xây dựng (town.gd, acc2 21/12): mở game là vào đây, NẤU ĂN để vào bàn ghép.
    town = preload("res://town.gd").new()
    add_child(town)
    town.setup(self)
    canh = preload("res://chuyen_canh.gd").new()
    add_child(canh)
    if _pending_state.has("build"):
        town.set_state(_pending_state.get("build"))
    town.cook_pressed.connect(_on_town_cook)
    town.shop_pressed.connect(func() -> void: shop.open())
    town.task_completed.connect(_on_town_task)
    town.update_pressed.connect(_on_update_button_pressed)
    town.opened.connect(func() -> void:
        if tut != null:
            tut.notify("home"))
    wheel = preload("res://spin_wheel.gd").new()
    add_child(wheel)
    wheel.setup(self)
    settings = preload("res://settings_panel.gd").new()
    add_child(settings)
    settings.setup(self, VERSION_NAME)
    book = preload("res://collection_book.gd").new()
    add_child(book)
    book.setup(self)
    area_map = preload("res://area_map.gd").new()
    add_child(area_map)
    area_map.setup(town)
    area_map.view_area.connect(town.look_at_area)
    town.book_pressed.connect(func() -> void:
        book.open()
        found_seen = -1
        _update_dots()
        _save_game())
    town.map_pressed.connect(area_map.open)
    if ResourceLoader.exists("res://weekly_quest.gd"):
        weekly = load("res://weekly_quest.gd").new()
        add_child(weekly)
        weekly.setup(self)
        if _pending_state.has("weekly"):
            weekly.set_state(_pending_state["weekly"])
        weekly.rewarded.connect(_on_weekly_reward)
        weekly.changed.connect(_on_weekly_changed)
        town.weekly_pressed.connect(weekly.open)
        town.show_weekly(weekly.has_claimable())
    _setup_090()
    dish_info = preload("res://dish_info.gd").new()
    add_child(dish_info)
    dish_info.setup(self)
    orders.dish_tapped.connect(dish_info.open)
    orders.story_tapped.connect(func() -> void: guests.open_story(_story_who))
    book.item_tapped.connect(dish_info.open.bind(""))
    town.wheel_pressed.connect(func() -> void: wheel.open())
    town.settings_pressed.connect(func() -> void: settings.open())
    town.open()
    tut = preload("res://tutorial.gd").new()
    add_child(tut)
    tut.start(_tut_targets())

# ------------------------------------------------------------------ 0.9.0: khách quen, đặt tiệc, trang trí, album, pet phụ việc

func _setup_090() -> void:
    guests = preload("res://khach_quen.gd").new()
    add_child(guests)
    guests.setup()
    party = preload("res://dat_tiec.gd").new()
    add_child(party)
    party.setup(self)
    decor = preload("res://trang_tri.gd").new()
    add_child(decor)
    decor.setup(self)
    town.attach_yard(decor.san, guests.gifts)
    event = preload("res://su_kien.gd").new()
    add_child(event)
    event.setup(self)
    decor.san.cay = event.cay
    album = preload("res://album.gd").new()
    add_child(album)
    album.setup(_album_stats)
    inside = preload("res://ben_trong.gd").new()
    add_child(inside)
    inside.setup(town)
    town.attach_marks(inside.bong)
    town.inside_pressed.connect(_go_inside)
    area_map.enter_area.connect(_go_inside)
    inside.leave_pressed.connect(_leave_inside)
    inside.changed.connect(_save_game)
    inside.rewarded.connect(_on_inside_reward)
    hop_com = preload("res://hop_com.gd").new()
    add_child(hop_com)
    hop_com.setup(self)
    hop_com.rewarded.connect(_on_hop_com)
    for it in _extra_modules():
        if _pending_state.has(it[0]):
            it[1].set_state(_pending_state[it[0]])
    party.roll()
    event.rewarded.connect(_on_event_reward)
    event.cooked.connect(_on_event_cooked)
    event.changed.connect(func() -> void:
        _update_dots()
        _save_game())
    event.roll()
    guests.unlocked.connect(_on_story)
    guests.read_changed.connect(func() -> void:
        _update_dots()
        _save_game())
    party.delivered.connect(_on_party_item)
    party.finished.connect(_on_party_done)
    decor.changed.connect(func() -> void:
        sfx.play("coin")
        _refresh()
        _save_game())
    decor.view_pressed.connect(town.look_at_yard)
    town.pets.helped.connect(_on_pet_help)
    town.extra_pressed.connect(_open_extra)
    _update_dots()

func _extra_modules() -> Array:
    return [["guests", guests], ["party", party], ["event", event], ["decor", decor], ["album", album], ["inside", inside], ["hopcom", hop_com]]

func _album_stats() -> Dictionary:
    return {"served": served, "area": town.area, "story": guests.total_stories(), "party": party.count, "decor": decor.total_owned()}

func _open_extra(id: String) -> void:
    match id:
        "khach":
            guests.open()
        "tiec":
            party.open()
            _save_game()   # tiệc vừa nhận phải được ghi lại
        "sukien":
            event.open()
        "trangtri":
            decor.open()
        "album":
            album.open()
            _save_game()
    _update_dots()

func _update_dots() -> void:
    if party == null or album == null:
        return
    var ready: bool = party.has_ready()
    var mon := 0
    for t in found:
        mon += int(t)
    if found_seen < 0:   # ván mới / bản lưu cũ / vừa xem sổ: chỉ báo món tìm ra từ giờ trở đi
        found_seen = mon
    town.set_dot("so", mon > found_seen)
    town.set_dot("khach", guests.has_new())
    town.set_dot("tiec", ready)
    if event != null:
        town.show_event(event.ten() if kitchen_level >= event.CAP_MO else "", event.has_ready())
    town.set_dot("album", album.has_new())
    party_button.visible = party.unlocked()
    party_button.text = "🎉✓" if ready else "🎉"

func _on_inside_reward(energy_add: int, coins_add: int) -> void:
    energy = mini(energy + maxi(0, energy_add), ENERGY_CAP)
    _add_coins(maxi(0, coins_add))
    sfx.play("coin")
    _refresh()
    _save_game()

func _on_event_reward(energy_add: int, coins_add: int, gems_add: int) -> void:
    energy = mini(energy + energy_add, ENERGY_CAP)
    _add_coins(coins_add)
    gems = clampi(gems + gems_add, 0, COIN_CAP)
    sfx.play("gift")
    decor.san.queue_redraw()
    _refresh()
    _save_game()

func _on_hop_com(energy_add: int, coins_add: int, mon: Array) -> void:
    energy = mini(energy + energy_add, ENERGY_CAP)
    _add_coins(coins_add)
    if mon.size() == 2:
        if reward_stack.size() < 64:
            reward_stack.append(mon)
        else:
            _add_coins(Chains.sell_value(int(mon[0]), int(mon[1])))
    sfx.play("gift")
    _refresh()
    _save_game()
    town.refresh()

func _on_event_cooked(ten: String) -> void:
    _ensure_generators()
    status_label.text = "Nấu xong %s! +%d ⭐" % [ten, event.SAO_MON]

func _on_story(who: int, stage: int) -> void:
    gems = clampi(gems + int(guests.GEMS[stage - 1]), 0, COIN_CAP)
    var t := "%s kể chuyện mới! 💎+%d" % [guests.name_of(who), int(guests.GEMS[stage - 1])]
    if stage == guests.NEED.size():
        t = "%s tặng quán quà lưu niệm! 💎+%d" % [guests.name_of(who), int(guests.GEMS[stage - 1])]
        decor.san.queue_redraw()
    sfx.play("gift")
    orders.story_note(t)
    _story_who = who

var _story_who := -1

func _on_party_item(cell: int) -> void:
    board[cell] = 0
    board_kinds[cell] = -1
    selected = -1
    sfx.play("coin")
    status_label.text = "Đã giao 1 món cho tiệc."
    _ensure_generators()
    _refresh()
    if not party.paid:
        _save_game()

func _on_party_done(who: int, coins_add: int, energy_add: int, gems_add: int) -> void:
    _add_coins(coins_add)
    _week("coin", coins_add)
    energy = mini(energy + energy_add, ENERGY_CAP)
    gems = clampi(gems + gems_add, 0, COIN_CAP)
    guests.served(who)
    sfx.play("applause")
    status_label.text = "Tiệc xong! +%d xu, +%d năng lượng, +%d kim cương." % [coins_add, energy_add, gems_add]
    _refresh()
    _save_game()

func _on_pet_help(what: String, amount: int) -> void:
    var nm: String = town.pets.pet_name(town.pets.selected)
    var msg := ""
    if what == "coin" or reward_stack.size() >= 64:   # đống quà đầy thì đổi thành xu
        var c := amount if what == "coin" else 10
        _add_coins(c)
        msg = "%s đào được %d xu! 🎉" % [nm, c]
    else:
        var kinds: Array = Chains.unlocked_kinds(kitchen_level)
        var k := 0 if what == "veg" else int(kinds[rng.randi_range(0, kinds.size() - 1)])
        reward_stack.append([k, amount])
        msg = "%s tha về %s! Lấy ở nút THƯỞNG 🎁" % [nm, Chains.name_of(k, amount)]
    sfx.play("gift")
    town.pets.message.emit(msg)
    _refresh()
    _save_game()

## Xu nhận khi giao 1 món cho khách (thẻ khách cũng ghi đúng số này).
func order_value(kind: int, tier: int) -> int:
    var r := Chains.order_reward(kind, tier)
    var cb := _bonus("coin")
    return int(ceil(r * (1.0 + cb))) if cb > 0.0 else r

func _tut_targets() -> Dictionary:
    return {"cook": town.cook_button, "spawn": cells[gens.generator_cells()[0]] if not gens.generator_cells().is_empty() else cells[0],
            "merge": _tut_merge_target, "deliver": _tut_deliver_target, "home": home_button, "build": town.task_button, "tranh": [orders]}

## Hướng dẫn: tay kéo đúng 2 món giống nhau đang có trên bàn (không có thì chỉ vào máy để tạo thêm).
func _tut_merge_target() -> Variant:
    var pair: Array = hint.find_pair()
    if pair.size() == 2:
        return {"from": cells[pair[0]], "to": cells[pair[1]]}
    var g: Array = gens.generator_cells()
    return cells[g[0]] if not g.is_empty() else board_grid

## Hướng dẫn: tay kéo món khách cần vào đúng thẻ khách đó (chưa có món thì chỉ vào thẻ khách).
func _tut_deliver_target() -> Variant:
    var cards: Array = orders.get("_cards")
    for i in 3:
        var c: int = orders.find_match(i)
        if c >= 0 and not gens.is_generator(c) and i < cards.size():
            return {"from": cells[c], "to": cards[i]}
    return cards[0] if not cards.is_empty() else orders

## Bản bạn bè: Cài đặt -> trả lời lại 2 câu hỏi (vao_game.gd). Tiến trình đã lưu trước khi đổi cảnh.
func doi_gia_dinh() -> void:
    _save_game()
    get_tree().set_meta("doi_gia_dinh", true)
    get_tree().change_scene_to_file("res://vao_game.tscn")

func replay_tutorial() -> void:
    DirAccess.remove_absolute(ProjectSettings.globalize_path(tut.DONE_PATH))
    town.open()
    tut.start(_tut_targets())

## Vòng quay may mắn trả thưởng (spin_wheel.gd gọi).
func spin_result(kind: String, amount: int, paid: bool) -> void:
    if paid:
        gems = maxi(0, gems - wheel.GEM_COST)
    else:
        spin_next = int(Time.get_unix_time_from_system()) + wheel.FREE_HOURS * 3600
    match kind:
        "energy":
            energy = mini(energy + amount, ENERGY_CAP)
        "coins":
            _add_coins(amount)
        "gems":
            gems = clampi(gems + amount, 0, COIN_CAP)
    _refresh()
    _save_game()

func _on_town_cook() -> void:
    var kinds: Array = Chains.unlocked_kinds(kitchen_level)
    var kind := int(kinds[rng.randi() % kinds.size()])
    var tier := rng.randi_range(1, 3)
    canh.ve_bep(Chains.icon(kind, tier), Chains.icon(kind, tier + 1), func() -> void:
        town.close()
        tut.notify("cook"))

func _on_home_pressed() -> void:
    canh.vao(canh.LANG, "Làng Bếp Nhỏ", town.open)

## Vào / ra công trình có hoạt ảnh (chuyen_canh.gd). Khu chưa xong thì không chạy.
func _go_inside(i: int) -> void:
    if inside.finished(i):
        canh.vao(i, String(town.AREAS[i]["name"]), inside.open.bind(i))

func _leave_inside() -> void:
    canh.ra(inside.khu, inside.close)

# ------------------------------------------------------------------ thùng / ô kính (fog)

func is_locked(i: int) -> bool:
    return i >= 0 and i < fog.size() and fog[i] != 0

func _neighbors(i: int) -> Array[int]:
    var out: Array[int] = []
    var r := int(float(i) / COLUMNS)
    var c := i % COLUMNS
    if r > 0: out.append(i - COLUMNS)
    if r < ROWS - 1: out.append(i + COLUMNS)
    if c > 0: out.append(i - 1)
    if c < COLUMNS - 1: out.append(i + 1)
    return out

## Tạo thùng/ô kính. Ô đang có món (save cũ) hoặc ô máy thì để mở; ô trống được lấp món dưới thùng/kính.
func _fog_init() -> void:
    fog.resize(CELL_COUNT)
    fog.fill(0)
    var open_cells := [0, 1, 5, 6, 7, 13, 24, 42, 48]
    for r in range(2, 5):
        for c in range(1, 6):
            open_cells.append(r * COLUMNS + c)
    for i in CELL_COUNT:
        if open_cells.has(i) or gens.is_generator(i) or board[i] != 0:
            continue
        var row := int(float(i) / COLUMNS)
        fog[i] = 3 if row == 5 else (5 if row == 6 else 2)
        board[i] = rng.randi_range(1, 2) if rng.randf() < 0.75 else 3
        board_kinds[i] = rng.randi_range(0, 2)
    _fog_spread()
    _fog_level_unlock()
    _remove_boxes()

## 21/12 chủ: 2 hàng cuối (chỗ thùng cũ) bỏ trống -> lấp nguyên liệu cấp thấp theo chuỗi đã mở. Chỉ làm 1 lần
## mỗi bản lưu (cờ "bottom_filled"); ô đang có món hoặc máy thì giữ nguyên.
func _fill_bottom_rows() -> void:
    if bottom_filled:
        return
    bottom_filled = true
    var kinds: Array = Chains.unlocked_kinds(kitchen_level)
    if kinds.is_empty():
        kinds = [0, 1, 2]
    for i in range((ROWS - 2) * COLUMNS, CELL_COUNT):
        if board[i] == 0 and not gens.is_generator(i) and (fog.size() != CELL_COUNT or fog[i] == 0):
            board_kinds[i] = int(kinds[rng.randi_range(0, kinds.size() - 1)])
            board[i] = 1 if rng.randf() < 0.7 else 2

## 21/12 chủ: bỏ thùng giấy. Ô thùng (fog >= 2) thành ô trống; món độn dưới thùng bỏ đi. Ô kính giữ nguyên.
func _remove_boxes() -> void:
    for i in mini(fog.size(), CELL_COUNT):
        if fog[i] >= 2:
            fog[i] = 0
            board[i] = 0
            board_kinds[i] = -1

func _fog_spread() -> void:
    for i in CELL_COUNT:
        if fog[i] == 0:
            for n in _neighbors(i):
                if fog[n] == 2:
                    fog[n] = 1

func _fog_open(i: int) -> void:
    fog[i] = 0
    for n in _neighbors(i):
        if fog[n] == 2:
            fog[n] = 1
            if fx != null:
                fx.merge_pop(cells[n], Chains.icon(board_kinds[n], board[n]))

func _fog_level_unlock() -> int:
    var n := 0
    for i in fog.size():
        if fog[i] >= 3 and kitchen_level >= fog[i]:
            fog[i] = 1
            n += 1
    return n

## Giữ fog khớp bàn: ô máy hoặc ô trống thì không che.
func _fog_sanitize() -> void:
    if fog.size() != CELL_COUNT:
        return
    _remove_boxes()
    for i in CELL_COUNT:
        if fog[i] != 0 and (gens.is_generator(i) or board[i] <= 0):
            fog[i] = 0

func _on_locked_pressed(index: int) -> void:
    var f := fog[index]
    if f == 1:
        if selected >= 0 and _can_merge(selected, index):
            var a := selected
            selected = -1
            _do_move(a, index)
            return
        var nm: String = Chains.name_of(board_kinds[index], board[index])
        if _glass_confirm == index and gems >= GLASS_GEM_COST:
            gems -= GLASS_GEM_COST
            _glass_confirm = -1
            _fog_open(index)
            sfx.play("gift")
            fx.merge_pop(cells[index], _cell_texture(index))
            status_label.text = "Đã mở ô kính bằng %d kim cương!" % GLASS_GEM_COST
            _refresh()
            _save_game()
            return
        _glass_confirm = index
        sfx.play("pick")
        status_label.text = "Ô kính: kéo %s (cấp %d) giống hệt vào để mở." % [nm, board[index]]
        if gems >= GLASS_GEM_COST:
            status_label.text += " Hoặc chạm lần nữa: mở bằng %d 💎 (có %d)." % [GLASS_GEM_COST, gems]
        info_label.text = "%s (Cấp %d) · đang trong ô kính" % [nm, board[index]]
    elif f == 2:
        sfx.play("error")
        status_label.text = "Thùng hàng: mở ô kính bên cạnh là thùng lộ ra."
    else:
        sfx.play("error")
        status_label.text = "Thùng số %d: mở khi bếp đạt cấp %d (giờ cấp %d)." % [f, f, kitchen_level]

func _update_energy_label() -> void:
    if energy_label == null:
        return
    if energy >= MAX_ENERGY:
        energy_label.text = "⚡ %d" % energy
    else:
        var left := int(ceil(ENERGY_REGEN_SECONDS - energy_progress))
        energy_label.text = "⚡ %d · %d:%02d" % [energy, int(left / 60.0), left % 60]

func _item_info(index: int) -> String:
    var kind := board_kinds[index]
    var tier := board[index]
    var s := "%s (Cấp %d)" % [Chains.name_of(kind, tier), tier]
    var nxt: Dictionary = Chains.next_item(kind, tier)
    if int(nxt.get("tier", 0)) > tier:
        s += " · ghép 2 cái ra %s (Cấp %d)" % [Chains.name_of(kind, int(nxt["tier"])), int(nxt["tier"])]
        var can: Array = Chains.needs(kind, int(nxt["tier"]))
        if not can.is_empty():
            s += " · thêm %s" % Chains.names_of(can)
    else:
        s += " · cấp cao nhất!"
    return s

func _on_stack_pressed() -> void:
    if reward_stack.is_empty():
        return
    var slot: int = gens.nearest_empty(board, 24)
    if slot < 0:
        sfx.play("error")
        status_label.text = Vai.t("Bàn hết chỗ trống rồi mẹ ơi! Bán bớt hoặc cất vào KHO nha.")
        return
    var it: Array = reward_stack.pop_front()
    board[slot] = int(it[1])
    board_kinds[slot] = int(it[0])
    fx.spawn_pop(cells[slot], Chains.icon(int(it[0]), int(it[1])))
    sfx.play("spawn")
    status_label.text = "Lấy thưởng: %s (cấp %d)." % [Chains.name_of(int(it[0]), int(it[1])), int(it[1])]
    _refresh()
    _save_game()

func _storage_can_drop(_pos: Vector2, data: Variant) -> bool:
    if not (data is Dictionary and data.has("from")):
        return false
    var s := int(data["from"])
    return s >= 0 and s < CELL_COUNT and board[s] > 0 and not is_locked(s) and not gens.is_generator(s) and storage.size() < STORAGE_SLOTS

func _storage_drop(_pos: Vector2, data: Variant) -> void:
    if not _storage_can_drop(_pos, data):
        return
    var s := int(data["from"])
    storage.append([board_kinds[s], board[s]])
    board[s] = 0
    board_kinds[s] = -1
    selected = -1
    fx.dropped()
    sfx.play("drop")
    status_label.text = "Đã cất vào kho (%d/%d)." % [storage.size(), STORAGE_SLOTS]
    _refresh()
    _save_game()

## storage.gd gọi khi chạm món trong kho.
func take_from_storage(i: int) -> bool:
    if i < 0 or i >= storage.size():
        return false
    var slot: int = gens.nearest_empty(board, 24)
    if slot < 0:
        return false
    var it: Array = storage[i]
    storage.remove_at(i)
    board[slot] = int(it[1])
    board_kinds[slot] = int(it[0])
    fx.spawn_pop(cells[slot], Chains.icon(int(it[0]), int(it[1])))
    sfx.play("spawn")
    _refresh()
    _save_game()
    return true

## town.gd gọi khi bấm "Bắt đầu" xây: đủ xu thì trừ và trả true.
func spend_coins(cost: int) -> bool:
    if cost < 0 or coins < cost:
        return false
    coins -= cost
    return true

func _on_town_task(energy_reward: int, area_finished: bool) -> void:
    energy = mini(energy + energy_reward, ENERGY_CAP)
    if sfx != null and area_finished:
        sfx.play("applause")   # chỉ vỗ tay khi XÂY XONG CẢ KHU (mỗi bước xây đã có tiếng búa + khoan)
    if area_finished:
        gems = clampi(gems + 20, 0, COIN_CAP)
    if area_finished and chest != null:
        chest.open(kitchen_level + 1, "Xây xong khu!")
        status_label.text = "Xây xong khu! Mở lợi ích mới: " + town.bonus_line(town.area - 1)
    tut.notify("build")
    _week("build")
    _refresh()
    _save_game()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST and canh != null and canh.dang_chay():
        return   # đang chuyển khu: bỏ qua nút Back
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        for o in [dish_info, weekly, book, area_map, guests, party, event, decor, album, inside, hop_com]:   # Back đóng bảng đang mở trước, không thoát game
            if o != null and o.is_open():
                if o == inside:
                    _leave_inside()
                else:
                    o.close()
                return
    if what == NOTIFICATION_WM_GO_BACK_REQUEST and town != null and not town.is_open():
        _save_game()
        _on_home_pressed()   # nút Back trên bàn ghép: về NHÀ HÀNG thay vì thoát game
        return
    if what == NOTIFICATION_WM_GO_BACK_REQUEST and town != null:   # vuốt mép kéo khay dễ trúng cử chỉ Back: Back 2 lần mới thoát
        if town.thu_khay():
            return
        if Time.get_ticks_msec() - _back_ms > 2500:
            _back_ms = Time.get_ticks_msec()
            town.bao("Bấm Back lần nữa để thoát game")
            return
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        _save_game()
        if what != NOTIFICATION_APPLICATION_PAUSED:
            get_tree().quit()
    elif what == NOTIFICATION_APPLICATION_RESUMED:
        _apply_offline_energy()
        if hop_com != null:
            hop_com.tro_lai()
        if network_service != null and updater != null and not updater.get("_busy") and Time.get_ticks_msec() - _last_update_check > 30000:
            _last_update_check = Time.get_ticks_msec()
            network_service.check_update(CURRENT_VERSION_CODE)
        if local_state_dirty and network_service != null:
            network_service.save_state(client_id, _game_state(), _save_revision)
        _refresh()

func _on_music_button_pressed() -> void:
    music_button.text = "🎵" if music.toggle() else "🔇"

# ------------------------------------------------------------------ mạng (giữ nguyên bản Codex)

func _setup_network() -> void:
    client_id = _load_or_create_client_id()
    var service_script = preload("res://network_service.gd")
    network_service = service_script.new()
    add_child(network_service)
    network_service.update_available.connect(_on_update_available)
    network_service.update_current.connect(_on_update_current)
    network_service.update_failed.connect(_on_update_failed)
    network_service.remote_state_loaded.connect(_on_remote_state_loaded)
    network_service.remote_state_saved.connect(_on_remote_state_saved)
    network_service.remote_state_conflict.connect(_on_remote_state_conflict)
    _last_update_check = Time.get_ticks_msec()
    network_service.check_update(CURRENT_VERSION_CODE)
    network_service.load_state(client_id)
    shop = preload("res://shop_panel.gd").new()
    add_child(shop)
    shop.setup(client_id)
    shop.granted.connect(_on_shop_granted)
    shop.tired_changed.connect(_on_chong_tired)
    shop.update_failed.connect(func(msg: String) -> void: status_label.text = msg)   # lỗi cửa hàng không xoá thông tin cập nhật

func _load_or_create_client_id() -> String:
    if FileAccess.file_exists(CLIENT_ID_PATH):
        var existing := FileAccess.open(CLIENT_ID_PATH, FileAccess.READ)
        if existing != null:
            var saved_id := existing.get_as_text().strip_edges()
            if saved_id.length() == 32:
                return saved_id
    var generated_id := Crypto.new().generate_random_bytes(16).hex_encode()
    var output := FileAccess.open(CLIENT_ID_PATH, FileAccess.WRITE)
    if output != null:
        output.store_string(generated_id)
    return generated_id

func _on_update_button_pressed() -> void:
    if updater.get("_busy"):
        updater.visible = true
        return
    if not update_apk_url.is_empty():
        # hỏi lại máy chủ để lấy đúng bản + mã kiểm tra mới nhất rồi mới tải (updater.gd)
        _update_then_download = true
        _update_sha_retry = 0
        status_label.text = "Đang kiểm tra bản mới nhất..."
        network_service.check_update(CURRENT_VERSION_CODE)
        return
    update_button.disabled = true
    update_button.text = "ĐANG KIỂM TRA..."
    network_service.check_update(CURRENT_VERSION_CODE)

func _on_update_available(version_code: int, version_name: String, apk_url: String, notes: String) -> void:
    update_apk_url = apk_url
    update_version_name = version_name
    update_button.text = "CẬP NHẬT"
    update_button.visible = true
    update_button.disabled = false
    status_label.text = "Có bản mới %s (mã %d). %s" % [version_name, version_code, notes]
    if town != null:
        town.set_update(version_name)
    if _update_then_download:
        _update_then_download = false
        updater.start(update_apk_url, network_service.latest_sha256, network_service.tls_options(), update_version_name)
        status_label.text = "Đang tải bản mới trong game..."

## updater báo file tải về sai mã (máy chủ vừa lên bản mới hơn) -> hỏi lại + tải lại 1 lần.
func _on_update_stale() -> void:
    if _update_sha_retry >= 1:
        return
    _update_sha_retry += 1
    _update_then_download = true
    network_service.check_update(CURRENT_VERSION_CODE)

func _on_update_current(version_name: String) -> void:
    _update_then_download = false
    update_apk_url = ""
    update_button.text = "CẬP NHẬT"
    update_button.disabled = false
    status_label.text = "Game đang ở bản mới nhất: %s." % version_name

func _on_update_failed(message: String) -> void:
    _update_then_download = false
    update_apk_url = ""
    update_button.text = "CẬP NHẬT"
    update_button.disabled = false
    status_label.text = message

func _on_remote_state_loaded(found: bool, remote_state: Dictionary) -> void:
    if found and not local_state_dirty and _apply_game_state(remote_state):
        _restore_module_state(remote_state)
        var waiting := _ensure_generators()
        local_state_dirty = false
        _write_local_save()
        _refresh()
        status_label.text = "Dọn 1 ô trống để đặt máy mới." if waiting else "Đã tải tiến trình từ máy chủ."
    else:
        network_service.save_state(client_id, _game_state(), _save_revision)

func _on_remote_state_saved(ok: bool, revision: int) -> void:
    if ok and revision == _save_revision:
        local_state_dirty = false
        _write_local_save()
    if ok and status_label.text == LOI_DONG_BO:   # rớt mạng một lúc rồi có lại: bỏ dòng báo lỗi cũ
        status_label.text = "Đã lưu lên máy chủ."
    elif not ok:
        status_label.text = LOI_DONG_BO

func _on_remote_state_conflict(remote_state: Dictionary, server_revision: int) -> void:
    if not _apply_game_state(remote_state):
        push_error("Máy chủ báo revision mới nhưng state không hợp lệ.")
        return
    _restore_module_state(remote_state)
    var waiting := _ensure_generators()
    _save_revision = maxi(_save_revision, server_revision)
    local_state_dirty = false
    _write_local_save()
    _refresh()
    status_label.text = "Dọn 1 ô trống để đặt máy mới." if waiting else "Đã tải tiến trình mới hơn từ máy chủ."

## Chồng hết hạn mức 2 giờ -> mọi ảnh chồng hoa mắt chóng mặt; hồi sức -> bình thường.
func _on_chong_tired(tired: bool) -> void:
    var D: GDScript = load("res://dizzy_fx.gd")
    var targets: Array = [gift_button, shop.avatar() if shop != null else null, town.chong_button if town != null else null]
    for t in targets:
        if t == null:
            continue
        if tired:
            D.attach(t)
        else:
            D.detach(t)
    if tired and status_label != null:
        status_label.text = Vai.t("😵 Chồng đã kiệt sức rồi! 2 tiếng nữa mới bóc lột tiếp được nha.")

func _on_shop_granted(grant_id: String, energy_add: int, coins_add: int) -> void:
    if _shop_applied_grants.has(grant_id):
        if _save_game():
            shop.acknowledge_grant(grant_id)
        return
    energy = mini(energy + energy_add, ENERGY_CAP)
    _add_coins(coins_add)
    _shop_applied_grants.append(grant_id)
    if _shop_applied_grants.size() > 32:
        _shop_applied_grants.pop_front()
    sfx.play("gift")
    status_label.text = Vai.t("Bóc lột chồng: +%d năng lượng, +%d xu.") % [energy_add, coins_add]
    _refresh()
    if _save_game():
        shop.acknowledge_grant(grant_id)

func _add_coins(amount: int) -> void:
    coins = clampi(coins + amount, 0, COIN_CAP)

# ------------------------------------------------------------------ năng lượng

var _mach_t := 0.0
var _mach_busy := {}   # ô máy đang chạy hiệu ứng chạm -> không nhún thở đè lên

# ------------------------------------------------------------------ sổ món + thử thách tuần

## Ghi nhận món đã từng có (bàn, kho, quà chờ). Món dưới thùng/kính chưa tính.
func _note_found() -> void:
    for c in board.size():
        if board[c] > 0 and not is_locked(c):
            _found_item(board_kinds[c], board[c])
    for it in storage + reward_stack:
        _found_item(int(it[0]), int(it[1]))

func _found_item(kind: int, tier: int) -> void:
    if kind >= 0 and kind < found.size() and tier > int(found[kind]):
        found[kind] = tier

func _week(kind: String, amount := 1) -> void:
    if weekly != null and amount > 0:
        weekly.progress(kind, amount)

func _on_weekly_reward(energy_add: int, coins_add: int, gems_add: int) -> void:
    energy = mini(energy + maxi(0, energy_add), ENERGY_CAP)
    _add_coins(maxi(0, coins_add))
    gems = clampi(gems + maxi(0, gems_add), 0, COIN_CAP)
    sfx.play("gift")
    _refresh()
    _save_game()
    town.refresh()

func _on_weekly_changed() -> void:
    town.show_weekly(weekly.has_claimable())

func _process(delta: float) -> void:
    # máy còn lượt: nhún thở nhẹ mời chạm (như game gốc)
    _mach_t += delta
    if cells.size() == CELL_COUNT:
        for gc in gens.generator_cells():
            if _mach_busy.has(gc) or gc >= cells.size():
                continue
            var mc: Control = cells[gc]
            mc.pivot_offset = mc.size * 0.5
            var live: bool = gens.charges(gc) > 0
            var k := sin(_mach_t * 3.2 + gc) * 0.035 if live else 0.0
            mc.offset_transform_enabled = true   # 3-b: KHONG dung scale, o nam trong luoi nen moi khung ca man phai xep lai
            mc.offset_transform_scale = Vector2(1.0 + k, 1.0 - k)
            # quầng sáng vàng tỏa quanh máy còn lượt, sáng lên tắt xuống (như game gốc)
            var halo := mc.get_node_or_null("Halo") as Panel
            if halo == null:
                halo = Panel.new()
                halo.name = "Halo"
                halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
                halo.show_behind_parent = true
                halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
                var hs := StyleBoxFlat.new()
                hs.bg_color = Color(1, 0.9, 0.4, 1)
                hs.set_corner_radius_all(16)
                hs.shadow_color = Color(1, 0.82, 0.2, 0.85)
                hs.shadow_size = 12
                halo.add_theme_stylebox_override("panel", hs)
                mc.add_child(halo)
            halo.visible = live
            halo.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_mach_t * 4.0 + gc))
    _tick_accum += delta
    if _tick_accum >= 1.0:
        _tick_accum = 0.0
        gens.tier2_bonus = _bonus("machine")
        if gens.tick():
            _refresh()
        _update_energy_label()
    if energy >= MAX_ENERGY:
        energy_progress = 0.0
        return
    energy_progress += delta * (1.0 + _bonus("energy"))   # lợi ích khu đã xây: hồi nhanh hơn
    if energy_progress >= ENERGY_REGEN_SECONDS:
        var recovered := int(energy_progress / ENERGY_REGEN_SECONDS)
        energy = mini(energy + recovered, MAX_ENERGY)
        energy_progress = fmod(energy_progress, ENERGY_REGEN_SECONDS)
        if energy >= MAX_ENERGY:
            energy_progress = 0.0
        status_label.text = "Năng lượng đã hồi thêm %d." % recovered
        _refresh()
        _save_game()

# ------------------------------------------------------------------ giao diện

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = Color("#111b2a")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)
    # 22/12 chủ: nền bếp như ảnh chụp thật (assets/nen_bep.jpg). Mặt cô đầu bếp nằm giữa phần đầu màn hình
    # nên các ô phía trên dồn sang 2 cột bên, chừa giữa trống.
    var photo := TextureRect.new()
    photo.texture = load("res://assets/nen_bep.jpg")
    photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(photo)

    var margins := MarginContainer.new()
    margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
        margins.add_theme_constant_override(side, 12 if side != "margin_top" else 16)
    add_child(margins)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 7)
    margins.add_child(layout)

    var top := HBoxContainer.new()
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layout.add_child(top)
    var left := VBoxContainer.new()
    var right := VBoxContainer.new()
    for col in [left, right]:
        col.custom_minimum_size.x = 128
        col.add_theme_constant_override("separation", 5)
    var gap := Control.new()
    gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top.add_child(left)
    top.add_child(gap)
    top.add_child(right)
    energy_label = _label("⚡ 12", 19, Color("#fff4dc"))
    coin_label = _label("0 xu", 19, Color("#fff4dc"))
    for label in [energy_label, coin_label]:
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.custom_minimum_size.y = 52
        label.add_theme_stylebox_override("normal", _panel(Color(0.12, 0.08, 0.05, 0.78), 10))
        left.add_child(label)
    stack_button = _button("", Color("#ffd23f"), Color("#5a3410"))
    stack_button.custom_minimum_size = Vector2(128, 42)
    stack_button.expand_icon = true
    stack_button.add_theme_constant_override("icon_max_width", 30)
    stack_button.add_theme_font_size_override("font_size", 14)
    stack_button.add_theme_stylebox_override("disabled", _panel(Color(0.12, 0.08, 0.05, 0.6), 12))
    stack_button.add_theme_color_override("font_disabled_color", Color("#e8dcc4"))
    stack_button.pressed.connect(_on_stack_pressed)
    right.add_child(stack_button)
    var tools := HBoxContainer.new()
    tools.add_theme_constant_override("separation", 5)
    tools.size_flags_vertical = Control.SIZE_EXPAND_FILL
    right.add_child(tools)
    gift_button = _button(Vai.t("Chồng"), Color("#7ec8f0"), Color("#10283a"))
    gift_button.icon = load(Vai.anh_ban_doi())
    gift_button.expand_icon = true
    gift_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    gift_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
    gift_button.add_theme_constant_override("icon_max_width", 36)
    gift_button.add_theme_font_size_override("font_size", 13)
    gift_button.tooltip_text = Vai.t("Bóc lột chồng lấy năng lượng / xu")
    gift_button.custom_minimum_size = Vector2(76, 60)
    gift_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    gift_button.pressed.connect(func() -> void: shop.open())
    tools.add_child(gift_button)
    party_button = _button("🎉", Color("#f0a040"), Color("#3b2005"))
    party_button.custom_minimum_size = Vector2(47, 60)
    party_button.tooltip_text = "Khách đặt tiệc"
    party_button.visible = false
    party_button.pressed.connect(func() -> void: _open_extra("tiec"))
    tools.add_child(party_button)
    music_button = _button("🎵", Color("#405b6c"), Color("#fff4dc"))
    music_button.custom_minimum_size = Vector2(47, 60)
    music_button.tooltip_text = "Bật/tắt nhạc nền"
    tools.add_child(music_button)

    level_bar = preload("res://level_map.gd").new()
    layout.add_child(level_bar)

    orders = preload("res://order_panel.gd").new()
    layout.add_child(orders)
    orders.set_kinds(Chains.unlocked_kinds(kitchen_level), Callable(Chains, "name_of"))   # TRƯỚC setup: đơn đầu chỉ đòi chuỗi đã mở
    orders.setup(self, FOOD_NAMES, Callable(self, "_food_texture_at"))
    orders.order_delivered.connect(_on_order_delivered)
    orders.doi_khach.connect(func() -> void: _save_game())

    var board_card := PanelContainer.new()
    board_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var bc_style := _panel(Color(1.0, 0.95, 0.85, 0.55), 16)   # khung bàn sáng, trong nhẹ thấy mặt bàn gỗ
    bc_style.border_color = Color("#b98a55")
    bc_style.set_border_width_all(3)
    board_card.add_theme_stylebox_override("panel", bc_style)
    layout.add_child(board_card)
    var board_margin := MarginContainer.new()
    for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
        board_margin.add_theme_constant_override(side, 6)
    board_card.add_child(board_margin)
    var grid := GridContainer.new()
    grid.columns = COLUMNS
    grid.add_theme_constant_override("h_separation", 0)
    grid.add_theme_constant_override("v_separation", 0)
    board_margin.add_child(grid)
    board_grid = grid
    board_decor = preload("res://board_decor.gd").new()   # thùng giấy 3D + chuông kính vẽ đè lên ô
    board_decor.set("game", self)
    board_margin.add_child(board_decor)

    for index in CELL_COUNT:
        var cell := Button.new()
        cell.custom_minimum_size = Vector2(0, 42)
        cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
        cell.add_theme_font_size_override("font_size", 11)
        cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
        cell.expand_icon = true
        cell.add_theme_constant_override("icon_max_width", 36)
        cell.pressed.connect(_on_cell_pressed.bind(index))
        cell.set_drag_forwarding(Callable(self, "_cell_get_drag_data").bind(index), Callable(self, "_cell_can_drop_data").bind(index), Callable(self, "_cell_drop_data").bind(index))
        grid.add_child(cell)
        cells.append(cell)

    info_label = _label("Chạm máy ⚙ lấy món · Kéo 2 món giống nhau để ghép\nMón có dấu ✓ là khách đang cần, bấm thẻ khách để giao", 14, Color("#fff4dc"))
    _chu_noi(info_label)
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info_label.custom_minimum_size.y = 36
    layout.add_child(info_label)

    var bottom := HBoxContainer.new()
    bottom.add_theme_constant_override("separation", 6)
    layout.add_child(bottom)
    trash = preload("res://trash_sell.gd").new()
    trash.setup(self)
    trash.item_sold.connect(_on_item_sold)
    trash.gui_input.connect(_on_trash_tapped)
    trash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom.add_child(trash)
    serve_button = _button("GIAO MÓN ĐANG CHỌN", Color("#536e85"), Color("#fff4dc"))
    serve_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    serve_button.pressed.connect(_on_serve_pressed)
    serve_button.visible = false   # đã có nút ✓ Giao trên thẻ khách
    bottom.add_child(serve_button)
    storage_button = _button("KHO 0/12", Color("#ff9f43"), Color("#3b2005"))
    storage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    Nut3D.lap_khung(storage_button, preload("res://assets/nut/kho.png"), Color("#ff9f43"), Color.WHITE)
    storage_button.pressed.connect(func() -> void: storage_ui.open())
    storage_button.set_drag_forwarding(Callable(), Callable(self, "_storage_can_drop"), Callable(self, "_storage_drop"))
    bottom.add_child(storage_button)
    bottom.move_child(storage_button, 0)
    nhan_doi = preload("res://nhan_doi.gd").new()
    nhan_doi.setup(self)
    bottom.add_child(nhan_doi)
    bottom.move_child(nhan_doi, 1)
    gens.nhan_doi = nhan_doi
    var hammer := _button("NHÀ HÀNG", Color("#2fb3c0"), Color.WHITE)
    hammer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    Nut3D.lap_khung(hammer, preload("res://assets/nut/nhahang.png"), Color("#2fb3c0"), Color.WHITE)
    hammer.pressed.connect(_on_home_pressed)
    bottom.add_child(hammer)
    home_button = hammer   # chỉ còn 1 nút về nhà hàng; hướng dẫn cũng trỏ vào đây
    update_button = _button("CẬP NHẬT", Color("#426d80"), Color("#fff4dc"))
    update_button.custom_minimum_size.x = 92
    Nut3D.lap_khung(update_button, preload("res://assets/nut/capnhat.png"), Color("#4a86c8"), Color.WHITE)
    update_button.pressed.connect(_on_update_button_pressed)
    bottom.add_child(update_button)
    update_button.visible = false   # chỉ hiện khi có bản mới (_on_update_available)

    status_label = _label("Chơi offline · Tiến trình tự lưu trên máy", 14, Color("#fff4dc"))
    _chu_noi(status_label)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(status_label)

## Chữ đặt thẳng lên ảnh nền: viền nâu đậm cho dễ đọc.
func _chu_noi(l: Label) -> void:
    l.add_theme_color_override("font_outline_color", Color("#2a1608"))
    l.add_theme_constant_override("outline_size", 6)

func _label(text_value: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text_value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    return label

func _button(text_value: String, color: Color, text_color: Color) -> Button:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size.y = 46
    button.add_theme_font_size_override("font_size", 14)
    button.add_theme_color_override("font_color", text_color)
    button.add_theme_stylebox_override("normal", _panel(color, 12))
    button.add_theme_stylebox_override("hover", _panel(color.lightened(0.12), 12))
    button.add_theme_stylebox_override("pressed", _panel(color.darkened(0.12), 12))
    button.add_theme_stylebox_override("disabled", _panel(color.darkened(0.35), 12))
    return button

func _panel(color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(radius)
    style.content_margin_left = 6
    style.content_margin_right = 6
    style.content_margin_top = 4
    style.content_margin_bottom = 4
    return style

func _refresh() -> void:
    energy_label.text = "⚡ %d" % energy
    if hu != null:
        hu.xu()
    else:
        coin_label.text = "%d xu" % coins
    _update_energy_label()
    if stack_button != null:
        stack_button.text = ("THƯỞNG x%d" % reward_stack.size()) if not reward_stack.is_empty() else "Chưa có thưởng"
        stack_button.icon = Chains.icon(int(reward_stack[0][0]), int(reward_stack[0][1])) if not reward_stack.is_empty() else null
        stack_button.disabled = reward_stack.is_empty()
    if storage_button != null:
        storage_button.text = "KHO %d/%d" % [storage.size(), STORAGE_SLOTS]
    if storage_ui != null:
        storage_ui.refresh()
    if town != null:
        town.refresh()
    _note_found()
    _update_dots()
    if nhan_doi != null:
        nhan_doi.cap_nhat()
    if info_label != null and selected < 0 and tut != null and not tut.is_active():
        var ke: String = ViecKe.chu(self)
        if ke != "" and ke != info_label.text:
            info_label.text = ke   # việc kế tiếp (viec_ke.gd)
    level_bar.set_progress(kitchen_level, orders_on_level, ORDERS_PER_LEVEL)
    Chains.level = kitchen_level   # công thức chỉ đòi nguyên liệu của chuỗi đã mở
    orders.set_max_tier(order_tier)
    orders.set_kinds(Chains.unlocked_kinds(kitchen_level), Callable(Chains, "name_of"))
    orders.update_ready()
    serve_button.disabled = selected < 0 or board[selected] <= 0 or _order_for(selected) < 0
    # món to gần kín ô như game gốc; nền ô caro sáng, không khung
    var isz := 36
    if cells[0].size.x > 10:
        isz = int(cells[0].size.x * 0.86)
    if _o_sang == null:
        _o_sang = _panel(Color(1.0, 0.98, 0.94, 0.9), 0)
        _o_toi = _panel(Color(0.96, 0.9, 0.8, 0.9), 0)
    if _o_cu.size() != CELL_COUNT:
        _o_cu.resize(CELL_COUNT)
    for index in CELL_COUNT:
        var cell := cells[index]
        # 23/12 (2-b): ô nào không đổi thì khỏi vẽ lại, bấm nhanh không khựng (trước: cả 49 ô mỗi lần bấm)
        var may: bool = gens.is_generator(index)
        var moi: Array = [board[index], board_kinds[index], fog[index] if index < fog.size() else 0, index == selected, isz,
                gens.charges(index) if may else -1, gens.seconds_left(index) if may else -1]
        if _o_cu[index] == moi:
            continue
        _o_cu[index] = moi
        var checker := _o_sang if (index % COLUMNS + int(float(index) / COLUMNS)) % 2 == 0 else _o_toi
        cell.remove_theme_stylebox_override("hover")
        cell.remove_theme_color_override("icon_normal_color")
        cell.remove_theme_color_override("icon_hover_color")
        cell.add_theme_font_size_override("font_size", 11)
        if gens.is_generator(index):
            gens.decorate(cell, index)
            continue
        var old_badge := cell.get_node_or_null("Badge")   # ô vừa hết là máy -> bỏ nhãn máy
        if old_badge != null:
            old_badge.queue_free()
        var old_halo := cell.get_node_or_null("Halo")
        if old_halo != null:
            old_halo.queue_free()
        cell.remove_theme_color_override("font_color")
        if is_locked(index):
            cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
            if fog[index] == 1:
                # món dưới chuông kính (board_decor vẽ chuông)
                cell.text = ""
                cell.icon = Chains.icon(board_kinds[index], board[index])
                cell.add_theme_constant_override("icon_max_width", int(isz * 0.78))
                cell.add_theme_color_override("icon_normal_color", Color(0.9, 0.95, 1.0, 0.8))
                cell.add_theme_color_override("icon_hover_color", Color(0.9, 0.95, 1.0, 0.9))
                cell.add_theme_stylebox_override("normal", checker)
                cell.add_theme_stylebox_override("hover", checker)
                cell.tooltip_text = "Ô kính"
            else:
                # thùng giấy do board_decor vẽ
                cell.icon = null
                cell.text = ""
                cell.add_theme_stylebox_override("normal", checker)
                cell.add_theme_stylebox_override("hover", checker)
                cell.tooltip_text = "Thùng hàng (mở ở cấp bếp %d)" % fog[index] if fog[index] >= 3 else "Thùng hàng"
            continue
        cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
        cell.add_theme_constant_override("icon_max_width", isz)
        var tier := board[index]
        if tier <= 0:
            cell.text = ""
            cell.icon = null
            cell.tooltip_text = "Ô trống"
            cell.add_theme_stylebox_override("normal", checker)
            cell.add_theme_stylebox_override("hover", checker)
            continue
        cell.text = ""
        var kind := clampi(board_kinds[index], 0, Chains.chain_count() - 1)
        cell.icon = Chains.icon(kind, tier)
        cell.tooltip_text = "%s — cấp %d" % [Chains.name_of(kind, tier), tier]
        var style := checker
        if index == selected:
            style = _panel(checker.bg_color, 8)
            style.set_border_width_all(3)
            style.border_color = Color("#38c7e8")   # khung chọn xanh như game gốc
        cell.add_theme_stylebox_override("normal", style)
        cell.add_theme_stylebox_override("hover", style)
    if board_decor != null:
        board_decor.queue_redraw()

func _food_texture(kind: int) -> Texture2D:
    return Chains.icon(clampi(kind, 0, Chains.chain_count() - 1), 1)

func _food_texture_at(kind: int, tier: int) -> Texture2D:
    return Chains.icon(kind, tier)

func _cell_texture(index: int) -> Texture2D:
    return Chains.icon(board_kinds[index], board[index]) if board[index] > 0 else null

# ------------------------------------------------------------------ máy tạo

func _ensure_generators() -> bool:
    var waiting := false
    for g in gens.DEFAULT_LAYOUT:
        var cell := int(g["cell"])
        if kitchen_level >= int(g["unlock"]) and not gens.is_generator(cell) and cell < board.size() \
                and int(board[cell]) > 0 and gens.nearest_empty(board, cell) < 0:
            waiting = true
    for c in gens.ensure_layout(kitchen_level, board):
        if not gens.relocate_items_from(c, board, board_kinds):
            waiting = true
    gens.mark_board(board)
    _fog_sanitize()   # ô vừa thành máy thì bỏ chuông kính
    return waiting

## Máy nảy lên + toả bụi sáng khi tạo nguyên liệu.
func _bounce_machine(c: Control) -> void:
    var gi := cells.find(c)
    _mach_busy[gi] = true
    c.pivot_offset = c.size * 0.5
    # viền sáng vàng chớp lên rồi tắt
    var glow := Panel.new()
    var gs := StyleBoxFlat.new()
    gs.bg_color = Color(1, 0.95, 0.5, 0.0)
    gs.border_color = Color(1, 0.86, 0.2, 0.95)
    gs.set_border_width_all(4)
    gs.set_corner_radius_all(14)
    gs.shadow_color = Color(1, 0.85, 0.2, 0.7)
    gs.shadow_size = 10
    glow.add_theme_stylebox_override("panel", gs)
    glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    c.add_child(glow)
    var gt := glow.create_tween()
    gt.tween_property(glow, "modulate:a", 0.0, 0.5).set_delay(0.15)
    gt.tween_callback(glow.queue_free)
    var tw := c.create_tween()
    tw.finished.connect(func() -> void: _mach_busy.erase(gi))
    tw.tween_property(c, "scale", Vector2(1.18, 0.86), 0.07)
    tw.tween_property(c, "scale", Vector2(0.92, 1.1), 0.08)
    tw.tween_property(c, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    for k in 6:
        var d := Label.new()
        d.text = "✦"
        d.add_theme_font_size_override("font_size", 14)
        d.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
        d.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(d)
        var start := c.global_position + c.size * 0.5
        d.global_position = start
        var ang := TAU * k / 6.0
        var t2 := d.create_tween().set_parallel()
        t2.tween_property(d, "global_position", start + Vector2(cos(ang), sin(ang)) * c.size.x * 0.6, 0.35)
        t2.tween_property(d, "modulate:a", 0.0, 0.35)
        t2.chain().tween_callback(d.queue_free)

## Nguyên liệu của công thức bay vào món đang nấu, nhỏ dần rồi mất.
func _tha_vao_noi(from: Control, to: Control, tex: Texture2D) -> void:
    var fly := TextureRect.new()
    fly.texture = tex
    fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    fly.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    fly.size = to.size * 0.8
    fly.pivot_offset = fly.size * 0.5
    fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fly.z_index = 51
    add_child(fly)
    var a := from.global_position + from.size * 0.5 - fly.size * 0.5
    var b := to.global_position + to.size * 0.5 - fly.size * 0.5
    var len_ngang := Vector2(0, -maxf(50.0, a.distance_to(b) * 0.3))
    fly.global_position = a
    var tw := fly.create_tween()
    tw.tween_method(func(t: float) -> void:
        fly.global_position = a.lerp(b, t) + len_ngang * sin(PI * t)
        fly.scale = Vector2.ONE * lerpf(1.0, 0.35, t), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
    tw.tween_callback(fly.queue_free)

## Món bay theo đường vòng cung từ máy ra ô trống, phóng to dần, chạm ô thì nảy (ô đích ẩn món tới khi món đáp).
func _fly_item(from: Control, to: Control, tex: Texture2D) -> void:
    var sz := to.size * 0.8
    var fly := TextureRect.new()
    fly.texture = tex
    fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    fly.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    fly.size = sz
    fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fly.z_index = 50
    add_child(fly)
    var a := from.global_position + from.size * 0.5
    var b := to.global_position + to.size * 0.5
    var ctrl := (a + b) * 0.5 + Vector2(0, -maxf(60.0, a.distance_to(b) * 0.35))
    to.self_modulate.a = 0.0
    var tw := fly.create_tween()
    tw.tween_method(func(t: float) -> void:
        var p := a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)
        var s := lerpf(0.45, 1.0, t)
        fly.size = sz * s
        fly.global_position = p - fly.size * 0.5
        fly.rotation = (1.0 - t) * 0.6, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_SINE)
    tw.tween_callback(func() -> void:
        to.self_modulate.a = 1.0
        fx.spawn_pop(to, tex)
        fly.queue_free())

## Máy x2 / x4 bỏ qua vài lần ghép: trả đủ xu, năng lượng và việc tuần của những lần ghép đó.
func _bu_nhan_doi(b: Dictionary) -> void:
    if energy < MAX_ENERGY:
        energy = mini(MAX_ENERGY, energy + int(b["nl"]))
    _add_coins(int(b["xu"]))
    _week("merge", int(b["ghep"]))
    _week("coin", int(b["xu"]))

func _tap_generator(index: int) -> void:
    var r: Dictionary = gens.tap(index, board, energy)
    if r.ok:
        board[r.slot] = r.tier
        board_kinds[r.slot] = r.kind
        energy -= r.energy_cost
        _week("spawn", r.energy_cost)   # máy x2 / x4 tính đủ 2 / 4 nguyên liệu
        if r.energy_cost > 1:
            _bu_nhan_doi(r.bu)
        selected = -1
        _refresh()
        _save_game()
        sfx.play("spawn")
        _bounce_machine(cells[index])
        _fly_item(cells[index], cells[r.slot], Chains.icon(r.kind, r.tier))
        hint.poke()
        tut.notify("spawn")
    elif r.reason != "":
        sfx.play("error")
        fx.shake(cells[index], cells[index].icon)
        if energy <= 0 and gens.charges(index) > 0:
            energy_pop.show_empty(energy, MAX_ENERGY, ENERGY_REGEN_SECONDS - energy_progress, ENERGY_REGEN_SECONDS)
    if r.reason != "":
        status_label.text = r.reason

# ------------------------------------------------------------------ bàn

func _on_cell_pressed(index: int) -> void:
    if gens.is_generator(index):
        _tap_generator(index)
        return
    if is_locked(index):
        _on_locked_pressed(index)
        _refresh()
        return
    _glass_confirm = -1
    if board[index] == 0:
        if selected >= 0:
            var tex := _cell_texture(selected)
            var from := selected
            board[index] = board[selected]
            board_kinds[index] = board_kinds[selected]
            board[selected] = 0
            board_kinds[selected] = -1
            selected = -1
            status_label.text = "Đã chuyển món."
            _refresh()
            _save_game()
            fx.move(cells[from], cells[index], tex, false)
            sfx.play("drop")
        return
    if selected < 0 or selected == index:
        selected = -1 if selected == index else index
        if selected >= 0:
            status_label.text = "%s — cấp %d. Chạm ô khác để ghép/đổi chỗ, hoặc GIAO." % [Chains.name_of(board_kinds[index], board[index]), board[index]]
            info_label.text = _item_info(index)
    else:
        var a := selected
        selected = -1
        _do_move(a, index)
        return
    _refresh()

func _cell_get_drag_data(_position: Vector2, index: int) -> Variant:
    if board[index] <= 0 or gens.is_generator(index) or is_locked(index):
        return null
    var preview: Control = fx.begin_drag(cells[index], _cell_texture(index))
    set_drag_preview(preview)
    sfx.play("pick")
    return {"from": index}

func _cell_can_drop_data(_position: Vector2, data: Variant, destination: int) -> bool:
    if not (data is Dictionary and data.has("from")) or gens.is_generator(destination):
        return false
    var source := int(data["from"])
    var valid := source >= 0 and source < CELL_COUNT and source != destination and board[source] > 0
    if valid and is_locked(destination):
        valid = fog[destination] == 1 and _can_merge(source, destination)
    if valid:
        fx.hover(cells[destination], _can_merge(source, destination))
    return valid

func _cell_drop_data(_position: Vector2, data: Variant, destination: int) -> void:
    var source := int(data["from"])
    if source < 0 or source >= CELL_COUNT or source == destination or board[source] <= 0 or gens.is_generator(destination):
        return
    if is_locked(destination) and not (fog[destination] == 1 and _can_merge(source, destination)):
        return
    fx.dropped()
    selected = -1
    _do_move(source, destination)

## Ghép / đổi chỗ / di chuyển kèm hiệu ứng + âm thanh (dùng chung cho kéo thả và chạm 2 ô).
func _do_move(source: int, destination: int) -> void:
    var merge := _can_merge(source, destination)
    var bay := []   # nguyên liệu bay vào nồi: [ô (hoặc nút kho), hình]
    if merge and not gens.is_generator(source) and not is_locked(source):
        var kq: Dictionary = Chains.next_item(board_kinds[destination], board[destination])
        var ct := recipe_plan(int(kq["kind"]), int(kq["tier"]), [source, destination])
        if not ct["thieu"].is_empty():
            _bao_thieu(int(kq["kind"]), int(kq["tier"]), ct["thieu"], destination)
            return
        for c in ct["ban"]:
            bay.append([cells[c], _cell_texture(c)])
        for i in ct["kho"]:
            bay.append([storage_button, Chains.icon(int(storage[i][0]), int(storage[i][1]))])
    var was_empty := board[destination] == 0
    var tex_moved := _cell_texture(source)
    var tex_other := _cell_texture(destination)
    _move_or_merge(source, destination)
    if merge:
        for b in bay:
            if b[0] != null:
                _tha_vao_noi(b[0], cells[destination], b[1])
        hu.ghep(destination)
        sfx.play("merge", board[destination])
        tut.notify("merge")
        _nhac_cong_thuc(destination)
    elif was_empty:
        fx.move(cells[source], cells[destination], tex_moved)
        sfx.play("drop")
    else:
        fx.swap(cells[source], cells[destination], tex_moved, tex_other)
        sfx.play("drop")

## Tìm nguyên liệu cho công thức món (kind, tier): lấy trên bàn trước, thiếu mới lấy trong kho.
## Trả {"ban": [ô...], "kho": [chỉ số kho...], "thieu": [[chuỗi, cấp]...]}. tru = các ô không được lấy (2 món đang ghép).
func recipe_plan(kind: int, tier: int, tru: Array = []) -> Dictionary:
    return tim_nguyen_lieu(Chains.needs(kind, tier), tru)

func tim_nguyen_lieu(can: Array, tru: Array = []) -> Dictionary:
    var ban := []
    var kho := []
    var thieu := []
    for n in can:
        var o := -1
        for c in CELL_COUNT:
            if board[c] == int(n[1]) and board_kinds[c] == int(n[0]) and not (c in tru) and not (c in ban) and not is_locked(c) and not gens.is_generator(c):
                o = c
                break
        if o >= 0:
            ban.append(o)
            continue
        for i in storage.size():
            if int(storage[i][0]) == int(n[0]) and int(storage[i][1]) == int(n[1]) and not (i in kho):
                o = i
                break
        if o >= 0:
            kho.append(o)
        else:
            thieu.append(n)
    return {"ban": ban, "kho": kho, "thieu": thieu}

## Lấy nguyên liệu đã tìm (tim_nguyen_lieu) ra khỏi bàn và kho.
func lay_nguyen_lieu(ct: Dictionary) -> void:
    for c in ct["ban"]:
        board[c] = 0
        board_kinds[c] = -1
    var bo: Array = (ct["kho"] as Array).duplicate()
    bo.sort()
    bo.reverse()
    for i in bo:
        storage.remove_at(i)
    if selected >= 0 and board[selected] <= 0:
        selected = -1

## Lần đầu có món mà bước nấu kế tiếp cần thêm nguyên liệu: bé dặn 1 câu, chỉ hiện đúng 1 lần.
func _nhac_cong_thuc(o: int) -> void:
    if tut == null or tut.is_active() or board[o] <= 0 or FileAccess.file_exists(RECIPE_HINT_PATH):
        return
    var kq: Dictionary = Chains.next_item(board_kinds[o], board[o])
    if kq.is_empty():
        return
    var can: Array = Chains.needs(int(kq["kind"]), int(kq["tier"]))
    if can.is_empty():
        return
    var f := FileAccess.open(RECIPE_HINT_PATH, FileAccess.WRITE)
    if f == null:
        return   # không ghi được thì thôi, khỏi nhắc hoài
    f.store_string("1")
    tut.say(Vai.t("Mẹ ơi, món ngon phải đủ nguyên liệu mới nấu được nha! Muốn nấu %s thì ngoài 2 món giống nhau, mẹ để sẵn %s trên bàn hoặc trong kho nè.") % [Chains.name_of(int(kq["kind"]), int(kq["tier"])), Chains.names_of(can)], cells[o])

func _bao_thieu(kind: int, tier: int, thieu: Array, o: int) -> void:
    sfx.play("error")
    fx.shake(cells[o], cells[o].icon)
    var t := "Nấu %s còn thiếu: %s" % [Chains.name_of(kind, tier), Chains.names_of(thieu)]
    status_label.text = t
    _refresh()
    info_label.text = t
    dish_info.open(kind, tier, "")   # bảng công thức: món nào có rồi, món nào thiếu

func _can_merge(source: int, destination: int) -> bool:
    if source < 0 or source >= CELL_COUNT or destination < 0 or destination >= CELL_COUNT or source == destination:
        return false
    return Chains.can_merge(board_kinds[source], board[source], board_kinds[destination], board[destination])

func _move_or_merge(source: int, destination: int) -> void:
    if source < 0 or source >= CELL_COUNT or destination < 0 or destination >= CELL_COUNT or source == destination or board[source] <= 0:
        return
    if gens.is_generator(source) or gens.is_generator(destination) or is_locked(source):
        return
    var unlock_glass := is_locked(destination)
    if unlock_glass and not (fog[destination] == 1 and _can_merge(source, destination)):
        return
    if _can_merge(source, destination):
        var next: Dictionary = Chains.next_item(board_kinds[destination], board[destination])
        var ct := recipe_plan(int(next["kind"]), int(next["tier"]), [source, destination])
        if not ct["thieu"].is_empty():
            return
        lay_nguyen_lieu(ct)
        board[destination] = int(next["tier"])
        board[source] = 0
        board_kinds[source] = -1
        if board[destination] >= 3 and energy < MAX_ENERGY:
            energy += 1
        _add_coins(board[destination])
        _week("merge")
        _week("coin", board[destination])
        status_label.text = "Ghép ra %s! +%d xu" % [Chains.name_of(board_kinds[destination], board[destination]), board[destination]]
        if unlock_glass:
            _fog_open(destination)
            status_label.text = "Mở ô kính! " + status_label.text
    else:
        var temporary := board[destination]
        board[destination] = board[source]
        board[source] = temporary
        var temporary_kind := board_kinds[destination]
        board_kinds[destination] = board_kinds[source]
        board_kinds[source] = temporary_kind
        status_label.text = "Đã đổi vị trí."
    var waiting_for_generator := _ensure_generators()
    _refresh()
    _save_game()
    if waiting_for_generator:
        status_label.text = "Dọn 1 ô để đặt máy mới."

# ------------------------------------------------------------------ đơn hàng / bán / rương

func _order_for(cell: int) -> int:
    for i in 3:
        if orders._matches(i, cell):
            return i
    return -1

func _on_serve_pressed() -> void:
    if selected < 0:
        status_label.text = "Chạm chọn món khách đang cần rồi bấm GIAO (hoặc kéo món vào thẻ khách)."
        return
    var i := _order_for(selected)
    if i < 0:
        sfx.play("error")
        status_label.text = "Chưa khách nào cần món này."
        return
    orders.deliver(i, selected)

func _on_order_delivered(source: int, _reward: int) -> void:
    var kind := board_kinds[source]
    var tier := board[source]
    var reward := order_value(kind, tier)   # gồm lợi ích khu đã xây: thêm % xu
    board[source] = 0
    board_kinds[source] = -1
    if town != null and town.pets != null:
        town.pets.gain_xp()   # pet đồng hành thêm kinh nghiệm
    _add_coins(reward)
    _week("deliver")
    _week("coin", reward)
    served += 1
    if guests != null:
        guests.served(orders.last_who)
    if event != null:
        event.giao_don()
    orders_on_level += 1
    order_tier = mini(mini(3 + int(served / 4), kitchen_level + 2), 6)
    selected = -1
    sfx.play("coin")
    tut.notify("deliver")
    if orders_on_level >= ORDERS_PER_LEVEL:
        kitchen_level += 1
        orders_on_level = 0
        _week("level")
        status_label.text = "Lên cấp bếp %d!" % kitchen_level
        if _fog_level_unlock() > 0:
            status_label.text += " Thùng số %d đã mở thành ô kính!" % kitchen_level
        chest.open(kitchen_level)
        sfx.play("applause")   # lên cấp: vỗ tay + hoan hô
        if orders != null:
            orders.celebrate()
    else:
        status_label.text = "Giao %s thành công! +%d xu." % [Chains.name_of(kind, tier), reward]
    var waiting_for_generator := _ensure_generators()
    _refresh()
    _save_game()
    if waiting_for_generator:
        status_label.text += " Dọn 1 ô để đặt máy mới."

func _on_item_sold(source: int, coins_gained: int) -> void:
    board[source] = 0
    board_kinds[source] = -1
    _add_coins(coins_gained)
    selected = -1
    sfx.play("coin")
    status_label.text = "Đã bán món, nhận %d xu." % coins_gained
    var waiting_for_generator := _ensure_generators()
    _refresh()
    _save_game()
    if waiting_for_generator:
        status_label.text = "Dọn 1 ô để đặt máy mới."

func _on_trash_tapped(event: InputEvent) -> void:
    var pressed: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)
    if not pressed:
        return
    if selected >= 0 and board[selected] > 0:
        if not trash.sell(selected) and selected >= 0 and board[selected] >= trash.CONFIRM_FROM_TIER:
            status_label.text = "Món quý! Chạm thùng lần nữa để bán."
    else:
        status_label.text = "Kéo món vào thùng (hoặc chọn món rồi chạm thùng) để bán lấy xu."

func _on_chest_claimed(r: Dictionary) -> void:
    _add_coins(int(r["coins"]))
    energy = mini(energy + int(r["energy"]), ENERGY_CAP)
    var waiting_for_generator := _ensure_generators()
    # món quà vào "đống quà chờ" (kiểu game gốc): mẹ chạm đống quà để đặt từng món lên bàn
    for it in r["items"]:
        if reward_stack.size() < 64:
            reward_stack.append([int(it["kind"]), int(it["tier"])])
    sfx.play("gift")
    if not r["items"].is_empty() and not FileAccess.file_exists(STACK_HINT_PATH) and tut != null:
        var hf := FileAccess.open(STACK_HINT_PATH, FileAccess.WRITE)
        if hf != null:
            hf.store_string("1")
        tut.say(Vai.t("Mẹ ơi có phần thưởng rồi nè! Mẹ bấm vào nút THƯỞNG để lấy từng món ra bàn nha!"), stack_button)
    var opened := []
    for k in r["unlocked"]:
        opened.append(Chains.chain_name(int(k)))
    status_label.text = "Nhận thưởng cấp %d!%s" % [int(r["level"]), (" Mở chuỗi " + ", ".join(opened) + " và máy mới.") if not opened.is_empty() else ""]
    if waiting_for_generator:
        status_label.text += " Dọn 1 ô để đặt máy mới."
    _refresh()
    _save_game()

# ------------------------------------------------------------------ lưu / nạp

func _save_game() -> bool:
    last_energy_time = int(Time.get_unix_time_from_system())
    _save_revision += 1
    local_state_dirty = true
    var local_ok := _write_local_save()
    if network_service != null:
        network_service.save_state(client_id, _game_state(), _save_revision)
    return local_ok

func _game_state() -> Dictionary:
    var state := {"board": gens.board_for_save(board), "board_kinds": board_kinds, "energy": energy, "coins": coins, "served": served,
            "kitchen_level": kitchen_level, "orders_on_level": orders_on_level, "order_tier": order_tier,
            "energy_progress": energy_progress, "last_energy_time": last_energy_time, "generators": gens.get_state(),
            "save_revision": _save_revision, "local_sync_pending": local_state_dirty,
            "shop_applied_grants": _shop_applied_grants, "gems": gems, "spin_next": spin_next}
    if fog.size() == CELL_COUNT:
        state["fog"] = fog
    state["stack"] = reward_stack
    state["bottom_filled"] = bottom_filled
    state["storage"] = storage
    state["found"] = found
    state["found_seen"] = found_seen
    if weekly != null:
        state["weekly"] = weekly.get_state()
    elif _pending_state.has("weekly"):
        state["weekly"] = _pending_state["weekly"]
    for it in _extra_modules():
        if it[1] != null:
            state[it[0]] = it[1].get_state()
        elif _pending_state.has(it[0]):
            state[it[0]] = _pending_state[it[0]]
    if orders != null:
        state["orders"] = orders.get_state()
    if chest != null:
        state["chests"] = chest.get_state()
    if town != null:
        state["build"] = town.get_state()
    elif _pending_state.has("build"):
        state["build"] = _pending_state["build"]
    return state

func _write_local_save() -> bool:
    var temp_path := SAVE_PATH + ".tmp"
    var backup_path := SAVE_PATH + ".bak"
    var file := FileAccess.open(temp_path, FileAccess.WRITE)
    if file == null:
        push_error("Không mở được file lưu tạm: %s" % FileAccess.get_open_error())
        return false
    file.store_string(JSON.stringify(_game_state()))
    file.flush()
    var write_error := file.get_error()
    file.close()
    var temp_abs := ProjectSettings.globalize_path(temp_path)
    var save_abs := ProjectSettings.globalize_path(SAVE_PATH)
    var backup_abs := ProjectSettings.globalize_path(backup_path)
    if write_error != OK:
        DirAccess.remove_absolute(temp_abs)
        push_error("Ghi file lưu tạm thất bại: %s" % write_error)
        return false
    if FileAccess.file_exists(SAVE_PATH):
        if FileAccess.file_exists(backup_path):
            DirAccess.remove_absolute(backup_abs)
        var backup_error := DirAccess.rename_absolute(save_abs, backup_abs)
        if backup_error != OK:
            DirAccess.remove_absolute(temp_abs)
            push_error("Không tạo được bản sao lưu: %s" % backup_error)
            return false
    var rename_error := DirAccess.rename_absolute(temp_abs, save_abs)
    if rename_error != OK:
        if FileAccess.file_exists(backup_path):
            DirAccess.rename_absolute(backup_abs, save_abs)
        push_error("Không thay được file lưu: %s" % rename_error)
        return false
    return true

func _apply_game_state(data: Dictionary) -> bool:
    var saved: Variant = data.get("board", [])
    if not (saved is Array and saved.size() == CELL_COUNT):
        return false
    board.resize(CELL_COUNT)
    board_kinds.resize(CELL_COUNT)
    var saved_kinds: Variant = data.get("board_kinds", [])
    var has_saved_kinds: bool = saved_kinds is Array and saved_kinds.size() == CELL_COUNT
    for index in CELL_COUNT:
        board[index] = clampi(int(saved[index]), 0, 7)
        if board[index] == 0:
            board_kinds[index] = -1
        elif has_saved_kinds:
            board_kinds[index] = clampi(int(saved_kinds[index]), 0, Chains.chain_count() - 1)
        else:
            board_kinds[index] = rng.randi_range(0, 2)
    energy = clampi(int(data.get("energy", 12)), 0, ENERGY_CAP)
    coins = clampi(int(data.get("coins", 0)), 0, COIN_CAP)
    served = maxi(0, int(data.get("served", 0)))
    kitchen_level = clampi(int(data.get("kitchen_level", 1)), 1, 999)
    orders_on_level = clampi(int(data.get("orders_on_level", 0)), 0, ORDERS_PER_LEVEL - 1)
    order_tier = clampi(int(data.get("order_tier", 2)), 2, 6)
    energy_progress = clampf(float(data.get("energy_progress", 0.0)), 0.0, ENERGY_REGEN_SECONDS - 1.0)
    last_energy_time = int(data.get("last_energy_time", 0))
    _save_revision = maxi(0, int(data.get("save_revision", 0)))
    # Save cũ chưa có cờ ACK; ưu tiên snapshot cục bộ một lần để không làm mất tiến trình chưa sync.
    local_state_dirty = bool(data.get("local_sync_pending", not data.has("save_revision")))
    _shop_applied_grants.clear()
    var saved_grants: Variant = data.get("shop_applied_grants", [])
    if saved_grants is Array:
        for gid in saved_grants:
            if gid is String and not _shop_applied_grants.has(gid):
                _shop_applied_grants.append(gid)
    gens.set_state(data.get("generators"))
    gems = clampi(int(data.get("gems", gems)), 0, COIN_CAP)
    spin_next = maxi(0, int(data.get("spin_next", spin_next)))
    for key in ["stack", "storage"]:
        var arr: Variant = data.get(key, null)
        if arr is Array:
            var dst: Array = reward_stack if key == "stack" else storage
            dst.clear()
            for it in arr:
                if it is Array and (it as Array).size() == 2 and dst.size() < (64 if key == "stack" else STORAGE_SLOTS):
                    dst.append([clampi(int(it[0]), 0, Chains.chain_count() - 1), clampi(int(it[1]), 1, 7)])
    var saved_found: Variant = data.get("found", null)
    for k in found.size():
        found[k] = clampi(int(saved_found[k]), 0, 7) if saved_found is Array and k < (saved_found as Array).size() else 0
    found_seen = clampi(int(data.get("found_seen", -1)), -1, 999) if data.get("found_seen", -1) is float or data.get("found_seen", -1) is int else -1
    bottom_filled = bool(data.get("bottom_filled", false))
    var saved_fog: Variant = data.get("fog", null)
    if saved_fog is Array and (saved_fog as Array).size() == CELL_COUNT:
        fog.resize(CELL_COUNT)
        for i in CELL_COUNT:
            fog[i] = clampi(int(saved_fog[i]), 0, 999)
        _fog_sanitize()
    return true

## Phần lưu của các module tạo sau _load_game (orders, chests): áp khi module đã có.
func _restore_module_state(data: Dictionary) -> void:
    if data.is_empty():
        return
    if orders != null and data.has("orders"):
        orders.set_state(data.get("orders"))
    if chest != null and data.has("chests"):
        chest.set_state(data.get("chests"))
    if town != null and data.has("build"):
        town.set_state(data.get("build"))
    if weekly != null and data.has("weekly"):
        weekly.set_state(data.get("weekly"))
    for it in _extra_modules():
        if it[1] != null and data.has(it[0]):
            it[1].set_state(data[it[0]])

## Lợi ích từ các khu đã xây xong (town.gd AREA_BONUS). Trước khi town tạo thì đọc từ bản lưu.
func _bonus(kind: String) -> float:
    var T: GDScript = load("res://town.gd")
    if town != null:
        return town.bonus(kind)
    return T.bonus_for(T.finished_from_state(_pending_state.get("build", {})), kind)

func _apply_offline_energy() -> void:
    if last_energy_time <= 0:
        last_energy_time = int(Time.get_unix_time_from_system())
        return
    var now := int(Time.get_unix_time_from_system())
    var elapsed := clampi(now - last_energy_time, 0, 24 * 60 * 60)
    if energy < MAX_ENERGY:
        energy_progress += elapsed * (1.0 + _bonus("energy"))
        var recovered := int(energy_progress / ENERGY_REGEN_SECONDS)
        if recovered > 0:
            energy = mini(energy + recovered, MAX_ENERGY)
            energy_progress = fmod(energy_progress, ENERGY_REGEN_SECONDS)
    if energy >= MAX_ENERGY:
        energy_progress = 0.0
    last_energy_time = now

func _load_game() -> void:
    board.resize(CELL_COUNT)
    board.fill(0)
    board_kinds.resize(CELL_COUNT)
    board_kinds.fill(-1)
    if not FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(SAVE_PATH + ".bak"):
        for index in [16, 18, 23, 25, 30, 32]:
            board[index] = 1
            board_kinds[index] = rng.randi_range(0, 2)
        return
    for path in [SAVE_PATH, SAVE_PATH + ".bak"]:
        if not FileAccess.file_exists(path):
            continue
        var file := FileAccess.open(path, FileAccess.READ)
        if file == null:
            continue
        var data: Variant = JSON.parse_string(file.get_as_text())
        if data is Dictionary and _apply_game_state(data):
            _pending_state = data
            if path.ends_with(".bak"):
                local_state_dirty = true
            return
    push_error("File lưu chính và bản sao lưu đều không hợp lệ.")
