extends Control
## Thú cưng đồng hành (acc2 21/12/2026). Một file quản lý tất cả: dữ liệu pet, mở khóa, cấp, chọn pet,
## con pet đi dạo trên khu nhà hàng, và bảng "Thú cưng".
## Lưu trong save qua town.get_state()["pet"] = {"sel": id, "xp": {id: xp}} (server chấp nhận khóa thêm trong "build").
##
## ===== DỮ LIỆU PET (thêm pet mới: thêm 1 dòng + 4 ảnh assets/pets/<id>_ngoi|di|ngu|vay.png) =====
const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên

const PET_DATA := [
    {"id": "meo_tam", "name": "Mi Mi", "kind": "Mèo tam thể", "unlock": 1},
    {"id": "meo_chuot", "name": "Chuột", "kind": "Mèo tam thể xám", "unlock": 2},
    {"id": "meo_den", "name": "Mì", "kind": "Mèo đen", "unlock": 3},
    {"id": "meo_gao", "name": "Gạo", "kind": "Mèo tam thể cam", "unlock": 4},
    {"id": "meo_vang", "name": "Vằn", "kind": "Mèo vàng", "unlock": 5},
    {"id": "meo_xoai", "name": "Xoài", "kind": "Mèo vằn xám cam", "unlock": 6},
    {"id": "cho", "name": "Lu Lu", "kind": "Chó con", "unlock": 8},
    {"id": "meo_maymay", "name": "Mây Mây", "kind": "Mèo đen trắng", "unlock": 10},
    {"id": "tho", "name": "Bông", "kind": "Thỏ trắng", "unlock": 12},
]
const XP_PER_LEVEL := 10      # mỗi đơn giao xong khi pet đang đồng hành = +1 kinh nghiệm
const MAX_LEVEL := 5
const WALK_SPEED := 1.3       # ô lưới / giây
const AREA := Rect2(0.6, 3.0, 7.0, 5.4)   # vùng pet đi dạo (ô lưới của khu đang xây, phía trước công trình)

## Phụ việc (0.9.0): lâu lâu pet tha về 1 món quà, hiện 🎁 trên đầu, chạm để nhận. Mèo = nguyên liệu, chó = xu, thỏ = rau củ.
const HELP_BASE := 660        # giây giữa 2 lần ở cấp 1; mỗi cấp pet nhanh hơn HELP_STEP giây
const HELP_STEP := 75

signal message(text: String)
signal helped(what: String, amount: int)   # what: "item" / "coin" / "veg"

var scene: Control            # TownScene (để đổi tọa độ lưới -> màn hình)
var game: Node
var selected := "meo_tam"
var xp := {}
var help_at := 0              # giờ (unix) pet có quà; 0 = chưa hẹn
var _gift: Label

var _btn: TextureButton
var _g := Vector2(3.0, 7.0)   # vị trí pet (ô lưới)
var _target := Vector2(3.0, 7.0)
var _state := "ngoi"
var _timer := 2.0
var _t := 0.0
var _flip := false
var _rng := RandomNumberGenerator.new()
var _tex := {}
var _panel: Control


func _ready() -> void:
    _rng.randomize()
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _btn = TextureButton.new()
    _btn.ignore_texture_size = true
    _btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    _btn.pressed.connect(_on_pet_tapped)
    add_child(_btn)
    _gift = Label.new()
    _gift.text = "🎁"
    _gift.visible = false
    _gift.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _gift.add_theme_font_size_override("font_size", 30)
    add_child(_gift)


# ------------------------------------------------------------------ dữ liệu

func get_state() -> Dictionary:
    return {"sel": selected, "xp": xp, "help": help_at}


func set_state(s: Variant) -> void:
    if s is Dictionary:
        var d := s as Dictionary
        var sel := String(d.get("sel", "meo_tam"))
        if _find(sel) >= 0:
            selected = sel
        var h: Variant = d.get("help", 0)
        help_at = maxi(0, int(h)) if h is int or h is float else 0
        var x: Variant = d.get("xp", {})
        if x is Dictionary:
            xp = {}
            for k in (x as Dictionary).keys():
                if _find(String(k)) >= 0:
                    xp[String(k)] = clampi(int((x as Dictionary)[k]), 0, XP_PER_LEVEL * MAX_LEVEL)
    _refresh_panel()


func _find(id: String) -> int:
    for i in PET_DATA.size():
        if PET_DATA[i]["id"] == id:
            return i
    return -1


func kitchen_level() -> int:
    return int(game.get("kitchen_level")) if game != null else 1


func is_unlocked(id: String) -> bool:
    var i := _find(id)
    return i >= 0 and kitchen_level() >= int(PET_DATA[i]["unlock"])


func level_of(id: String) -> int:
    return mini(MAX_LEVEL, 1 + int(float(int(xp.get(id, 0))) / XP_PER_LEVEL))


func pet_name(id: String) -> String:
    var i := _find(id)
    return String(PET_DATA[i]["name"]) if i >= 0 else ""


func help_wait() -> int:
    return HELP_BASE - (level_of(selected) - 1) * HELP_STEP


