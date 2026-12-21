extends CanvasLayer
## Tự cập nhật trong game (chủ yêu cầu 21/12/2026, Claude acc2):
## tải APK mới về user://update.apk ngay trong game (có thanh tiến trình), kiểm tra SHA-256 khớp manifest,
## rồi mở trình cài đặt Android (FileProvider của Godot) -> người chơi chỉ bấm "Cập nhật".
## Cần quyền REQUEST_INSTALL_PACKAGES (export_presets: permissions/request_install_packages=true).
## Dự phòng: nút "Tải bằng trình duyệt" nếu máy không mở được trình cài đặt.

signal closed

const APK_PATH := "user://update.apk"

var _http: HTTPRequest
var _panel: PanelContainer
var _title: Label
var _bar: ProgressBar
var _info: Label
var _btn_main: Button
var _btn_close: Button
var _url := ""
var _sha := ""
var _busy := false


func _ready() -> void:
	layer = 60
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(340, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#20303d")
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 26)
	_bar.min_value = 0.0
	_bar.max_value = 100.0
	box.add_child(_bar)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 14)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_info)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_btn_main = Button.new()
	_btn_main.custom_minimum_size = Vector2(150, 48)
	_btn_main.pressed.connect(_on_main)
	row.add_child(_btn_main)
	_btn_close = Button.new()
	_btn_close.text = "Để sau"
	_btn_close.custom_minimum_size = Vector2(110, 48)
	_btn_close.pressed.connect(_on_close)
	row.add_child(_btn_close)
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 0.0
	_http.download_file = APK_PATH
	_http.request_completed.connect(_on_done)
	add_child(_http)
	cleanup()


## Xoá file APK cũ đã cài xong (gọi lúc mở game).
func cleanup() -> void:
	if FileAccess.file_exists(APK_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(APK_PATH))


## Bắt đầu tải. tls: TLSOptions đã ghim chứng chỉ máy chủ (network_service.tls_options()).
func start(url: String, sha256: String, tls: TLSOptions, version_name: String) -> void:
	if _busy:
		return
	_url = url
	_sha = sha256.to_lower()
	visible = true
	_title.text = "Cập nhật Bếp Nhỏ " + version_name
	_bar.value = 0.0
	_info.text = "Đang tải bản mới..."
	_btn_main.text = "Huỷ"
	_btn_main.disabled = false
	_btn_close.visible = false
	if tls != null:
		_http.set_tls_options(tls)
	cleanup()
	var err := _http.request(url)
	if err != OK:
		_fail("Không bắt đầu tải được (mã %d)." % err)
		return
	_busy = true


func _process(_delta: float) -> void:
	if not _busy:
		return
	var total: int = _http.get_body_size()
	var got: int = _http.get_downloaded_bytes()
	if total > 0:
		_bar.value = 100.0 * got / total
		_info.text = "Đang tải: %.1f / %.1f MB" % [got / 1048576.0, total / 1048576.0]
	else:
		_info.text = "Đang tải: %.1f MB" % (got / 1048576.0)


func _on_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("Tải không thành công (lỗi %d / %d). Kiểm tra mạng rồi thử lại." % [result, code])
		return
	_bar.value = 100.0
	if not _sha.is_empty():
		var got_sha: String = FileAccess.get_sha256(APK_PATH).to_lower()
		if got_sha != _sha:
			cleanup()
			_fail("File tải về bị lỗi (không khớp mã kiểm tra). Thử tải lại.")
			return
	_info.text = "Tải xong! Bấm \"Cài đặt\", rồi chọn Cập nhật trên màn hình Android."
	_btn_main.text = "Cài đặt"
	_btn_close.visible = true
	_install()


func _install() -> void:
	var path: String = ProjectSettings.globalize_path(APK_PATH)
	if OS.get_name() != "Android":
		_info.text = "Đã tải xong (chỉ cài được trên điện thoại Android)."
		return
	var err := OS.shell_open(path)
	if err != OK:
		_info.text = "Máy chưa mở được trình cài đặt. Bấm \"Tải bằng trình duyệt\"."
		_btn_main.text = "Tải bằng trình duyệt"


func _fail(msg: String) -> void:
	_busy = false
	_info.text = msg
	_btn_main.text = "Thử lại"
	_btn_close.visible = true


func _on_main() -> void:
	match _btn_main.text:
		"Huỷ":
			_http.cancel_request()
			_busy = false
			cleanup()
			_on_close()
		"Thử lại":
			_busy = false
			var t: String = _title.text.trim_prefix("Cập nhật Bếp Nhỏ ")
			start(_url, _sha, null, t)
		"Cài đặt":
			_install()
		"Tải bằng trình duyệt":
			OS.shell_open(_url)


func _on_close() -> void:
	visible = false
	closed.emit()
