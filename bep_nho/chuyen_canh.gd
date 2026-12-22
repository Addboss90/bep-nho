extends CanvasLayer
## Hoạt ảnh chuyển khu (acc2 22/12/2026, chủ yêu cầu theo video mẫu, làm theo kiểu của mình: khung cái nồi + nền khăn rằn).
##   vao(khu, doi)  : nồi thu nhỏ từ cả màn về giữa -> tranh khu + tên + thanh tải -> nồi phóng to, nhìn thấy khu thật bên trong nồi.
##   ve_bep(...)    : như trên nhưng ở giữa là gợi ý ghép 2 món giống nhau.
##   ra(doi)        : ra khỏi công trình, bản ngắn không có thanh tải.
## doi = việc đổi màn, chạy đúng 1 lần lúc màn đã bị che kín. Đang chạy thì gọi thêm bị bỏ qua. Chạm màn hình = tải nhanh hơn.

signal xong

const LANG := -1   # màn nhà hàng (cả làng)
const TO := 0.42       # giây nồi thu nhỏ / phóng to
const TAI := 0.95      # giây thanh tải
const NHO := 104.0     # nửa bề ngang nồi lúc đứng giữa màn

## màu nền, chữ lúc tải, hình bay hai bên
const CANH := {
    -1: ["#c4553a", "Đang mở cửa quán...", ["🍜", "🌸", "🍚", "🌸"]],
    0: ["#c8742c", "Đang nhóm bếp nấu cơm...", ["🍚", "🍜", "🍲", "🔥"]],
    1: ["#4a9440", "Đang xách nước ra vườn...", ["🥬", "🥕", "🐛", "💧"]],
    2: ["#2b86b5", "Đang chèo thuyền ra bến...", ["🐟", "🎣", "🐠", "💧"]],
    3: ["#b9472f", "Đang gánh hàng ra chợ...", ["🍎", "🥬", "🍌", "🍅"]],
    4: ["#a8892a", "Đang ra đồng thăm lúa...", ["🌾", "🦆", "🌾", "🐦"]],
    5: ["#c79a1e", "Đang đánh trống vào lớp...", ["📚", "⚽", "✏", "🎒"]],
    6: ["#1f9db0", "Đang chạy ra biển...", ["🐚", "🍉", "🌊", "🦀"]],
    7: ["#8f2f35", "Đang thắp đèn sân đình...", ["🏮", "🥁", "🍂", "🏮"]],
    100: ["#3f8f6b", "Đang rửa tay vào bếp...", []],
}

const SHADER := "
shader_type canvas_item;
uniform vec2 man = vec2(480.0, 960.0);
uniform vec2 tam = vec2(240.0, 400.0);
uniform float co = 100.0;
uniform float xoay = 0.0;
uniform float hien = 0.0;
uniform float troi = 0.0;
uniform vec4 mau : source_color = vec4(0.8, 0.3, 0.2, 1.0);
uniform sampler2D tranh : source_color, filter_linear;

float hop(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}
// cái nồi: thân + nắp vòm + núm + 2 quai (đơn vị: nửa bề ngang thân ~ 0.85)
float noi(vec2 p) {
    float d = hop(p - vec2(0.0, 0.24), vec2(0.85, 0.56), p.y > 0.3 ? 0.42 : 0.1);
    d = min(d, max(length(p - vec2(0.0, 0.45)) - 1.1, p.y + 0.2));
    d = min(d, length(p - vec2(0.0, -0.74)) - 0.15);
    d = min(d, hop(vec2(abs(p.x) - 0.92, p.y - 0.12), vec2(0.17, 0.11), 0.1));
    return d;
}
void fragment() {
    vec2 px = UV * man;
    // nền khăn rằn trôi chéo chậm
    vec2 o = fract((px + vec2(troi, troi)) / 44.0);
    float soc = step(0.5, o.x) * 0.5 + step(0.5, o.y) * 0.5;
    float chi = step(0.94, o.x) + step(0.94, o.y);
    vec3 nen = mau.rgb * (0.9 + soc * 0.17) + min(chi, 1.0) * 0.045;
    nen *= 1.0 - 0.22 * smoothstep(0.35, 0.95, distance(UV, vec2(0.5, 0.45)));
    vec4 c = vec4(nen, 1.0);
    if (co > 1.0) {
        vec2 p = (px - tam) / co;
        float s = sin(xoay);
        float k = cos(xoay);
        p = mat2(vec2(k, s), vec2(-s, k)) * p;
        float d = noi(p);
        float aa = 1.2 / co;
        c.rgb *= 1.0 - 0.3 * (1.0 - smoothstep(0.1, 0.24, noi(p - vec2(0.0, 0.05))));
        vec3 vien = mix(vec3(1.0, 0.965, 0.86), vec3(0.93, 0.84, 0.66), smoothstep(-0.8, 0.9, p.y));
        c.rgb = mix(vien, c.rgb, smoothstep(0.11 - aa, 0.11 + aa, d));
        vec4 t = vec4(texture(tranh, clamp(p / 2.24 + vec2(0.5, 0.5), 0.0, 1.0)).rgb, hien);
        t.rgb = mix(t.rgb, t.rgb * 0.72, smoothstep(-0.09, 0.0, d) * hien);
        c = mix(t, c, smoothstep(-aa, aa, d));
    }
    COLOR = c;
}
"