## Có quà chờ nhận. Lần đầu hoặc đồng hồ bị chỉnh lùi thì hẹn lại, không cho quà ngay.
func help_ready(now := int(Time.get_unix_time_from_system())) -> bool:
    if help_at <= 0 or help_at - now > HELP_BASE:
        help_at = now + help_wait()
    return now >= help_at


func take_help() -> bool:
    if not help_ready():
        return false
    help_at = int(Time.get_unix_time_from_system()) + help_wait()   # hẹn lần sau TRƯỚC khi phát quà
    var lv := level_of(selected)
    match selected:
        "cho":
            helped.emit("coin", 10 + lv * 5)
        "tho":
            helped.emit("veg", 2 if lv < 4 else 3)
        _:
            helped.emit("item", 1 if lv < 3 else 2)
    return true


## Gọi khi giao xong 1 đơn: pet đồng hành +1 kinh nghiệm. Trả về true nếu vừa lên cấp.
func gain_xp() -> bool:
    var before := level_of(selected)
    xp[selected] = mini(int(xp.get(selected, 0)) + 1, XP_PER_LEVEL * MAX_LEVEL)
    var up := level_of(selected) > before
    if up:
        _set_state("vay", 2.0)
        message.emit("%s lên cấp %d! 🎉" % [pet_name(selected), level_of(selected)])
    return up


func select(id: String) -> bool:
    if not is_unlocked(id):
        return false
    selected = id
    _set_state("vay", 1.6)
    _refresh_panel()
    if game != null and game.has_method("_save_game"):
        game.call("_save_game")
    return true


func tex(id: String, pose: String) -> Texture2D:
    var path := "res://assets/pets/%s_%s.png" % [id, pose]
    if not _tex.has(path):
        _tex[path] = load(path) if ResourceLoader.exists(path) else null
    return _tex[path]


# ------------------------------------------------------------------ pet đi dạo

func _set_state(s: String, time: float) -> void:
    _state = s
    _timer = time
    _t = 0.0


func _pick_next() -> void:
    var r := _rng.randf()
    if r < 0.55:
        _target = Vector2(_rng.randf_range(AREA.position.x, AREA.end.x), _rng.randf_range(AREA.position.y, AREA.end.y))
        _set_state("di", 8.0)
    elif r < 0.85:
        _set_state("ngoi", _rng.randf_range(3.0, 6.0))
    else:
        _set_state("ngu", _rng.randf_range(6.0, 10.0))


func _process(delta: float) -> void:
    if scene == null or not is_visible_in_tree():
        return
    _t += delta
    _timer -= delta
    if _state == "di":
        var d := _target - _g
        var step := WALK_SPEED * delta
        if d.length() <= step:
            _g = _target
            _set_state("ngoi", _rng.randf_range(2.0, 4.0))
        else:
            _g += d.normalized() * step
            # hướng trên màn hình: x màn hình = gx - gy
            var sx := d.x - d.y
            if absf(sx) > 0.05:
                _flip = sx < 0.0
    elif _timer <= 0.0:
        _pick_next()
    _place()


func _place() -> void:
    var s: float = float(scene.get("_s"))
    # pet đi dạo ở lô đất của khu đang xây
    var plots: Array = scene.get("PLOT_POS")
    var off: Vector2 = plots[clampi(int(scene.get("area")), 0, plots.size() - 1)]
    var base: Vector2 = scene.call("_iso", _g.x + off.x, _g.y + off.y)
    var sz := Vector2(s * 1.9, s * 1.9)
    var pose := _state
    var t := tex(selected, pose)
    if t == null:
        t = tex(selected, "ngoi")
    _btn.texture_normal = t
    _btn.flip_h = _flip
    # cử động nhẹ theo trạng thái: bước đi nhún, ngồi vẫy đuôi (lắc nhẹ), ngủ thở
    var bob := 0.0
    var rot := 0.0
    var sc := Vector2.ONE
    match _state:
        "di":
            bob = absf(sin(_t * 9.0)) * s * 0.12
        "ngoi":
            rot = sin(_t * 3.2) * 0.04
            # chớp mắt giả: nén dọc rất nhanh mỗi ~3 giây
            if fmod(_t, 3.1) < 0.09:
                sc = Vector2(1.03, 0.95)
        "ngu":
            sc = Vector2(1.0 + sin(_t * 1.6) * 0.02, 1.0 - sin(_t * 1.6) * 0.02)
        "vay":
            bob = absf(sin(_t * 6.0)) * s * 0.18
    _btn.size = sz
    _btn.pivot_offset = Vector2(sz.x * 0.5, sz.y)
    _btn.position = base - Vector2(sz.x * 0.5, sz.y * 0.92 + bob)
    _btn.rotation = rot
    _btn.scale = sc
    _gift.visible = help_ready()
    _gift.position = _btn.position + Vector2(sz.x * 0.5 - 20.0, -34.0 + sin(_t * 4.0) * 4.0)


