extends CanvasLayer
## Cửa hàng quà năng lượng (Claude viết, file riêng). KHÔNG phải tiền thật: bấm gói -> gửi lệnh lên máy chủ Bếp Nhỏ
## (POST /api/v1/shop/claim) -> máy chủ luôn duyệt -> cộng năng lượng/xu. Mỗi lần bấm có grant_id riêng, máy chủ trả
## lại cùng grant_id nên mạng lag / bấm 2 lần không cộng trùng.
##
## Gắn (xem README_SHOP_PANEL.md):
##   var shop = preload("res://shop_panel.gd").new(); add_child(shop)
##   shop.setup(client_id)
##   shop.granted.connect(_on_shop_granted)    # (energy_add, coins_add) -> cộng vào game, _refresh, _save_game
##   nút "QUÀ" trong giao diện gọi shop.open()

signal granted(grant_id: String, energy_add: int, coins_add: int)
signal update_failed(message: String)
## true = chồng kiệt sức (hết hạn mức 2 giờ), false = hồi sức lại
signal tired_changed(tired: bool)

## ===== HẠN MỨC (máy chủ quyết, đây chỉ để hiện sẵn khi chưa hỏi được máy chủ) =====
const LIMIT_COINS := 4000
const LIMIT_ENERGY := 1000
const QUOTA_PATH := "user://bep_nho_chong_suc.json"
var coins_left := LIMIT_COINS
var energy_left := LIMIT_ENERGY
var reset_at := 0          # giờ máy chủ (unix) chồng hồi sức; 0 = chưa dùng gì trong 2 giờ này
var _skew := 0             # giờ máy chủ - giờ máy
var _was_tired := false
var _qtick := 0.0
var _http_status: HTTPRequest

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const SERVER_URL := "https://116.118.3.75:8301"
const TLS_CERT_PATH := "res://server_cert.pem"
const PENDING_PATH := "user://bep_nho_shop_pending.json"
const PACKS := [
    {"id": "energy_100", "title": "100 năng lượng", "label": "Bóc lột chồng 100 năng lượng", "energy": 100, "coins": 0, "color": Color("#f1b85b")},
    {"id": "energy_200", "title": "200 năng lượng", "label": "Bóc lột chồng 200 năng lượng", "energy": 200, "coins": 0, "color": Color("#f08a5d")},
    {"id": "coins_500", "title": "500 xu", "label": "Bóc lột chồng 500 xu", "energy": 0, "coins": 500, "color": Color("#8fd19e")},
]

var _client_id := ""
var _http: HTTPRequest
var _busy := false
var _tls_ready := false
var _pending := {}            # grant_id -> pack
var _root: Control
var _status: Label
var _buttons: Array[Button] = []

func _init() -> void:
    layer = 20

func _ready() -> void:
    _http = HTTPRequest.new()
    _http.timeout = 15.0
    _http.request_completed.connect(_on_done)
    add_child(_http)
    var cert := X509Certificate.new()
    var cert_error := cert.load(Vai.cert(TLS_CERT_PATH))
    if cert_error == OK:
        _http.set_tls_options(TLSOptions.client(cert))
        _tls_ready = true
    else:
        push_error("shop_panel: không tải được %s (mã %d)." % [Vai.cert(TLS_CERT_PATH), cert_error])
    _http_status = HTTPRequest.new()
    _http_status.timeout = 15.0
    _http_status.request_completed.connect(_on_status)
    add_child(_http_status)
    if _tls_ready:
        _http_status.set_tls_options(TLSOptions.client(cert))
    _build()
    _root.visible = false
    _load_pending()
    _load_quota()
    if not _tls_ready:
        _status.text = "Thiếu chứng chỉ máy chủ"
        call_deferred("_report_missing_certificate")

func _report_missing_certificate() -> void:
    update_failed.emit("Thiếu chứng chỉ máy chủ")

func setup(client_id: String) -> void:
    _client_id = client_id
    request_status()
    if not _pending.is_empty():
        call_deferred("_retry_pending")