var _root: Control
var _nen: ColorRect
var _mat: ShaderMaterial
var _chu: Control      # tên khu + thanh tải + hình bay (mờ hiện cùng nhau)
var _ten: Label
var _cho: Label
var _pt: Label
var _thanh: ProgressBar
var _bay: Array = []
var _meo: Control
var _doi: Callable
var _da_doi := true
var _pha := 0          # 0 nghỉ, 1 thu nhỏ, 2 đang tải, 3 phóng to
var _t := 0.0
var _tai := TAI
var _co_tranh := true
var _day := 1000.0
var _tam := Vector2(240, 400)


func _init() -> void:
    layer = 80   # trên mọi bảng, dưới lời nhắc nghỉ (90) và màn mở đầu (100)


func _ready() -> void:
    _root = Control.new()
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_STOP   # đang chuyển cảnh thì không bấm xuyên xuống dưới
    _root.gui_input.connect(func(e: InputEvent) -> void:
        if e is InputEventMouseButton and e.pressed and _pha == 2:
            _tai = minf(_tai, 0.3))
    _root.visible = false
    add_child(_root)
    var sh := Shader.new()
    sh.code = SHADER
    _mat = ShaderMaterial.new()
    _mat.shader = sh
    _nen = ColorRect.new()
    _nen.material = _mat
    _nen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _nen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_nen)
    _meo = Control.new()
    _meo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_meo)
    _chu = Control.new()
    _chu.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(_chu)
    for i in 8:
        var b := _label(30)
        _bay.append(b)
    _ten = _label(30)
    _cho = _label(17)
    _thanh = ProgressBar.new()
    _thanh.show_percentage = false
    _thanh.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _thanh.add_theme_stylebox_override("background", _hop(Color("#6b3a1c"), Color("#fff6dc")))
    _thanh.add_theme_stylebox_override("fill", _hop(Color("#6cc644"), Color(0, 0, 0, 0)))
    _chu.add_child(_thanh)
    _pt = _label(14)


func _label(co_chu: int) -> Label:
    var l := Label.new()
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.add_theme_font_size_override("font_size", co_chu)
    l.add_theme_color_override("font_color", Color.WHITE)
    l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
    l.add_theme_constant_override("outline_size", 5)
    _chu.add_child(l)
    return l


