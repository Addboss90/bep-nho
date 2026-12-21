extends Node
## Âm thanh + rung nhẹ tự sinh bằng code (Claude viết, file riêng). Không dùng file âm thanh của game nào khác:
## mọi tiếng được tổng hợp từ sóng sin/vuông lúc khởi động thành AudioStreamWAV (PCM 16-bit, 22050 Hz).
##
## Gắn (xem README_SFX.md):
##   var sfx = preload("res://sfx.gd").new(); add_child(sfx)
##   sfx.play("merge")   # "pick", "drop", "merge", "coin", "spawn", "error", "gift"
## Tắt/bật: sfx.enabled = false; rung: sfx.haptics = false

const RATE := 22050
const VOICES := 6

var enabled := true
var haptics := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
    for i in VOICES:
        var p := AudioStreamPlayer.new()
        p.volume_db = -6.0
        add_child(p)
        _players.append(p)
    # (tần số đầu, tần số cuối, thời gian giây, kiểu sóng, âm lượng)
    _streams["pick"] = _tone([[520.0, 760.0, 0.06, "sine", 0.5]])
    _streams["drop"] = _tone([[420.0, 300.0, 0.07, "sine", 0.5]])
    _streams["merge"] = _tone([[523.0, 523.0, 0.07, "sine", 0.55], [659.0, 659.0, 0.07, "sine", 0.55], [784.0, 1046.0, 0.14, "sine", 0.6]])
    # acc3 21/12: xu + lỗi đổi sóng vuông -> "soft" (bớt chói: năng lượng >3,5 kHz 15% -> 0%, độ to giữ nguyên)
    _streams["coin"] = _tone([[1046.0, 1046.0, 0.06, "soft", 0.42], [1568.0, 1568.0, 0.18, "soft", 0.38]])
    _streams["spawn"] = _tone([[300.0, 620.0, 0.09, "sine", 0.45]])
    _streams["error"] = _tone([[220.0, 165.0, 0.16, "soft", 0.5]])
    # lên cấp: hợp âm rải đi lên kiểu kèn chúc mừng (C-E-G-C, giữ nốt cao, rồi lấp lánh). Đổi nốt/thời gian ở đây.
    _streams["levelup"] = _tone([[523.0, 523.0, 0.09, "soft", 0.5], [659.0, 659.0, 0.09, "soft", 0.5], [784.0, 784.0, 0.09, "soft", 0.5],
        [1046.0, 1046.0, 0.12, "soft", 0.55], [784.0, 784.0, 0.07, "soft", 0.45], [1046.0, 1046.0, 0.07, "soft", 0.5],
        [1318.0, 1318.0, 0.42, "soft", 0.55], [2093.0, 2637.0, 0.16, "sine", 0.25]])
    # 21/12 chủ: lên cấp + xây xong = vỗ tay + khán giả ồ oà (bỏ hẳn tiếng bíp kèn cũ).
    # Muốn dùng file thật: đặt assets/sfx/applause.ogg (hoặc .wav / .mp3) là tự dùng file đó.
    _streams["applause"] = _applause_stream()
    _streams["levelup"] = _streams["applause"]
    # 22/12 chủ: mỗi lần bấm xây = tiếng công trường (búa gõ gỗ + máy khoan đan xen), dài bằng hoạt cảnh xây.
    # Muốn dùng file thật: đặt assets/sfx/build.ogg (hoặc .wav / .mp3).
    _streams["build"] = _file_or("build", _construction())
    _streams["gift"] = _tone([[523.0, 523.0, 0.08, "sine", 0.5], [784.0, 784.0, 0.08, "sine", 0.5], [1046.0, 1046.0, 0.08, "sine", 0.5], [1568.0, 1568.0, 0.22, "sine", 0.5]])

const APPLAUSE_FILES := ["res://assets/sfx/applause.ogg", "res://assets/sfx/applause.wav", "res://assets/sfx/applause.mp3"]
const APPLAUSE_COOLDOWN := 1.6   # giây: bấm dồn không phát chồng nhiều lớp vỗ tay
var _last_applause := -10.0

func play(name: String) -> void:
    if name == "levelup":
        name = "applause"
    if name == "applause":
        var now := Time.get_ticks_msec() / 1000.0
        if now - _last_applause < APPLAUSE_COOLDOWN:
            return
        _last_applause = now
    if enabled and _streams.has(name):
        var p := _players[_next]
        _next = (_next + 1) % VOICES
        p.stream = _streams[name]
        p.play()
    if haptics and OS.has_feature("mobile"):
        var ms: int = {"merge": 35, "coin": 25, "error": 60, "gift": 50, "levelup": 90, "applause": 90}.get(name, 0)
        if ms > 0:
            Input.vibrate_handheld(ms)