func open() -> void:
    _status.text = Vai.t("Miễn phí · chồng lo hết, chọn một gói") if _tls_ready else "Thiếu chứng chỉ máy chủ"
    _show_quota()
    request_status()
    _root.visible = true
    var panel: Control = _root.get_child(1)
    panel.pivot_offset = panel.size / 2
    panel.scale = Vector2.ONE * 0.85
    panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close() -> void:
    _root.visible = false

## Gửi yêu cầu nhận gói (gọi từ nút). Trả false nếu đang bận / thiếu client_id.
var _chong_fx: Control

func claim(pack_id: String) -> bool:
    var want := _find(pack_id)
    if not want.is_empty() and _pending.is_empty() and (int(want["energy"]) > energy_left or int(want["coins"]) > coins_left):
        _show_quota()
        _pop_label(Vai.t("Chồng kiệt sức 😵"))
        return false
    if _chong_fx != null:
        _chong_fx.call("level_up" if Vai.la_ba() else "cry")   # chồng khóc mỗi lần bị bóc lột (bấm liên tục thì chạy lại)
    if not _tls_ready:
        _status.text = "Thiếu chứng chỉ máy chủ"
        update_failed.emit("Thiếu chứng chỉ máy chủ")
        return false
    if _busy or _client_id.is_empty():
        return false
    var pack := _find(pack_id)
    if pack.is_empty():
        return false
    var grant_id := ""
    if not _pending.is_empty():
        grant_id = str(_pending.keys()[0])
        pack = _pending[grant_id]
    else:
        grant_id = _new_grant_id()
        _pending[grant_id] = pack
        if not _write_pending():
            _pending.clear()
            _status.text = "Không lưu được, thử lại nhé."
            return false
    var body := JSON.stringify({"client_id": _client_id, "pack": pack["id"], "grant_id": grant_id})
    var err := _http.request(Vai.server(SERVER_URL) + "/api/v1/shop/claim", PackedStringArray(["Content-Type: application/json"]),
            HTTPClient.METHOD_POST, body)
    if err != OK:
        _status.text = "Không gửi được yêu cầu, thử lại nhé."
        return false
    _busy = true
    _set_buttons(false)
    _status.text = Vai.t("Đang bóc lột chồng...")
    return true

func _on_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
    _busy = false
    _set_buttons(true)
    if result != HTTPRequest.RESULT_SUCCESS or code != 200:
        _status.text = "Chưa kết nối được máy chủ (mã %d). Thử lại sau." % code
        return
    var data: Variant = JSON.parse_string(body.get_string_from_utf8())
    if data is Dictionary:
        _read_quota(data)
    if data is Dictionary and str(data.get("error", "")) == "tired":
        # hết hạn mức: bỏ gói đang chờ (không thử lại mãi), báo kiệt sức
        var tg := str(data.get("grant_id", ""))
        if _pending.has(tg):
            _pending.erase(tg)
            _write_pending()
        _show_quota()
        _pop_label(Vai.t("Chồng kiệt sức 😵"))
        return
    if not (data is Dictionary) or not bool(data.get("ok", false)):
        _status.text = "Máy chủ chưa duyệt gói này."
        return
    var gid := str(data.get("grant_id", ""))
    if not _pending.has(gid):
        _status.text = "Gói này đã nhận rồi."
        return
    var pack: Dictionary = _pending[gid]
    var e := int(data.get("energy_add", pack["energy"]))
    var c := int(data.get("coins_add", pack["coins"]))
    granted.emit(gid, e, c)
    _status.text = Vai.t("Đã bóc lột chồng %s!") % pack["title"]
    _show_quota(false)
    _pop_label("+" + pack["title"])

## Chỉ xoá grant sau khi main đã lưu phần thưởng và grant_id trong save game.
func acknowledge_grant(grant_id: String) -> void:
    if _pending.has(grant_id):
        _pending.erase(grant_id)
        _write_pending()

func _retry_pending() -> void:
    if _pending.is_empty() or _busy:
        return
    var p: Dictionary = _pending.values()[0]
    claim(str(p["id"]))

