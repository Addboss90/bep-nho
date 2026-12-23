extends CanvasLayer
## Hộp cơm để dành (1-c 23/12/2026): đi vắng từ 30 phút trở lên thì bếp để phần, đầy dần tới 8 tiếng.
## Mở game lại thì hiện 1 hộp, bấm 1 nút nhận năng lượng + xu, vắng từ 4 tiếng có thêm 1 món vào đống quà.
## Hộp chưa bấm nhận thì không mất, lần sau mở game hiện lại; không cộng chồng (giữ hộp lớn hơn).
## Lưu: {"t": lúc cuối có mặt (giây), "cho": {} hoặc {"e","c","mon":[chuỗi, cấp] hoặc [],"phut"}}.
##
## Gắn (gan.py làm sẵn): thêm vào _extra_modules, nối rewarded, gọi tro_lai() khi NOTIFICATION_APPLICATION_RESUMED.

signal rewarded(energy: int, coins: int, mon: Array)

const Chains := preload("res://merge_chains.gd")
const Khung := preload("res://bang.gd")
const HINH := "res://assets/hop_com.png"
const IT_NHAT := 30 * 60
const DAY := 8 * 60 * 60
const CO_MON := 4 * 60 * 60
const NL_IT := 5
const NL_NHIEU := 60
const XU_NHIEU := 80
const XU_CAP := 2          # thêm mỗi cấp bếp, tối đa cấp 25
const LECH := 2 * 86400    # đồng hồ từng bị chỉnh tới tương lai quá mức này thì tính lại từ đầu

var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())   # bài thử thay bằng giờ giả
var t := 0
var cho := {}
var _game: Node
var _moc := 0              # đã tính vắng mặt tới lúc này (nạp lại bản lưu cũ từ máy chủ cũng không cộng lần 2)
var _hien := false         # lần mở game này đã hiện hộp
var _root: Control
var _rng := RandomNumberGenerator.new()


func _init() -> void:
    layer = 23
    _rng.randomize()


func setup(game: Node) -> void:
    _game = game
    var h := Timer.new()
    h.wait_time = 0.7
    h.autostart = true
    h.timeout.connect(_ngo)
    add_child(h)


# ------------------------------------------------------------------ luật

static func phan(vang: int, cap: int) -> Dictionary:
    if vang < IT_NHAT:
        return {}
    var f := minf(float(vang) / DAY, 1.0)
    return {"e": roundi(lerpf(NL_IT, NL_NHIEU, f)), "c": roundi((XU_NHIEU + XU_CAP * mini(cap, 25)) * f), "mon": [], "phut": int(mini(vang, 7 * 86400) / 60.0)}


func _tinh(tu: int) -> void:
    var now := int(clock.call())
    var dau := maxi(tu, _moc)
    _moc = maxi(_moc, now)
    t = maxi(now, tu) if tu - now < LECH else now
    if tu <= 0 or now <= dau:
        return
    var moi := phan(now - dau, int(_game.kitchen_level))
    if moi.is_empty():
        return
    _hien = false
    if not cho.is_empty() and int(cho["e"]) >= int(moi["e"]):
        return
    if now - dau >= CO_MON:
        var k: Array = Chains.unlocked_kinds(int(_game.kitchen_level))
        var cap := 3 if now - dau >= DAY else 2
        if not k.is_empty():
            var kind := int(k[_rng.randi_range(0, k.size() - 1)])
            if Chains.valid(kind, cap):
                moi["mon"] = [kind, cap]
    cho = moi


## Gọi khi app hiện lại sau khi bị ẩn.
func tro_lai() -> void:
    _tinh(t)


func get_state() -> Dictionary:
    var now := int(clock.call())
    if now > t:
        t = now
    _moc = maxi(_moc, now)
    return {"t": t, "cho": cho.duplicate(true)}


func set_state(v: Variant) -> void:
    if not (v is Dictionary):
        return
    cho = _doc((v as Dictionary).get("cho"))
    _tinh(_so((v as Dictionary).get("t")))


static func _so(v: Variant) -> int:
    if (v is int or v is float) and is_finite(float(v)) and absf(float(v)) < 1e11:
        return maxi(0, int(v))
    return 0


static func _doc(v: Variant) -> Dictionary:
    if not (v is Dictionary) or (v as Dictionary).is_empty():
        return {}
    var d: Dictionary = v
    var e := clampi(_so(d.get("e")), 0, NL_NHIEU)
    if e < NL_IT:
        return {}
    var m: Variant = d.get("mon")
    var mon: Array = []
    if m is Array and (m as Array).size() == 2 and Chains.valid(_so(m[0]), _so(m[1])) and _so(m[1]) in [2, 3]:
        mon = [_so(m[0]), _so(m[1])]
    return {"e": e, "c": clampi(_so(d.get("c")), 0, XU_NHIEU + XU_CAP * 25), "mon": mon, "phut": _so(d.get("phut"))}