func _on_pet_tapped() -> void:
    _set_state("vay", 1.8)
    if take_help():
        return
    var nm := pet_name(selected)
    var lines := ["Nhi Anh xoa đầu %s 💗", "%s dụi đầu vào chân Nhi Anh 💕", "Nhi Anh ôm %s một cái thật chặt 🥰", "%s vẫy chào mẹ nè 👋"]
    message.emit(Vai.t(lines[_rng.randi() % lines.size()]) % nm)
    for i in 3:
        var h := Label.new()
        h.text = "💗"
        h.add_theme_font_size_override("font_size", 18 + i * 4)
        h.mouse_filter = Control.MOUSE_FILTER_IGNORE
        h.position = _btn.position + Vector2(_btn.size.x * (0.2 + i * 0.3), 0)
        add_child(h)
        var tw := h.create_tween()
        tw.tween_interval(i * 0.15)
        tw.tween_property(h, "position:y", h.position.y - 50.0, 0.9)
        tw.parallel().tween_property(h, "modulate:a", 0.0, 0.9)
        tw.tween_callback(h.queue_free)


# ------------------------------------------------------------------ bảng Thú cưng

func open_panel() -> void:
    if _panel != null and is_instance_valid(_panel):
        _panel.queue_free()
    _panel = _build_panel()
    get_parent().add_child(_panel)


func _refresh_panel() -> void:
    if _panel != null and is_instance_valid(_panel) and _panel.visible:
        open_panel()


func _build_panel() -> Control:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.5)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(center)
    var panel := PanelContainer.new()
    var vw := get_viewport().get_visible_rect().size.x
    panel.custom_minimum_size = Vector2(clampf(vw * 0.92, 280.0, 460.0), 0)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#fff8ec")
    sb.border_color = Color("#f2b56b")
    sb.set_border_width_all(4)
    sb.set_corner_radius_all(24)
    sb.shadow_color = Color(0, 0, 0, 0.25)
    sb.shadow_size = 12
    for side in ["content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
        sb.set(side, 14)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    var head := Label.new()
    head.text = "🐾 Thú cưng của bé"
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_theme_font_size_override("font_size", 22)
    head.add_theme_color_override("font_color", Color("#8a4a12"))
    box.add_child(head)
    var sub := Label.new()
    sub.text = "Pet đồng hành theo bé ở nhà hàng. Mỗi đơn giao xong pet thêm kinh nghiệm.\nThấy 🎁 trên đầu pet thì chạm để nhận quà. Pet cấp cao tìm quà nhanh hơn."
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size", 13)
    sub.add_theme_color_override("font_color", Color("#9a7550"))
    box.add_child(sub)
    var grid := GridContainer.new()
    grid.columns = 2 if vw < 420 else 3
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    box.add_child(grid)
    for p in PET_DATA:
        grid.add_child(_card(p))
    var close := Button.new()
    close.text = "Đóng"
    close.custom_minimum_size = Vector2(0, 44)
    close.add_theme_font_size_override("font_size", 17)
    close.pressed.connect(func() -> void: root.queue_free())
    box.add_child(close)
    return root


func _card(p: Dictionary) -> Control:
    var id := String(p["id"])
    var unlocked := is_unlocked(id)
    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var cs := StyleBoxFlat.new()
    cs.bg_color = Color("#ffe9c7") if id == selected else (Color("#ffffff") if unlocked else Color("#eee6da"))
    cs.border_color = Color("#ff9f43") if id == selected else Color("#e7d3b5")
    cs.set_border_width_all(3 if id == selected else 2)
    cs.set_corner_radius_all(16)
    for side in ["content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
        cs.set(side, 6)
    card.add_theme_stylebox_override("panel", cs)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 2)
    card.add_child(v)
    var img := TextureRect.new()
    img.texture = tex(id, "vay" if id == selected else "ngoi")
    img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    img.custom_minimum_size = Vector2(0, 86)
    if not unlocked:
        img.modulate = Color(0.25, 0.22, 0.2, 0.75)   # bóng đen = chưa mở
    v.add_child(img)
    var nm := Label.new()
    nm.text = "%s · %s" % [p["name"], p["kind"]] if unlocked else "???"
    nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    nm.add_theme_font_size_override("font_size", 13)
    nm.add_theme_color_override("font_color", Color("#5a3a1a"))
    v.add_child(nm)
    var info := Label.new()
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.add_theme_font_size_override("font_size", 12)
    info.add_theme_color_override("font_color", Color("#9a7550"))
    if unlocked:
        var lv := level_of(id)
        info.text = "Cấp %d%s" % [lv, "" if lv >= MAX_LEVEL else "  (%d/%d)" % [int(xp.get(id, 0)) % XP_PER_LEVEL, XP_PER_LEVEL]]
    else:
        info.text = "🔒 Mở ở bếp cấp %d" % int(p["unlock"])
    v.add_child(info)
    var b := Button.new()
    b.custom_minimum_size = Vector2(0, 34)
    b.add_theme_font_size_override("font_size", 13)
    if id == selected:
        b.text = "Đang đồng hành"
        b.disabled = true
    elif unlocked:
        b.text = "Chọn đồng hành"
        b.pressed.connect(func() -> void: select(id))
    else:
        b.text = "Chưa mở"
        b.disabled = true
    v.add_child(b)
    return card
