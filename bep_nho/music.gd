extends Node
## Nhạc nền Bếp Nhỏ — Claude (acc2) tự soạn, tổng hợp bằng code lúc chạy (không dùng file nhạc/âm thanh của ai).
## Chủ duyệt 21/12: nhạc chill, du dương, êm dịu (dễ buồn ngủ) + âm thanh thiên nhiên. 4 bài luân phiên,
## mỗi bài phát play_minutes phút rồi chuyển êm (nhỏ dần / to dần) sang bài kế:
##   0 Suối sớm (suối + chim) · 1 Mưa hiên nhà (mưa lách tách) · 2 Chiều đồng cỏ (gió + nhiều chim) · 3 Đêm bên hồ (dế + nước vỗ)
## Mỗi bài là 1 vòng ~29-34 s lặp liền mạch. Bài đầu tạo trước (phát ngay), các bài sau tạo dần trong luồng phụ.
## Bật/tắt, nhớ lựa chọn trong user://settings.cfg.

signal toggled(on: bool)
signal track_changed(index: int, title: String)

const RATE := 22050
const SETTINGS := "user://settings.cfg"
const FADE_SEC := 4.0

var enabled: bool = true
var volume_db: float = -12.0
var play_minutes: float = 3.0
var current: int = 0

var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _tracks: Array = [null, null, null, null]
var _thread: Thread
var _building: int = -1
var _elapsed: float = 0.0
var _huy: bool = false   # đang thoát / đổi cảnh: luồng dựng nhạc dừng sớm, không dựng bài kế
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_load_setting()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_db
		add_child(p)
		_players.append(p)
	for i in _tracks.size():   # 3-b: bai nuong san, khoi tu tao lai moi lan mo game
		var f := "res://assets/nhac/nen_%d.ogg" % i
		if ResourceLoader.exists(f):
			var s: AudioStreamOggVorbis = load(f)
			s.loop = true
			_tracks[i] = s
	if enabled and _tracks[current] != null:
		_start(current)
	_build_next()


func _exit_tree() -> void:
	_huy = true
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()


func _notification(what: int) -> void:
	if _players.is_empty():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		for p in _players:
			p.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		for p in _players:
			p.stream_paused = false


func _process(delta: float) -> void:
	if not enabled or _tracks[current] == null:
		return
	_elapsed += delta
	if _elapsed >= play_minutes * 60.0:
		var nxt: int = (current + 1) % _tracks.size()
		if _tracks[nxt] != null:
			_crossfade_to(nxt)


func set_enabled(on: bool) -> void:
	enabled = on
	_save_setting()
	if _players.is_empty():
		return
	if on:
		if _tracks[current] != null and not _players[_active].playing:
			_start(current)
	else:
		for p in _players:
			p.stop()
	toggled.emit(on)


func toggle() -> bool:
	set_enabled(not enabled)
	return enabled


func title(i: int) -> String:
	return String(_def(i)["title"])


func _start(i: int) -> void:
	var p: AudioStreamPlayer = _players[_active]
	p.stream = _tracks[i]
	p.volume_db = volume_db
	p.play()
	current = i
	_elapsed = 0.0
	track_changed.emit(i, title(i))


func _crossfade_to(i: int) -> void:
	var old: AudioStreamPlayer = _players[_active]
	_active = 1 - _active
	var nw: AudioStreamPlayer = _players[_active]
	nw.stream = _tracks[i]
	nw.volume_db = -60.0
	nw.play()
	current = i
	_elapsed = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(old, "volume_db", -60.0, FADE_SEC)
	tw.tween_property(nw, "volume_db", volume_db, FADE_SEC)
	tw.chain().tween_callback(old.stop)
	track_changed.emit(i, title(i))


# ---------- tạo bài trong luồng phụ, lần lượt từng bài ----------
func _build_next() -> void:
	for i in _tracks.size():
		if _tracks[i] == null:
			_building = i
			_thread = Thread.new()
			_thread.start(_build.bind(i))
			return
	_building = -1