func _file_or(base: String, fallback: AudioStream) -> AudioStream:
    for ext in ["ogg", "wav", "mp3"]:
        var f := "res://assets/sfx/%s.%s" % [base, ext]
        if ResourceLoader.exists(f):
            return load(f)
    return fallback

## ~2,5 giây tiếng công trường:
##  - búa gõ gỗ: tiếng "cộc" = cú click nhiễu rất ngắn + 2 cộng hưởng gỗ (~190 Hz, ~620 Hz) tắt nhanh, gõ theo nhịp hơi lệch;
##  - máy khoan: tiếng ù động cơ (răng cưa ~95 Hz rung) + tiếng rít mũi khoan (~1,1 kHz lên xuống) + nhiễu,
##    chạy 2 đợt xen giữa các nhát búa, có mở/tắt máy (vút lên, tắt dần).
func _construction() -> AudioStreamWAV:
    var dur := 2.5
    var n := int(dur * RATE)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var rng := RandomNumberGenerator.new()
    rng.seed = 2212
    # búa: 2 tràng gõ
    var hits := [0.05, 0.33, 0.6, 0.86, 1.55, 1.78, 2.02, 2.25]
    for h in hits:
        var s0 := int((float(h) + rng.randf_range(-0.02, 0.02)) * RATE)
        var amp := rng.randf_range(0.75, 1.0)
        var f1 := rng.randf_range(170.0, 210.0)
        var f2 := rng.randf_range(560.0, 680.0)
        var hl := int(0.18 * RATE)
        for i in hl:
            var k := s0 + i
            if k >= n:
                break
            var t := float(i) / RATE
            var click := rng.randf_range(-1.0, 1.0) * exp(-t / 0.0025) * 0.9
            var body := sin(TAU * f1 * t) * exp(-t / 0.045) * 0.8 + sin(TAU * f2 * t) * exp(-t / 0.02) * 0.45
            buf[k] += (click + body) * amp
    # máy khoan: 2 đợt
    for seg in [[0.95, 1.5], [2.3, 2.5]]:
        var a := int(float(seg[0]) * RATE)
        var b := mini(int(float(seg[1]) * RATE), n)
        var ph1 := 0.0
        var ph2 := 0.0
        var lp := 0.0
        for k in range(a, b):
            var t := float(k - a) / RATE
            var L := float(b - a) / RATE
            var spin := clampf(t / 0.08, 0.0, 1.0) * clampf((L - t) / 0.12, 0.0, 1.0)
            var fm := 95.0 * (0.7 + 0.3 * spin) + 4.0 * sin(TAU * 31.0 * t)
            ph1 += TAU * fm / RATE
            var saw := 2.0 * (fmod(ph1 / TAU, 1.0)) - 1.0
            var fw := 1050.0 + 180.0 * sin(TAU * 3.0 * t) * spin
            ph2 += TAU * fw / RATE
            lp += 0.35 * (rng.randf_range(-1.0, 1.0) - lp)
            buf[k] += (saw * 0.32 + sin(ph2) * 0.16 + lp * 0.22) * spin
    # chuẩn hoá + tắt dần cuối
    var peak := 0.001
    for i in n:
        peak = maxf(peak, absf(buf[i]))
    var data := PackedByteArray()
    data.resize(n * 2)
    for i in n:
        var t := float(i) / RATE
        var env := clampf((dur - t) / 0.15, 0.0, 1.0)
        data.encode_s16(i * 2, int(clampf(buf[i] / peak * 0.8 * env, -1.0, 1.0) * 32767.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = data
    return w

func _applause_stream() -> AudioStream:
    for f in APPLAUSE_FILES:
        if ResourceLoader.exists(f):
            return load(f)
    return _applause()

## Tổng hợp ~2,2 giây vỗ tay + tiếng đám đông trong khán phòng:
##  - vỗ tay: hàng trăm tiếng "bộp" ngắn = nhiễu trắng qua lọc dải (900-2600 Hz) tắt nhanh, rải lệch pha ngẫu nhiên,
##    mật độ dâng nhanh rồi thưa dần;
##  - đám đông: nhiễu lọc dải trầm-trung (250-700 Hz) phồng lên rồi lắng xuống ("ồ... oà");
##  - vài tiếng hò "hoo!" của người: âm có rung giọng trượt cao độ, rất nhỏ;
##  - lùi sau 1 chút (vang khán phòng) bằng bộ trễ đơn giản. Mở/tắt dần mượt.
func _applause() -> AudioStreamWAV:
    var dur := 2.2
    var n := int(dur * RATE)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261221
    # vỗ tay
    var claps := 420
    for c in claps:
        var t := pow(rng.randf(), 1.6) * (dur - 0.25)     # dồn nhiều ở đầu
        var start := int(t * RATE)
        var clen := int(rng.randf_range(0.012, 0.03) * RATE)
        var f := rng.randf_range(900.0, 2600.0)
        var amp := rng.randf_range(0.25, 0.6)
        # lọc dải 2 cực đơn giản
        var r := 0.93
        var a1 := -2.0 * r * cos(TAU * f / RATE)
        var a2 := r * r
        var y1 := 0.0
        var y2 := 0.0
        for i in clen:
            var k := start + i
            if k >= n:
                break
            var x := rng.randf_range(-1.0, 1.0) * exp(-float(i) / (clen * 0.28))
            var y := x - a1 * y1 - a2 * y2
            y2 = y1
            y1 = y
            buf[k] += y * amp * 0.16
    # đám đông ồ oà
    var lp := 0.0
    var bp := 0.0
    for i in n:
        var t := float(i) / RATE
        var swell := clampf(t / 0.35, 0.0, 1.0) * clampf((dur - t) / 1.2, 0.0, 1.0)
        var wn := rng.randf_range(-1.0, 1.0)
        lp += 0.12 * (wn - lp)              # cắt cao (~450 Hz)
        bp += 0.015 * (lp - bp)            # phần rất trầm, trừ đi -> còn dải trầm-trung
        var murmur := (lp - bp) * swell
        buf[i] += murmur * 0.55
    # tiếng hò "hoo!"
    for v in 4:
        var t0 := rng.randf_range(0.15, 0.7)
        var vd := rng.randf_range(0.35, 0.6)
        var f0 := rng.randf_range(380.0, 560.0)
        var ph := 0.0
        var s0 := int(t0 * RATE)
        var vn := int(vd * RATE)
        for i in vn:
            var k := s0 + i
            if k >= n:
                break
            var kk := float(i) / vn
            var f := f0 * (1.0 + 0.35 * sin(kk * PI)) + 6.0 * sin(TAU * 5.5 * i / RATE)
            ph += TAU * f / RATE
            var env := sin(kk * PI) * 0.06
            buf[k] += (sin(ph) + 0.35 * sin(2.0 * ph) + 0.15 * sin(3.0 * ph)) * env
    # vang khán phòng: 2 tiếng dội nhỏ
    for d in [int(0.045 * RATE), int(0.083 * RATE)]:
        for i in range(n - 1, d - 1, -1):
            buf[i] += buf[i - d] * 0.28
    # chuẩn hoá + mở/tắt dần
    var peak := 0.001
    for i in n:
        peak = maxf(peak, absf(buf[i]))
    var data := PackedByteArray()
    data.resize(n * 2)
    for i in n:
        var t := float(i) / RATE
        var env := clampf(t / 0.08, 0.0, 1.0) * clampf((dur - t) / 0.9, 0.0, 1.0)
        var v := int(clampf(buf[i] / peak * 0.85 * env, -1.0, 1.0) * 32767.0)
        data.encode_s16(i * 2, v)
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = data
    return w

## Ghép nhiều đoạn [f0, f1, giây, sóng, âm lượng] nối tiếp thành 1 tiếng, có tắt dần cuối mỗi đoạn để không "lụp bụp".
func _tone(parts: Array) -> AudioStreamWAV:
    var data := PackedByteArray()
    var phase := 0.0
    for part in parts:
        var f0: float = part[0]
        var f1: float = part[1]
        var dur: float = part[2]
        var wave: String = part[3]
        var vol: float = part[4]
        var n := int(dur * RATE)
        for i in n:
            var k := float(i) / n
            var f := lerpf(f0, f1, k)
            phase += TAU * f / RATE
            var s := sin(phase)
            if wave == "soft":
                s = 0.8 * sin(phase) + 0.2 * sin(2.0 * phase)
            elif wave == "square":
                s = 1.0 if sin(phase) >= 0.0 else -1.0
            var env := minf(1.0, i / (RATE * 0.004)) * (1.0 - k) ** 1.5
            var v := int(clampf(s * env * vol, -1.0, 1.0) * 32767.0)
            data.append(v & 0xFF)
            data.append((v >> 8) & 0xFF)
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = RATE
    w.stereo = false
    w.data = data
    return w