func _write_pending() -> bool:
    if _pending.is_empty():
        if FileAccess.file_exists(PENDING_PATH):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PENDING_PATH))
        return true
    var file := FileAccess.open(PENDING_PATH, FileAccess.WRITE)
    if file == null:
        return false
    var gid: String = str(_pending.keys()[0])
    file.store_string(JSON.stringify({"grant_id": gid, "pack_id": _pending[gid]["id"]}))
    file.flush()
    var ok := file.get_error() == OK
    file.close()
    return ok

func _load_pending() -> void:
    if not FileAccess.file_exists(PENDING_PATH):
        return
    var file := FileAccess.open(PENDING_PATH, FileAccess.READ)
    if file == null:
        return
    var data: Variant = JSON.parse_string(file.get_as_text())
    if not (data is Dictionary):
        return
    var gid := str(data.get("grant_id", ""))
    var pack := _find(str(data.get("pack_id", "")))
    if gid.length() == 32 and not pack.is_empty():
        _pending[gid] = pack

# ------------------------------------------------------------------ giao diện

func _build() -> void:
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(ev):
        if ev is InputEventMouseButton and ev.pressed:
            close())
    _root.add_child(dim)
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.custom_minimum_size = Vector2(340, 0)
    panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    panel.grow_vertical = Control.GROW_DIRECTION_BOTH
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#22324a")
    sb.set_corner_radius_all(16)
    sb.border_color = Color("#ffe4a3")
    sb.set_border_width_all(2)
    sb.content_margin_left = 16
    sb.content_margin_right = 16
    sb.content_margin_top = 14
    sb.content_margin_bottom = 14
    panel.add_theme_stylebox_override("panel", sb)
    _root.add_child(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    panel.add_child(box)
    var title := Label.new()
    title.text = Vai.t("CHỒNG")
    # ảnh "Chồng" (nam trẻ đẹp trai, tự vẽ: assets/chong.svg) — chủ yêu cầu 21/12
    var av := TextureRect.new()
    av.texture = load(Vai.anh_ban_doi())
    av.custom_minimum_size = Vector2(96, 96)
    av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    box.add_child(av)
    _chong_fx = preload("res://avatar_fx.gd").attach(av)   # nhún/chớp; bóc lột -> khóc
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color("#ffe4a3"))
    box.add_child(title)
    for p in PACKS:
        var b := Button.new()
        b.text = Vai.t(str(p.get("label", "Nhận " + str(p["title"]))))
        b.custom_minimum_size.y = 50
        b.add_theme_font_size_override("font_size", 16)
        b.add_theme_color_override("font_color", Color("#241a12"))
        var bs := StyleBoxFlat.new()
        bs.bg_color = p["color"]
        bs.set_corner_radius_all(12)
        b.add_theme_stylebox_override("normal", bs)
        var bh := bs.duplicate()
        bh.bg_color = (p["color"] as Color).lightened(0.12)
        b.add_theme_stylebox_override("hover", bh)
        b.pressed.connect(claim.bind(p["id"]))
        box.add_child(b)
        _buttons.append(b)
    _status = Label.new()
    _status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _status.add_theme_font_size_override("font_size", 12)
    _status.add_theme_color_override("font_color", Color("#a8bac7"))
    box.add_child(_status)
    var close_b := Button.new()
    close_b.text = "ĐÓNG"
    close_b.flat = true
    close_b.add_theme_color_override("font_color", Color("#9bb6c6"))
    close_b.pressed.connect(close)
    box.add_child(close_b)

func _set_buttons(on: bool) -> void:
    for i in _buttons.size():
        var p: Dictionary = PACKS[i]
        var fits := int(p["energy"]) <= energy_left and int(p["coins"]) <= coins_left
        _buttons[i].disabled = not on or not fits

# ------------------------------------------------------------------ hạn mức 2 giờ

func server_now() -> int:
    return int(Time.get_unix_time_from_system()) + _skew

func is_tired() -> bool:
    var min_e := 999999
    var min_c := 999999
    for p in PACKS:
        if int(p["energy"]) > 0:
            min_e = mini(min_e, int(p["energy"]))
        if int(p["coins"]) > 0:
            min_c = mini(min_c, int(p["coins"]))
    return reset_at > server_now() and energy_left < min_e and coins_left < min_c