func _on_built(i: int, s: AudioStreamWAV) -> void:
	if _huy:
		return   # _exit_tree đã chờ luồng xong; đừng mở luồng mới khi node sắp bị xoá
	_thread.wait_to_finish()
	_tracks[i] = s
	if i == current and enabled and not _players[_active].playing:
		_start(i)
	_build_next()


func _def(i: int) -> Dictionary:
	match i:
		1:
			return {
				"title": "Mưa hiên nhà", "bpm": 60.0, "seed": 31,
				"chords": [[38, 62, 66, 69, 73], [35, 59, 62, 66, 69], [31, 55, 59, 62, 66], [33, 57, 61, 64, 66],
						[38, 62, 66, 69, 73], [35, 59, 62, 66, 69], [31, 55, 59, 62, 66], [33, 57, 61, 64, 69]],
				"melody": [[0.0, 78], [2.0, 76], [3.5, 74], [6.0, 73], [8.0, 74], [10.0, 71], [12.0, 69], [14.5, 71],
						[16.0, 78], [17.5, 81], [19.0, 78], [20.0, 76], [22.0, 74], [24.0, 73], [25.5, 74], [27.0, 76],
						[28.0, 74], [30.0, 69]],
				"water": 0.0, "rain": 1.0, "drops": 110, "birds": 1, "crickets": false, "breeze": 0.0,
			}
		2:
			return {
				"title": "Chiều đồng cỏ", "bpm": 70.0, "seed": 47,
				"chords": [[29, 53, 57, 60, 64], [26, 50, 53, 57, 60], [34, 58, 62, 65, 69], [36, 60, 64, 67, 69],
						[29, 53, 57, 60, 64], [26, 50, 53, 57, 60], [34, 58, 62, 65, 69], [36, 60, 64, 67, 72]],
				"melody": [[0.0, 72], [1.5, 74], [3.0, 77], [5.0, 74], [6.0, 72], [8.0, 74], [9.5, 72], [11.0, 69],
						[12.0, 67], [14.0, 69], [16.0, 77], [17.5, 79], [19.0, 81], [20.0, 79], [22.0, 77], [24.0, 74],
						[25.5, 76], [27.0, 72], [28.0, 69], [30.0, 72]],
				"water": 0.0, "rain": 0.0, "drops": 0, "birds": 11, "crickets": false, "breeze": 1.0,
			}
		3:
			return {
				"title": "Đêm bên hồ", "bpm": 56.0, "seed": 59,
				"chords": [[33, 57, 60, 64, 67], [29, 57, 60, 64, 65], [36, 60, 64, 67, 71], [31, 55, 59, 62, 64],
						[33, 57, 60, 64, 67], [29, 57, 60, 64, 65], [36, 60, 64, 67, 71], [31, 55, 59, 62, 67]],
				"melody": [[0.0, 76], [2.0, 72], [4.0, 74], [6.5, 69], [8.0, 72], [10.0, 76], [12.0, 79], [14.0, 76],
						[16.0, 74], [18.0, 72], [20.0, 71], [22.0, 67], [24.0, 69], [26.0, 72], [28.0, 74], [30.0, 69]],
				"water": 0.45, "rain": 0.0, "drops": 12, "birds": 0, "crickets": true, "breeze": 0.0,
			}
		_:
			return {
				"title": "Suối sớm", "bpm": 66.0, "seed": 2112,
				"chords": [[36, 60, 64, 67, 71], [33, 57, 60, 64, 67], [29, 57, 60, 64, 65], [31, 55, 59, 62, 64],
						[36, 60, 64, 67, 71], [33, 57, 60, 64, 67], [29, 57, 60, 65, 69], [31, 55, 59, 62, 67]],
				"melody": [[0.0, 76], [1.5, 79], [3.0, 74], [4.0, 72], [6.0, 76], [8.0, 77], [9.5, 76], [11.0, 72],
						[12.0, 74], [14.5, 71], [16.0, 79], [17.0, 76], [18.5, 74], [20.0, 72], [22.0, 69],
						[24.0, 72], [25.5, 74], [27.0, 76], [28.0, 74], [30.0, 72]],
				"water": 1.0, "rain": 0.0, "drops": 34, "birds": 6, "crickets": false, "breeze": 0.0,
			}


