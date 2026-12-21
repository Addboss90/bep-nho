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
const CURRENT_VERSION_CODE := 4
const CLIENT_ID_PATH := "user://bep_nho_client_id.txt"
const FOOD_NAMES := ["Rau củ", "Bánh mì", "Trứng", "Cà chua", "Sữa & phô mai", "Bánh ngọt", "Món đặc biệt"]
const TILE_COLORS := [Color("#35505a"), Color("#467377"), Color("#4b7893"), Color("#76659c"), Color("#b57a42"), Color("#d39c39"), Color("#d76657")]

var board: Array[int] = []
var board_kinds: Array[int] = []
var energy := 12
var coins := 0
var served := 0
var kitchen_level := 1
var orders_on_level := 0
var order_tier := 2
var energy_progress := 0.0
var last_energy_time := 0
var selected := -1
var rng := RandomNumberGenerator.new()
var cells: Array[Button] = []
var energy_label: Label
var coin_label: Label
var status_label: Label
var serve_button: Button
var update_button: Button
var gift_button: Button
var fx: CanvasLayer
var network_service: Node
var gens: Node
var orders: PanelContainer
var trash: PanelContainer
var chest: CanvasLayer
var level_bar: PanelContainer
var hint: Node
var sfx: Node
var shop: Node
var tut: CanvasLayer
var energy_pop: CanvasLayer
var board_grid: GridContainer
var client_id := ""
var update_apk_url := ""
var local_state_dirty := false
var _pending_state := {}
var _tick_accum := 0.0

func _ready() -> void:
    get_tree().set_auto_accept_quit(false)
    rng.randomize()
    gens = preload("res://generator_tile.gd").new()
    add_child(gens)
    gens.setup(COLUMNS, ROWS)
    _load_game()
    _apply_offline_energy()
    _build_ui()
    fx = preload("res://drag_fx.gd").new()
    add_child(fx)
    sfx = preload("res://sfx.gd").new()
    add_child(sfx)
    hint = preload("res://hint_fx.gd").new()
    add_child(hint)
    hint.setup(self)
    chest = preload("res://chest_reward.gd").new()
    add_child(chest)
    chest.rewards_claimed.connect(_on_chest_claimed)
    _setup_network()
    _restore_module_state(_pending_state)
    _ensure_generators()
    _refresh()
    energy_pop = preload("res://energy_popup.gd").new()
    add_child(energy_pop)
    energy_pop.gift_pressed.connect(func() -> void: shop.open())
    tut = preload("res://tutorial.gd").new()
    add_child(tut)
    tut.start({"spawn": cells[gens.generator_cells()[0]] if not gens.generator_cells().is_empty() else cells[0], "merge": board_grid, "deliver": orders})

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        _save_game()
        if what != NOTIFICATION_APPLICATION_PAUSED:
            get_tree().quit()
    elif what == NOTIFICATION_APPLICATION_RESUMED:
        _apply_offline_energy()
        _refresh()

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
    network_service.check_update(CURRENT_VERSION_CODE)
    network_service.load_state(client_id)
    shop = preload("res://shop_panel.gd").new()
    add_child(shop)
    shop.setup(client_id)
    shop.granted.connect(_on_shop_granted)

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
    if not update_apk_url.is_empty():
        var err := OS.shell_open(update_apk_url)
        status_label.text = "Mở trang tải APK. Android sẽ hỏi xác nhận cài đặt."
        if err != OK:
            status_label.text = "Không mở được trang tải APK."
        return
    update_button.disabled = true
    update_button.text = "ĐANG KIỂM TRA..."
    network_service.check_update(CURRENT_VERSION_CODE)

func _on_update_available(version_code: int, version_name: String, apk_url: String, notes: String) -> void:
    update_apk_url = apk_url
    update_button.text = "CẬP NHẬT " + version_name
    update_button.disabled = false
    status_label.text = "Có bản mới %s (mã %d). %s" % [version_name, version_code, notes]

func _on_update_current(version_name: String) -> void:
    update_apk_url = ""
    update_button.text = "CẬP NHẬT"
    update_button.disabled = false
    status_label.text = "Game đang ở bản mới nhất: %s." % version_name

func _on_update_failed(message: String) -> void:
    update_apk_url = ""
    update_button.text = "CẬP NHẬT"
    update_button.disabled = false
    status_label.text = message

func _on_remote_state_loaded(found: bool, remote_state: Dictionary) -> void:
    if found and not local_state_dirty and _apply_game_state(remote_state):
        _restore_module_state(remote_state)
        _ensure_generators()
        _write_local_save()
        _refresh()
        status_label.text = "Đã tải tiến trình từ máy chủ."
    else:
        network_service.save_state(client_id, _game_state())