func nhan() -> bool:
    if cho.is_empty():
        close()
        return false
    var d := cho
    cho = {}   # xoá trước khi phát: bấm dồn không nhận 2 lần
    close()
    rewarded.emit(int(d["e"]), int(d["c"]), d["mon"])
    return true


# ------------------------------------------------------------------ hiện

## Đợi tới lúc rảnh: đang ở màn nhà hàng, xong màn mở đầu + hướng dẫn, không có bảng nào đang mở.
func _ngo() -> void:
    if _hien or cho.is_empty() or is_open() or _game == null:
        return
    var g := _game
    if g.town == null or not g.town.is_open() or (is_instance_valid(g.intro) and not g.intro.is_done()) or (g.tut != null and g.tut.is_active()):
        return
    if g.rest_reminder != null and g.rest_reminder.is_showing():
        return
    for m in [g.wheel, g.settings, g.book, g.weekly, g.shop, g.chest, g.area_map, g.guests, g.party, g.event, g.decor, g.album, g.inside]:
        if m != null and m.has_method("is_open") and m.is_open():
            return
    open()


func is_open() -> bool:
    return _root != null and is_instance_valid(_root)


func close() -> void:
    if is_open():
        _root.queue_free()
    _root = null


static func gio(phut: int) -> String:
    if phut >= 24 * 60:
        return "%d ngày" % int(phut / 1440.0)
    if phut >= 60:
        return "%d tiếng" % int(phut / 60.0) + (" %d phút" % (phut % 60) if phut % 60 > 0 else "")
    return "%d phút" % phut


func open() -> void:
    if is_open() or cho.is_empty():
        return
    _hien = true
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_root)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.6)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(400, 0)
    var sb: StyleBoxFlat = Khung.box(Color("#fbf1dc"), 26, 20)
    sb.border_color = Color("#f0a040")
    sb.set_border_width_all(6)
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 10)
    panel.add_child(v)
    v.add_child(Khung.label("Hộp cơm để dành", 28, Khung.TEAL))
    var pic := TextureRect.new()
    pic.custom_minimum_size = Vector2(0, 190)
    pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    if ResourceLoader.exists(HINH):
        pic.texture = load(HINH)
    v.add_child(pic)
    v.add_child(Khung.label("Bạn đi vắng %s, bếp đã để phần cho bạn nè!" % gio(int(cho["phut"])), 18, Khung.INK))
    var hang := HBoxContainer.new()
    hang.alignment = BoxContainer.ALIGNMENT_CENTER
    hang.add_theme_constant_override("separation", 10)
    v.add_child(hang)
    hang.add_child(_o("⚡", "+%d" % int(cho["e"]), null))
    if int(cho["c"]) > 0:
        hang.add_child(_o("xu", "+%d" % int(cho["c"]), null))
    if not (cho["mon"] as Array).is_empty():
        hang.add_child(_o("", Chains.name_of(cho["mon"][0], cho["mon"][1]), Chains.icon(cho["mon"][0], cho["mon"][1])))
    var b: Button = Khung.button("Nhận phần cơm", 22, Khung.GREEN, Color.WHITE)
    b.custom_minimum_size = Vector2(0, 62)
    b.pressed.connect(nhan)
    v.add_child(b)
    if int(cho["phut"]) < int(DAY / 60.0):
        v.add_child(Khung.label("Hộp đầy sau 8 tiếng", 14, Khung.SOFT))
    if not is_inside_tree():
        return
    await get_tree().process_frame
    if not is_instance_valid(panel):
        return
    panel.pivot_offset = panel.size / 2.0
    panel.scale = Vector2(0.7, 0.7)
    pic.offset_transform_enabled = true
    pic.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
    var tw := panel.create_tween()
    tw.tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    var lac := pic.create_tween().set_loops()   # hộp nhún nhẹ như đang nóng hổi
    lac.tween_property(pic, "offset_transform_scale", Vector2(1.04, 0.96), 0.45).set_trans(Tween.TRANS_SINE)
    lac.tween_property(pic, "offset_transform_scale", Vector2(0.97, 1.03), 0.45).set_trans(Tween.TRANS_SINE)


func _o(ky: String, chu: String, hinh: Texture2D) -> Control:
    var p := PanelContainer.new()
    p.custom_minimum_size = Vector2(108, 92)
    p.add_theme_stylebox_override("panel", Khung.box(Khung.CARD, 16, 8))
    var v := VBoxContainer.new()
    v.alignment = BoxContainer.ALIGNMENT_CENTER
    p.add_child(v)
    if hinh != null:
        var t2 := TextureRect.new()
        t2.texture = hinh
        t2.custom_minimum_size = Vector2(0, 46)
        t2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        t2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        v.add_child(t2)
        v.add_child(Khung.label(chu, 14, Khung.INK))
    else:
        v.add_child(Khung.label(ky, 22, Khung.SOFT))
        v.add_child(Khung.label(chu, 24, Khung.INK))
    return p
