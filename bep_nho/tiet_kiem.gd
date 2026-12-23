extends Node
## Đỡ nóng máy, đỡ tốn pin (3-b, 23/12): màn 90 / 120 Hz chỉ chạy 60 khung/giây;
## không chạm 15 giây thì hạ còn 30, chạm vào là trở lại ngay.
const CHO_GIAY := 15.0
const NGHI := 30
var _yen := 0.0
var _day := 0


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    var hz := DisplayServer.screen_get_refresh_rate()
    _day = 60 if hz > 65.0 else 0   # màn 60 Hz để vsync tự lo, đặt thêm mức 60 dễ bị giật
    Engine.max_fps = _day


func _input(_e: InputEvent) -> void:
    _yen = 0.0
    if Engine.max_fps != _day:
        Engine.max_fps = _day


func _process(d: float) -> void:
    _yen += d
    if _yen >= CHO_GIAY and Engine.max_fps != NGHI:
        Engine.max_fps = NGHI


func _exit_tree() -> void:
    Engine.max_fps = 0