func _on_remote_state_saved(ok: bool) -> void:
    if not ok:
        status_label.text = "Chưa đồng bộ được với máy chủ; tiến trình vẫn lưu trên máy."

func _on_shop_granted(energy_add: int, coins_add: int) -> void:
    energy = mini(energy + energy_add, ENERGY_CAP)
    coins += coins_add
    sfx.play("gift")
    status_label.text = "Nhận quà: +%d năng lượng, +%d xu." % [energy_add, coins_add]
    _refresh()
    _save_game()

# ------------------------------------------------------------------ năng lượng

func _process(delta: float) -> void:
    _tick_accum += delta
    if _tick_accum >= 1.0:
        _tick_accum = 0.0
        if gens.tick():
            _refresh()
    if energy >= MAX_ENERGY:
        energy_progress = 0.0
        return
    energy_progress += delta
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

    var margins := MarginContainer.new()
    margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
        margins.add_theme_constant_override(side, 12 if side != "margin_top" else 16)
    add_child(margins)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 7)
    margins.add_child(layout)

    var title := _label("BẾP NHỎ", 26, Color("#ffe4a3"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(title)

    var stats := HBoxContainer.new()
    stats.add_theme_constant_override("separation", 6)
    layout.add_child(stats)
    energy_label = _label("⚡ 12", 14, Color("#fff4dc"))
    coin_label = _label("0 xu", 14, Color("#fff4dc"))
    for label in [energy_label, coin_label]:
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.custom_minimum_size.y = 44
        label.add_theme_stylebox_override("normal", _panel(Color("#283f54"), 10))
        stats.add_child(label)
    gift_button = _button("🎁 QUÀ", Color("#e0779a"), Color("#2b0f1a"))
    gift_button.custom_minimum_size = Vector2(84, 44)
    gift_button.pressed.connect(func() -> void: shop.open())
    stats.add_child(gift_button)

    level_bar = preload("res://level_map.gd").new()
    layout.add_child(level_bar)

    orders = preload("res://order_panel.gd").new()
    layout.add_child(orders)
    orders.set_kinds(Chains.unlocked_kinds(kitchen_level), Callable(Chains, "name_of"))   # TRƯỚC setup: đơn đầu chỉ đòi chuỗi đã mở
    orders.setup(self, FOOD_NAMES, Callable(self, "_food_texture_at"))
    orders.order_delivered.connect(_on_order_delivered)

    var board_card := PanelContainer.new()
    board_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_card.add_theme_stylebox_override("panel", _panel(Color("#1b2939"), 16))
    layout.add_child(board_card)
    var board_margin := MarginContainer.new()
    for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
        board_margin.add_theme_constant_override(side, 6)
    board_card.add_child(board_margin)
    var grid := GridContainer.new()
    grid.columns = COLUMNS
    grid.add_theme_constant_override("h_separation", 4)
    grid.add_theme_constant_override("v_separation", 4)
    board_margin.add_child(grid)
    board_grid = grid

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

    var hint_label := _label("Chạm MÁY ⚙ để lấy nguyên liệu · Kéo 2 món giống nhau để ghép · Kéo món vào khách để giao", 13, Color("#a8bac7"))
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(hint_label)

    var bottom := HBoxContainer.new()
    bottom.add_theme_constant_override("separation", 6)
    layout.add_child(bottom)
    trash = preload("res://trash_sell.gd").new()
    trash.setup(self)
    trash.item_sold.connect(_on_item_sold)
    trash.gui_input.connect(_on_trash_tapped)
    bottom.add_child(trash)
    serve_button = _button("GIAO MÓN ĐANG CHỌN", Color("#536e85"), Color("#fff4dc"))
    serve_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    serve_button.pressed.connect(_on_serve_pressed)
    bottom.add_child(serve_button)
    update_button = _button("CẬP NHẬT", Color("#426d80"), Color("#fff4dc"))
    update_button.custom_minimum_size.x = 92
    update_button.add_theme_font_size_override("font_size", 13)
    update_button.pressed.connect(_on_update_button_pressed)
    bottom.add_child(update_button)

    status_label = _label("Chơi offline · Tiến trình tự lưu trên máy", 13, Color("#91a8b7"))
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(status_label)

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
    energy_label.text = ("⚡ %d" % energy) if energy <= MAX_ENERGY else ("⚡ %d (+quà)" % energy)
    coin_label.text = "%d xu" % coins
    level_bar.set_progress(kitchen_level, orders_on_level, ORDERS_PER_LEVEL)
    orders.set_max_tier(order_tier)
    orders.set_kinds(Chains.unlocked_kinds(kitchen_level), Callable(Chains, "name_of"))
    serve_button.disabled = selected < 0 or board[selected] <= 0 or _order_for(selected) < 0
    for index in CELL_COUNT:
        var cell := cells[index]
        cell.remove_theme_stylebox_override("hover")
        if gens.is_generator(index):
            gens.decorate(cell, index)
            continue
        cell.remove_theme_color_override("font_color")
        cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
        cell.add_theme_constant_override("icon_max_width", 36)
        var tier := board[index]
        if tier <= 0:
            cell.text = ""
            cell.icon = null
            cell.tooltip_text = "Ô trống"
            cell.add_theme_stylebox_override("normal", _panel(Color("#203141"), 8))
            cell.add_theme_stylebox_override("hover", _panel(Color("#2a3d50"), 8))
            continue
        cell.text = ""
        var kind := clampi(board_kinds[index], 0, Chains.chain_count() - 1)
        cell.icon = Chains.icon(kind, tier)
        cell.tooltip_text = "%s — cấp %d" % [Chains.name_of(kind, tier), tier]
        var style := _panel(TILE_COLORS[mini(tier - 1, TILE_COLORS.size() - 1)], 8)
        if index == selected:
            style.set_border_width_all(3)
            style.border_color = Color("#fff1a6")
        cell.add_theme_stylebox_override("normal", style)
        cell.add_theme_stylebox_override("hover", style)

func _food_texture(kind: int) -> Texture2D:
    return Chains.icon(clampi(kind, 0, Chains.chain_count() - 1), 1)

func _food_texture_at(kind: int, tier: int) -> Texture2D:
    return Chains.icon(kind, tier)

func _cell_texture(index: int) -> Texture2D:
    return Chains.icon(board_kinds[index], board[index]) if board[index] > 0 else null

# ------------------------------------------------------------------ máy tạo

func _ensure_generators() -> void:
    for c in gens.ensure_layout(kitchen_level):
        if not gens.relocate_items_from(c, board, board_kinds):
            status_label.text = "Bàn đầy nên 1 món bị dọn để đặt máy mới."
    gens.mark_board(board)

func _tap_generator(index: int) -> void:
    var r: Dictionary = gens.tap(index, board, energy)
    if r.ok:
        board[r.slot] = r.tier
        board_kinds[r.slot] = r.kind
        energy -= r.energy_cost
        selected = -1
        _refresh()
        _save_game()
        fx.spawn_pop(cells[r.slot], Chains.icon(r.kind, r.tier))
        sfx.play("spawn")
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
    else:
        var a := selected
        selected = -1
        _do_move(a, index)
        return
    _refresh()

func _cell_get_drag_data(_position: Vector2, index: int) -> Variant:
    if board[index] <= 0 or gens.is_generator(index):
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
    if valid:
        fx.hover(cells[destination], _can_merge(source, destination))
    return valid

func _cell_drop_data(_position: Vector2, data: Variant, destination: int) -> void:
    var source := int(data["from"])
    if source < 0 or source >= CELL_COUNT or source == destination or board[source] <= 0 or gens.is_generator(destination):
        return
    fx.dropped()
    selected = -1
    _do_move(source, destination)

## Ghép / đổi chỗ / di chuyển kèm hiệu ứng + âm thanh (dùng chung cho kéo thả và chạm 2 ô).
func _do_move(source: int, destination: int) -> void:
    var merge := _can_merge(source, destination)
    var was_empty := board[destination] == 0
    var tex_moved := _cell_texture(source)
    var tex_other := _cell_texture(destination)
    _move_or_merge(source, destination)
    if merge:
        fx.merge_pop(cells[destination], _cell_texture(destination))
        sfx.play("merge")
        tut.notify("merge")
    elif was_empty:
        fx.move(cells[source], cells[destination], tex_moved)
        sfx.play("drop")
    else:
        fx.swap(cells[source], cells[destination], tex_moved, tex_other)
        sfx.play("drop")

func _can_merge(source: int, destination: int) -> bool:
    if source < 0 or source >= CELL_COUNT or destination < 0 or destination >= CELL_COUNT or source == destination:
        return false
    return Chains.can_merge(board_kinds[source], board[source], board_kinds[destination], board[destination])

func _move_or_merge(source: int, destination: int) -> void:
    if source < 0 or source >= CELL_COUNT or destination < 0 or destination >= CELL_COUNT or source == destination or board[source] <= 0:
        return
    if gens.is_generator(source) or gens.is_generator(destination):
        return
    if _can_merge(source, destination):
        var next: Dictionary = Chains.next_item(board_kinds[destination], board[destination])
        board[destination] = int(next["tier"])
        board[source] = 0
        board_kinds[source] = -1
        if energy < MAX_ENERGY:
            energy += 1
        coins += board[destination]
        status_label.text = "Ghép ra %s! +%d xu" % [Chains.name_of(board_kinds[destination], board[destination]), board[destination]]
    else:
        var temporary := board[destination]
        board[destination] = board[source]
        board[source] = temporary
        var temporary_kind := board_kinds[destination]
        board_kinds[destination] = board_kinds[source]
        board_kinds[source] = temporary_kind
        status_label.text = "Đã đổi vị trí."
    _refresh()
    _save_game()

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
    var reward := Chains.order_reward(kind, tier)
    board[source] = 0
    board_kinds[source] = -1
    coins += reward
    served += 1
    orders_on_level += 1
    order_tier = mini(2 + int(served / 3), 6)
    selected = -1
    sfx.play("coin")
    tut.notify("deliver")
    if orders_on_level >= ORDERS_PER_LEVEL:
        kitchen_level += 1
        orders_on_level = 0
        status_label.text = "Lên cấp bếp %d! Mở rương quà nhé." % kitchen_level
        chest.open(kitchen_level)
    else:
        status_label.text = "Giao %s thành công! +%d xu." % [Chains.name_of(kind, tier), reward]
    _refresh()
    _save_game()

func _on_item_sold(source: int, coins_gained: int) -> void:
    board[source] = 0
    board_kinds[source] = -1
    coins += coins_gained
    selected = -1
    sfx.play("coin")
    status_label.text = "Đã bán món, nhận %d xu." % coins_gained
    _refresh()
    _save_game()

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
    coins += int(r["coins"])
    energy = mini(energy + int(r["energy"]), ENERGY_CAP)
    _ensure_generators()
    for it in r["items"]:
        var slot: int = gens.nearest_empty(board, 24)
        if slot >= 0:
            board[slot] = int(it["tier"])
            board_kinds[slot] = int(it["kind"])
            fx.spawn_pop(cells[slot], Chains.icon(int(it["kind"]), int(it["tier"])))
        else:
            coins += Chains.sell_value(int(it["kind"]), int(it["tier"])) * 2
    sfx.play("gift")
    var opened := []
    for k in r["unlocked"]:
        opened.append(Chains.chain_name(int(k)))
    status_label.text = "Nhận quà cấp %d!%s" % [int(r["level"]), (" Mở chuỗi " + ", ".join(opened) + " và máy mới.") if not opened.is_empty() else ""]
    _refresh()
    _save_game()

# ------------------------------------------------------------------ lưu / nạp

func _save_game() -> void:
    last_energy_time = int(Time.get_unix_time_from_system())
    local_state_dirty = true
    _write_local_save()
    if network_service != null:
        network_service.save_state(client_id, _game_state())

func _game_state() -> Dictionary:
    var state := {"board": gens.board_for_save(board), "board_kinds": board_kinds, "energy": energy, "coins": coins, "served": served,
            "kitchen_level": kitchen_level, "orders_on_level": orders_on_level, "order_tier": order_tier,
            "energy_progress": energy_progress, "last_energy_time": last_energy_time, "generators": gens.get_state()}
    if orders != null:
        state["orders"] = orders.get_state()
    if chest != null:
        state["chests"] = chest.get_state()
    return state

func _write_local_save() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(_game_state()))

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
    coins = maxi(0, int(data.get("coins", 0)))
    served = maxi(0, int(data.get("served", 0)))
    kitchen_level = maxi(1, int(data.get("kitchen_level", 1)))
    orders_on_level = clampi(int(data.get("orders_on_level", 0)), 0, ORDERS_PER_LEVEL - 1)
    order_tier = clampi(int(data.get("order_tier", 2)), 2, 6)
    energy_progress = clampf(float(data.get("energy_progress", 0.0)), 0.0, ENERGY_REGEN_SECONDS - 1.0)
    last_energy_time = int(data.get("last_energy_time", 0))
    gens.set_state(data.get("generators"))
    return true

## Phần lưu của các module tạo sau _load_game (orders, chests): áp khi module đã có.
func _restore_module_state(data: Dictionary) -> void:
    if data.is_empty():
        return
    if orders != null and data.has("orders"):
        orders.set_state(data.get("orders"))
    if chest != null and data.has("chests"):
        chest.set_state(data.get("chests"))

func _apply_offline_energy() -> void:
    if last_energy_time <= 0:
        last_energy_time = int(Time.get_unix_time_from_system())
        return
    var now := int(Time.get_unix_time_from_system())
    var elapsed := maxi(0, now - last_energy_time)
    if energy < MAX_ENERGY:
        energy_progress += elapsed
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
    if not FileAccess.file_exists(SAVE_PATH):
        for index in [10, 16, 18, 30, 32, 38]:
            board[index] = 1
            board_kinds[index] = rng.randi_range(0, 2)
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var data: Variant = JSON.parse_string(file.get_as_text())
    if data is Dictionary and _apply_game_state(data):
        _pending_state = data