func _build(i: int) -> void:
	var d: Dictionary = _def(i)
	_rng.seed = int(d["seed"])
	var beat: float = 60.0 / float(d["bpm"])
	var chords: Array = d["chords"]
	var n: int = int(chords.size() * 4 * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	buf.fill(0.0)
	var bar: int = int(4 * beat * RATE)
	for b in chords.size():
		if _huy:
			return
		var ch: Array = chords[b]
		var start: int = b * bar
		_pad(buf, start, int(bar * 1.6), _freq(int(ch[0])), 0.10, 1.0)
		for k in range(1, ch.size()):
			_pad(buf, start, int(bar * 1.5), _freq(int(ch[k])), 0.035, 1.4)
	for m in d["melody"]:
		if _huy:
			return
		_bell(buf, int(float(m[0]) * beat * RATE), _freq(int(m[1])), 0.11)
	if float(d["water"]) > 0.0:
		_stream_water(buf, float(d["water"]))
	if float(d["rain"]) > 0.0:
		_rain(buf, float(d["rain"]))
	if float(d["breeze"]) > 0.0:
		_breeze(buf, float(d["breeze"]))
	for k in int(d["drops"]):
		_drop(buf, _rng.randi_range(0, n - 1))
	for k in int(d["birds"]):
		_bird(buf, _rng.randi_range(0, n - 1))
	if bool(d["crickets"]):
		_crickets(buf)
	var data := PackedByteArray()
	# Đệm thêm 1 mẫu ở cuối: Godot 4.8 đọc cả mẫu số loop_end mỗi lần lặp; không đệm thì đọc ra ngoài
	# bộ nhớ -> Android văng game (SIGSEGV, godot #124849). Mẫu đệm = mẫu đầu nên vòng lặp vẫn liền mạch.
	data.resize((n + 1) * 2)
	for k in n:
		var v: float = buf[k]
		v = v / (1.0 + absf(v))
		data.encode_s16(k * 2, int(clampf(v * 1.6, -1.0, 1.0) * 30000.0))
	data.encode_s16(n * 2, data.decode_s16(0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = n
	call_deferred("_on_built", i, s)


func _freq(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


## Nốt đệm: lên chậm, giữ, tắt dần; 2 sin lệch 0,3% tạo độ ấm. Phần tràn cuộn về đầu vòng.
func _pad(buf: PackedFloat32Array, start: int, length: int, f: float, amp: float, attack: float) -> void:
	var n: int = buf.size()
	var att: int = int(attack * RATE)
	var w1: float = TAU * f / RATE
	var w2: float = TAU * f * 1.003 / RATE
	for i in length:
		var env: float
		if i < att:
			env = float(i) / att
		else:
			env = 1.0 - float(i - att) / float(length - att)
		env = env * env * (3.0 - 2.0 * env)
		var v: float = sin(w1 * i) + sin(w2 * i) * 0.7 + 0.12 * sin(2.0 * w1 * i)
		buf[(start + i) % n] += v * amp * env


## Nốt hộp nhạc: gõ nhẹ, tắt dần ~2 giây.
func _bell(buf: PackedFloat32Array, start: int, f: float, amp: float) -> void:
	var n: int = buf.size()
	var length: int = int(2.4 * RATE)
	var w: float = TAU * f / RATE
	for i in length:
		var t: float = float(i) / RATE
		var env: float = exp(-t * 1.9) * minf(1.0, float(i) / 60.0)
		var v: float = sin(w * i) + 0.25 * sin(2.0 * w * i) * exp(-t * 4.0) + 0.08 * sin(3.01 * w * i) * exp(-t * 6.0)
		buf[(start + i) % n] += v * amp * env


## Thêm 1 lớp tiếng ồn vào cả vòng; 1 giây đầu để bộ lọc ổn định, 0,5 s cuối hoà vào đầu vòng cho liền mạch.
func _noise_layer(buf: PackedFloat32Array, gain: float, a_fast: float, a_slow: float, mix_fast: float, mix_slow: float, lfo_rate: int, lfo_min: float) -> void:
	var n: int = buf.size()
	var lp1: float = 0.0
	var lp2: float = 0.0
	var lfo: float = 0.5
	var target: float = 0.5
	var xf: int = RATE / 2
	for i in n + RATE + xf:
		var white: float = _rng.randf() * 2.0 - 1.0
		lp1 += a_fast * (white - lp1)
		lp2 += a_slow * (white - lp2)
		if i % lfo_rate == 0:
			target = _rng.randf_range(lfo_min, 1.0)
		lfo += 0.0004 * (target - lfo)
		var v: float = (lp2 * mix_slow + (lp1 - lp2) * mix_fast * lfo) * gain
		var j: int = i - RATE
		if j < 0:
			continue
		if j < n:
			var w: float = 1.0
			if j < xf:
				w = float(j) / xf
			buf[j] += v * w
		else:
			var k: int = j - n
			buf[k] += v * (1.0 - float(k) / xf)


func _stream_water(buf: PackedFloat32Array, level: float) -> void:
	_noise_layer(buf, 0.16 * level, 0.08, 0.012, 0.55, 0.9, 1100, 0.2)


func _rain(buf: PackedFloat32Array, level: float) -> void:
	_noise_layer(buf, 0.10 * level, 0.35, 0.04, 0.6, 0.35, 3000, 0.6)


func _breeze(buf: PackedFloat32Array, level: float) -> void:
	_noise_layer(buf, 0.12 * level, 0.02, 0.004, 0.8, 0.5, 9000, 0.1)


## Giọt nước / hạt mưa: tiếng "tách" ngắn vút lên.
func _drop(buf: PackedFloat32Array, start: int) -> void:
	var n: int = buf.size()
	var f0: float = _rng.randf_range(700.0, 1300.0)
	var amp: float = _rng.randf_range(0.02, 0.05)
	var length: int = int(0.09 * RATE)
	var ph: float = 0.0
	for i in length:
		var t: float = float(i) / length
		ph += TAU * f0 * (1.0 + 1.2 * t) / RATE
		buf[(start + i) % n] += sin(ph) * amp * exp(-t * 5.0) * minf(1.0, i / 20.0)


## Chim: 2-5 tiếng "chíp" vút lên.
func _bird(buf: PackedFloat32Array, start: int) -> void:
	var n: int = buf.size()
	var count: int = _rng.randi_range(2, 5)
	var base: float = _rng.randf_range(2300.0, 3400.0)
	var amp: float = _rng.randf_range(0.025, 0.045)
	var pos: int = start
	for c in count:
		var length: int = int(_rng.randf_range(0.05, 0.1) * RATE)
		var up: float = _rng.randf_range(0.3, 0.7)
		var ph: float = 0.0
		for i in length:
			var t: float = float(i) / length
			var f: float = base * (1.0 + up * sin(t * PI * 0.5)) + 180.0 * sin(t * 40.0)
			ph += TAU * f / RATE
			var env: float = sin(t * PI)
			buf[(pos + i) % n] += sin(ph) * amp * env * env
		pos += length + int(_rng.randf_range(0.06, 0.16) * RATE)


## Dế: chuỗi xung ngắn ~4 kHz, từng tràng 0,3-0,6 s, nghỉ ngẫu nhiên.
func _crickets(buf: PackedFloat32Array) -> void:
	var n: int = buf.size()
	var pos: int = _rng.randi_range(0, RATE)
	while pos < n:
		var f: float = _rng.randf_range(3900.0, 4500.0)
		var amp: float = _rng.randf_range(0.006, 0.012)
		var length: int = int(_rng.randf_range(0.3, 0.6) * RATE)
		var w: float = TAU * f / RATE
		for i in length:
			var gate: float = maxf(0.0, sin(TAU * 28.0 * i / RATE))
			var env: float = sin(PI * float(i) / length)
			buf[(pos + i) % n] += sin(w * i) * amp * gate * env
		pos += length + int(_rng.randf_range(0.5, 1.6) * RATE)


func _load_setting() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		enabled = bool(c.get_value("audio", "music", true))


func _save_setting() -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)
	c.set_value("audio", "music", enabled)
	c.save(SETTINGS)