func _hop(nen: Color, vien: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = nen
    s.set_corner_radius_all(11)
    s.set_border_width_all(3)
    s.border_color = vien
    return s


func dang_chay() -> bool:
    return _pha != 0


## khu = LANG hoặc số khu; ten = tên hiện dưới nồi.
func vao(khu: int, ten: String, doi: Callable) -> bool:
    if dang_chay():
        return false
    var path := "res://assets/canh/%s.jpg" % ("lang" if khu == LANG else str(khu))
    _co_tranh = ResourceLoader.exists(path)
    if _co_tranh:
        _mat.set_shader_parameter("tranh", load(path))
    _ten.text = ten
    _bat_dau(CANH.get(khu, CANH[LANG]), TAI, doi)
    return true


## Vào bàn nấu: gợi ý "2 món a -> món b".
func ve_bep(a: Texture2D, b: Texture2D, doi: Callable) -> bool:
    if dang_chay():
        return false
    _co_tranh = false
    _ten.text = "Ghép 2 món giống nhau"
    _bat_dau(CANH[100], TAI * 0.85, doi)
    _dung_meo(a, b)
    return true


## Ra khỏi công trình: nồi khép lại rồi mở ra ngay.
func ra(khu: int, doi: Callable) -> bool:
    if dang_chay():
        return false
    _co_tranh = false
    _bat_dau(CANH.get(khu, CANH[LANG]), 0.0, doi)
    return true


func _bat_dau(c: Array, tai: float, doi: Callable) -> void:
    _doi = doi
    _da_doi = false
    _pha = 1
    _t = 0.0
    _tai = tai
    for m in _meo.get_children():
        m.queue_free()
    var sz := _root.get_viewport_rect().size
    _tam = Vector2(sz.x * 0.5, sz.y * 0.42)
    _day = maxf(sz.x * 0.5 / 0.68, (sz.y - _tam.y) / 0.62)
    _mat.set_shader_parameter("man", sz)
    _mat.set_shader_parameter("tam", _tam)
    _mat.set_shader_parameter("mau", Color(String(c[0])))
    _mat.set_shader_parameter("troi", 0.0)
    _dat(_ten, _tam.y + NHO * 0.92 + 8.0, sz.x)
    _dat(_cho, _tam.y + NHO * 0.92 + 96.0, sz.x)
    _dat(_pt, _tam.y + NHO * 0.92 + 124.0, sz.x)
    _thanh.position = Vector2(sz.x * 0.5 - 130, _tam.y + NHO * 0.92 + 123.0)
    _thanh.size = Vector2(260, 24)
    _cho.text = String(c[1])
    var hinh: Array = c[2]
    for i in _bay.size():
        var b: Label = _bay[i]
        b.visible = not hinh.is_empty()
        if b.visible:
            b.text = String(hinh[i % hinh.size()])
            b.size = Vector2(44, 44)
            b.pivot_offset = Vector2(22, 22)
    _chu.modulate.a = 0.0
    _meo.modulate.a = 0.0
    _root.visible = true
    _ve(_day, 0.0, 0.0)


func _dat(l: Label, y: float, w: float) -> void:
    l.position = Vector2(0, y)
    l.size = Vector2(w, 0)


func _dung_meo(a: Texture2D, b: Texture2D) -> void:
    var o := [[a, Vector2(-120, -62), 78.0], [a, Vector2(-120, 50), 78.0], [b, Vector2(104, -6), 112.0]]
    for i in 3:
        var p := Panel.new()
        var s := StyleBoxFlat.new()
        s.bg_color = Color("#fff6dc") if i == 2 else Color(1, 1, 1, 0.18)
        s.border_color = Color("#ffd257") if i == 2 else Color("#fff6dc")
        s.set_border_width_all(5 if i == 2 else 4)
        s.set_corner_radius_all(56 if i == 2 else 20)
        p.add_theme_stylebox_override("panel", s)
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var w: float = o[i][2]
        p.size = Vector2(w, w)
        p.pivot_offset = p.size * 0.5
        p.position = _tam + o[i][1] - p.size * 0.5
        var t := TextureRect.new()
        t.texture = o[i][0]
        t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        t.mouse_filter = Control.MOUSE_FILTER_IGNORE
        t.position = Vector2(w, w) * 0.14
        t.size = Vector2(w, w) * 0.72
        p.add_child(t)
        _meo.add_child(p)
    for d in [["+", Vector2(-120, -6), 34], ["➜", Vector2(-20, -6), 48]]:
        var l := Label.new()
        l.text = d[0]
        l.add_theme_font_size_override("font_size", d[2])
        l.add_theme_color_override("font_color", Color("#fff6dc"))
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        l.mouse_filter = Control.MOUSE_FILTER_IGNORE
        l.size = Vector2(70, 60)
        l.position = _tam + d[1] - l.size * 0.5
        _meo.add_child(l)


func _ve(co: float, hien: float, xoay: float) -> void:
    _mat.set_shader_parameter("co", co)
    _mat.set_shader_parameter("hien", hien)
    _mat.set_shader_parameter("xoay", xoay)


## Đổi cỡ theo cấp nhân cho mắt thấy đều tay (cỡ từ 1000 về 100).
func _mu(a: float, b: float, k: float) -> float:
    return a * pow(b / a, k)


func _process(delta: float) -> void:
    if _pha == 0:
        return
    var dt := minf(delta, 0.05)   # đổi màn có thể khựng 1 khung: không để hoạt ảnh nhảy cóc
    _t += dt
    var troi: float = float(_mat.get_shader_parameter("troi")) + dt * 26.0
    _mat.set_shader_parameter("troi", troi)
    var giua := NHO if _co_tranh else 0.5   # không có tranh thì nồi khép kín hẳn
    match _pha:
        1:
            var k := clampf(_t / TO, 0.0, 1.0)
            var e := 1.0 - pow(1.0 - k, 2.4)
            var dich := giua * 0.72 if _co_tranh else giua
            _ve(_mu(_day, dich, e), smoothstep(0.1, 0.65, k) if _co_tranh else 0.0, 0.0)
            if k >= 1.0:
                _chay_doi()
                _pha = 2 if _tai > 0.0 else 3
                _t = 0.0
        2:
            var k := clampf(_t / _tai, 0.0, 1.0)
            var nay := clampf(_t / 0.22, 0.0, 1.0)
            var bung := 1.0 - pow(1.0 - nay, 3.0) + sin(nay * PI) * 0.14
            if _co_tranh:
                _ve(lerpf(giua * 0.72, giua, bung), 1.0, sin(_t * 9.0) * 0.035)   # nồi sôi lắc lư
            _chu.modulate.a = nay
            _meo.modulate.a = nay
            _chay_chu(k)
            if k >= 1.0:
                _pha = 3
                _t = 0.0
        3:
            var lui := 0.14 if _tai > 0.0 else 0.0   # lùi nhẹ lấy đà
            _chu.modulate.a = 1.0 - clampf(_t / 0.14, 0.0, 1.0) if _tai > 0.0 else 0.0
            _meo.modulate.a = _chu.modulate.a
            if _t < lui:
                if _co_tranh:
                    _ve(lerpf(giua, giua * 0.72, _t / lui), 1.0, 0.0)
            else:
                var k := clampf((_t - lui) / TO, 0.0, 1.0)
                var tu := giua * 0.72 if _co_tranh else 12.0
                _ve(_mu(tu, _day, k * k * (3.0 - 2.0 * k)), (1.0 - smoothstep(0.0, 0.4, k)) if _co_tranh else 0.0, 0.0)
                if k >= 1.0:
                    _pha = 0
                    _root.visible = false
                    xong.emit()


func _chay_chu(k: float) -> void:
    var pt := clampf(k * 1.12, 0.0, 1.0)
    _thanh.value = pt * 100.0
    _pt.text = "%d%%" % roundi(pt * 100.0)
    var sz := _root.size
    for i in _bay.size():   # hình rơi hai bên, không che tên và thanh tải
        var b: Label = _bay[i]
        var y := fposmod(i * 0.125 + 0.06 + _t * 0.24, 1.0)
        var x := (0.09 if i % 2 == 0 else 0.91) + sin(_t * 2.0 + i) * 0.03
        b.position = Vector2(x * sz.x - 22.0, y * sz.y - 40.0)
        b.rotation = sin(_t * 2.4 + i * 1.7) * 0.5
    var con := _meo.get_children().filter(func(c: Node) -> bool: return c is Panel and not c.is_queued_for_deletion())
    if con.size() == 3:   # 2 món nhún, món mới bật ra
        for i in 2:
            (con[i] as Control).scale = Vector2.ONE * (1.0 + 0.06 * sin(_t * 9.0 + i))
        var n := clampf((_t - 0.25) / 0.25, 0.0, 1.0)
        (con[2] as Control).scale = Vector2.ONE * maxf(0.01, n + sin(n * PI) * 0.3)


func _chay_doi() -> void:
    if _da_doi:
        return
    _da_doi = true
    if _doi.is_valid():
        _doi.call()