func request_status() -> void:
    if not _tls_ready or _client_id.is_empty() or _http_status.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
        return
    _http_status.request(Vai.server(SERVER_URL) + "/api/v1/shop/status", PackedStringArray(["Content-Type: application/json"]),
            HTTPClient.METHOD_POST, JSON.stringify({"client_id": _client_id}))

func _on_status(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
    if result != HTTPRequest.RESULT_SUCCESS or code != 200:
        return
    var data: Variant = JSON.parse_string(body.get_string_from_utf8())
    if data is Dictionary:
        _read_quota(data)
        _show_quota(false)

func _read_quota(d: Dictionary) -> void:
    if not d.has("coins_left"):
        return
    if d.has("now"):
        _skew = int(d["now"]) - int(Time.get_unix_time_from_system())
    coins_left = clampi(int(d["coins_left"]), 0, LIMIT_COINS * 10)
    energy_left = clampi(int(d["energy_left"]), 0, LIMIT_ENERGY * 10)
    reset_at = int(d.get("reset_at", 0))
    _save_quota()
    _emit_tired()

func _emit_tired() -> void:
    var t := is_tired()
    if t != _was_tired:
        _was_tired = t
        tired_changed.emit(t)

## Chữ dưới các nút: còn bao nhiêu / bao lâu nữa hồi sức.
func _show_quota(overwrite_status: bool = true) -> void:
    _set_buttons(not _busy)
    if _status == null:
        return
    var left := maxi(0, reset_at - server_now())
    var hm := "%d giờ %02d phút" % [int(float(left) / 3600.0), int(float(left % 3600) / 60.0)]
    if is_tired():
        _status.text = Vai.t("😵 Chồng đã kiệt sức rồi! Hồi sức sau %s.") % hm
    elif overwrite_status or reset_at > 0:
        _status.text = Vai.t("Chồng còn sức: %d xu · %d năng lượng") % [coins_left, energy_left] + ((" · hồi đủ sau " + hm) if reset_at > 0 else "")

func _process(delta: float) -> void:
    _qtick += delta
    if _qtick < 1.0:
        return
    _qtick = 0.0
    if reset_at > 0 and server_now() >= reset_at:
        # hết 2 giờ: chồng hồi đủ sức
        reset_at = 0
        coins_left = LIMIT_COINS
        energy_left = LIMIT_ENERGY
        _save_quota()
        request_status()
    _emit_tired()
    if _root != null and _root.visible and not _busy:
        _show_quota(false)

func _save_quota() -> void:
    var f := FileAccess.open(QUOTA_PATH, FileAccess.WRITE)
    if f != null:
        f.store_string(JSON.stringify({"coins_left": coins_left, "energy_left": energy_left, "reset_at": reset_at, "skew": _skew}))

func _load_quota() -> void:
    if not FileAccess.file_exists(QUOTA_PATH):
        return
    var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUOTA_PATH))
    if d is Dictionary:
        _skew = int((d as Dictionary).get("skew", 0))
        coins_left = int((d as Dictionary).get("coins_left", LIMIT_COINS))
        energy_left = int((d as Dictionary).get("energy_left", LIMIT_ENERGY))
        reset_at = int((d as Dictionary).get("reset_at", 0))
        if reset_at > 0 and server_now() >= reset_at:
            reset_at = 0
            coins_left = LIMIT_COINS
            energy_left = LIMIT_ENERGY
    call_deferred("_emit_tired")

func avatar() -> Control:
    return _chong_fx.get_parent() as Control if _chong_fx != null else null

func _pop_label(text: String) -> void:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", 26)
    l.add_theme_color_override("font_color", Color("#8dffb0"))
    var vp := _root.get_viewport_rect().size
    l.position = Vector2(vp.x / 2 - 110, vp.y / 2 - 170)
    _root.add_child(l)
    var t := l.create_tween().set_parallel()
    t.tween_property(l, "position:y", l.position.y - 50, 0.9).set_ease(Tween.EASE_OUT)
    t.tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
    t.chain().tween_callback(l.queue_free)

func _find(pack_id: String) -> Dictionary:
    for p in PACKS:
        if p["id"] == pack_id:
            return p
    return {}

func _new_grant_id() -> String:
    var c := Crypto.new()
    return c.generate_random_bytes(16).hex_encode()
