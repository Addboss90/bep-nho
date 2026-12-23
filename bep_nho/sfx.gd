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
    # 22/12 chủ: mỗi lần bấm xây = tiếng búa gõ gỗ rõ (không máy khoan), dài bằng hoạt cảnh xây.
    # Muốn dùng file thật: đặt assets/sfx/build.ogg (hoặc .wav / .mp3).
    _streams["build"] = _file_or("build", _construction)
    _streams["gift"] = _tone([[523.0, 523.0, 0.08, "sine", 0.5], [784.0, 784.0, 0.08, "sine", 0.5], [1046.0, 1046.0, 0.08, "sine", 0.5], [1568.0, 1568.0, 0.22, "sine", 0.5]])

const APPLAUSE_FILES := ["res://assets/sfx/applause.ogg", "res://assets/sfx/applause.wav", "res://assets/sfx/applause.mp3"]
const APPLAUSE_COOLDOWN := 1.6   # giây: bấm dồn không phát chồng nhiều lớp vỗ tay
var _last_applause := -10.0

## bac: bậc món vừa ghép ra; bậc càng cao tiếng càng cao và rung càng rõ.
const NAC := [0, 0, 0, 2, 4, 5, 7, 9]
func play(name: String, bac := 0) -> void:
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
        p.pitch_scale = pow(2.0, NAC[clampi(bac, 0, 7)] / 12.0)
        p.play()
    if haptics and OS.has_feature("mobile"):
        var ms: int = {"merge": 35, "coin": 25, "error": 60, "gift": 50, "levelup": 90, "applause": 90}.get(name, 0)
        if name == "merge" and bac > 0:
            ms = 14 + bac * 6   # bậc 2: 26 ms ... bậc 7: 56 ms
        if ms > 0:
            Input.vibrate_handheld(ms)

func _file_or(base: String, fallback: Callable) -> AudioStream:
    for ext in ["ogg", "wav", "mp3"]:
        var f := "res://assets/sfx/%s.%s" % [base, ext]
        if ResourceLoader.exists(f):
            return load(f)
    return fallback.call()

## ~2,5 giây tiếng búa đóng đinh vào gỗ (22/12 chủ: bỏ máy khoan, búa phải gõ rõ):
##  mỗi nhát "CỘC" = tiếng chát đầu búa (nhiễu rất ngắn, sáng) + thân gỗ ngân (3 cộng hưởng 210/520/1300 Hz tắt nhanh)
##  + chút "keng" kim loại của đầu đinh (2,9 kHz, cực ngắn) + tiếng dội phòng nhỏ. Nhịp 2 tràng: cộc-cộc-cộc ... cộc-cộc-CỘC.
func _construction() -> AudioStreamWAV:
    var dur := 2.5
    var n := int(dur * RATE)
    var buf := PackedFloat32Array()
    buf.resize(n)
    var rng := RandomNumberGenerator.new()
    rng.seed = 2212
    var hits := [[0.06, 0.85], [0.42, 0.9], [0.78, 1.0], [1.36, 0.85], [1.70, 0.9], [2.02, 1.0], [2.24, 1.0]]
    for h in hits:
        var s0 := int(float(h[0]) * RATE)
        var amp := float(h[1])
        var detune := rng.randf_range(0.95, 1.05)
        var hl := int(0.22 * RATE)
        var hp := 0.0
        var prev := 0.0
        for i in hl:
            var k := s0 + i
            if k >= n:
                break
            var t := float(i) / RATE
            var nz := rng.randf_range(-1.0, 1.0)
            hp = 0.6 * (hp + nz - prev)   # lọc cao: tiếng chát sáng
            prev = nz
            var smack := hp * exp(-t / 0.004) * 1.1
            var wood := sin(TAU * 210.0 * detune * t) * exp(-t / 0.05) * 0.9 \
                    + sin(TAU * 520.0 * detune * t) * exp(-t / 0.03) * 0.55 \
                    + sin(TAU * 1300.0 * detune * t) * exp(-t / 0.012) * 0.35
            var nail := sin(TAU * 2900.0 * t) * exp(-t / 0.006) * 0.25
            var attack := clampf(t / 0.0008, 0.0, 1.0)
            buf[k] += (smack + wood + nail) * amp * attack
    # dội phòng nhỏ cho tiếng có không gian
    var d := int(0.06 * RATE)
    for i in range(n - 1, d - 1, -1):
        buf[i] += buf[i - d] * 0.18
    var peak := 0.001
    for i in n:
        peak = maxf(peak, absf(buf[i]))
    var data := PackedByteArray()
    data.resize(n * 2)
    for i in n:
        data.encode_s16(i * 2, int(clampf(buf[i] / peak * 0.9, -1.0, 1.0) * 32767.0))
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
