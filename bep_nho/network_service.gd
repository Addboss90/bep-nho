extends Node

signal update_available(version_code: int, version_name: String, apk_url: String, notes: String)
signal update_current(version_name: String)
signal update_failed(message: String)
signal remote_state_loaded(found: bool, state: Dictionary)
signal remote_state_saved(ok: bool, revision: int)
signal remote_state_conflict(state: Dictionary, revision: int)

const Vai := preload("res://vai.gd")   # chữ/ảnh theo gia đình (bản bạn bè); bản gốc giữ nguyên
const SERVER_URL := "https://116.118.3.75:8301"
const TLS_CERT_PATH := "res://server_cert.pem"

var server_url: String = Vai.server(SERVER_URL)
var _update_http: HTTPRequest
var _state_http: HTTPRequest
var _state_busy := false
var _state_mode := ""
var _pending_state_body := ""
var _pending_state_client_id := ""
var _pending_state_revision := 0
var _inflight_revision := 0
var _inflight_state_body := ""
var _queued_client_id := ""
var _current_version_code := 1
var _tls_options: TLSOptions
var _tls_ready := false
var latest_sha256 := ""

func _ready() -> void:
    var certificate := X509Certificate.new()
    var cert_error := certificate.load(Vai.cert(TLS_CERT_PATH))
    if cert_error == OK:
        _tls_options = TLSOptions.client(certificate)
        _tls_ready = true
    else:
        push_error("network_service: không tải được %s (mã %d)." % [Vai.cert(TLS_CERT_PATH), cert_error])
        call_deferred("_emit_missing_certificate")

    _update_http = HTTPRequest.new()
    _update_http.timeout = 20.0
    if _tls_options != null:
        _update_http.set_tls_options(_tls_options)
    _update_http.request_completed.connect(_on_update_completed)
    add_child(_update_http)

    _state_http = HTTPRequest.new()
    _state_http.timeout = 20.0
    if _tls_options != null:
        _state_http.set_tls_options(_tls_options)
    _state_http.request_completed.connect(_on_state_completed)
    add_child(_state_http)

func tls_options() -> TLSOptions:
    return _tls_options

func _emit_missing_certificate() -> void:
    update_failed.emit("Thiếu chứng chỉ máy chủ")

var _update_busy := false

func check_update(current_version_code: int) -> void:
    if not _tls_ready:
        update_failed.emit("Thiếu chứng chỉ máy chủ")
        return
    _current_version_code = current_version_code
    if _update_busy:
        return   # đang hỏi rồi, kết quả sẽ về qua _on_update_completed
    var err := _update_http.request(server_url + "/manifest.json")
    _update_busy = err == OK
    if err != OK:
        update_failed.emit("Không gửi được yêu cầu kiểm tra bản mới.")

func _on_update_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    _update_busy = false
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
        update_failed.emit("Chưa kết nối được máy chủ cập nhật.")
        return
    var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
    if not (parsed is Dictionary):
        update_failed.emit("Thông tin phiên bản trên máy chủ không hợp lệ.")
        return
    var version_code := int(parsed.get("version_code", 0))
    var version_name := str(parsed.get("version_name", ""))
    var apk_url := str(parsed.get("apk_url", ""))
    if version_code <= 0 or version_name.is_empty() or not apk_url.begins_with(server_url + "/"):
        update_failed.emit("Manifest thiếu phiên bản hoặc đường dẫn APK không hợp lệ.")
        return
    latest_sha256 = str(parsed.get("sha256", ""))
    if version_code > _current_version_code:
        update_available.emit(version_code, version_name, apk_url, str(parsed.get("notes", "")))
    else:
        update_current.emit(version_name)

func load_state(client_id: String) -> void:
    if not _tls_ready:
        update_failed.emit("Thiếu chứng chỉ máy chủ")
        return
    if _state_busy:
        _queued_client_id = client_id
        return
    _state_busy = true
    _state_mode = "load"
    var url := server_url + "/api/v1/state?client_id=" + client_id.uri_encode()
    var err := _state_http.request(url)
    if err != OK:
        _state_busy = false
        remote_state_loaded.emit(false, {})

func save_state(client_id: String, state: Dictionary, revision: int = 0) -> void:
    if not _tls_ready:
        remote_state_saved.emit(false, revision)
        update_failed.emit("Thiếu chứng chỉ máy chủ")
        return
    _pending_state_client_id = client_id
    _pending_state_revision = revision
    _pending_state_body = JSON.stringify({"client_id": client_id, "state": state})
    _send_pending_state()

func _send_pending_state() -> void:
    if _state_busy or _pending_state_body.is_empty():
        return
    _state_busy = true
    _state_mode = "save"
    _inflight_revision = _pending_state_revision
    _inflight_state_body = _pending_state_body
    var headers := PackedStringArray(["Content-Type: application/json"])
    var err := _state_http.request(server_url + "/api/v1/state", headers, HTTPClient.METHOD_POST, _inflight_state_body)
    if err != OK:
        _state_busy = false
        _state_mode = ""
        remote_state_saved.emit(false, _inflight_revision)
        return

func _on_state_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    var mode := _state_mode
    _state_busy = false
    _state_mode = ""
    if mode == "load":
        var found := false
        var state: Dictionary = {}
        if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
            var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
            if parsed is Dictionary and bool(parsed.get("found", false)) and parsed.get("state", {}) is Dictionary:
                found = true
                state = parsed["state"]
        remote_state_loaded.emit(found, state)
    elif mode == "save":
        if result == HTTPRequest.RESULT_SUCCESS and response_code == 409:
            var conflict: Variant = JSON.parse_string(body.get_string_from_utf8())
            if conflict is Dictionary and conflict.get("state", {}) is Dictionary:
                var latest_revision := int(conflict.get("current_revision", 0))
                if _pending_state_body == _inflight_state_body or _pending_state_revision < latest_revision:
                    _pending_state_body = ""
                    _pending_state_client_id = ""
                    _pending_state_revision = 0
                    remote_state_conflict.emit(conflict["state"], latest_revision)
            else:
                remote_state_saved.emit(false, _inflight_revision)
        else:
            var ok := result == HTTPRequest.RESULT_SUCCESS and response_code == 200
            if ok and _pending_state_body == _inflight_state_body:
                _pending_state_body = ""
                _pending_state_client_id = ""
                _pending_state_revision = 0
            remote_state_saved.emit(ok, _inflight_revision)
    if not _queued_client_id.is_empty():
        var next_id := _queued_client_id
        _queued_client_id = ""
        load_state(next_id)
    elif not _pending_state_body.is_empty() and _pending_state_body != _inflight_state_body:
        _send_pending_state()
