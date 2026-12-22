extends RefCounted
## BẢN BẠN BÈ (acc3 22/12/2026, chủ yêu cầu): một mã nguồn, 2 bản xuất.
##   - Bản gốc (vợ chủ): mọi hàm ở đây trả nguyên chữ/ảnh/đường dẫn đưa vào, không đổi gì.
##   - Bản bạn bè (preset "Android Ban Be", custom_features="banbe"): vao_game.gd hỏi 2 câu trước khi vào game
##     (người chơi nam/nữ; con trai/con gái + tên bé), bé đó thay vai Nhi Anh ở mọi chỗ.
## Thêm câu chữ mới có "Nhi Anh" / "mẹ" / "Chồng" thì bọc bằng Vai.t("...").

const FILE := "user://bep_nho_gia_dinh.json"
const SERVER_BAN_BE := "https://116.118.3.75:8302"
const CERT_BAN_BE := "res://server_cert_banbe.pem"
const WEB_BAN_BE := "https://github.com/Addboss90/bep-nho-ban-be/releases"
const NAME_MAX := 14
const IMG_GAI := "res://assets/customers/6.png"
const IMG_TRAI := "res://assets/customers/8.png"

static var _hs := {}


static func ban_be() -> bool:
    return OS.has_feature("banbe") or bool(ProjectSettings.get_setting("bep_nho/ban_be", false))


## {"nguoi": "nam"/"nu", "con": "trai"/"gai", "ten": String}; {} = chưa trả lời / file hỏng.
static func ho_so() -> Dictionary:
    if _hs.is_empty() and FileAccess.file_exists(FILE):
        var js := JSON.new()
        if js.parse(FileAccess.get_file_as_string(FILE)) == OK and js.data is Dictionary:
            var d: Dictionary = js.data
            var ten := sach_ten(str(d.get("ten", "")))
            if str(d.get("nguoi", "")) in ["nam", "nu"] and str(d.get("con", "")) in ["trai", "gai"] and not ten.is_empty():
                _hs = {"nguoi": str(d["nguoi"]), "con": str(d["con"]), "ten": ten}
    return _hs


static func luu(nguoi: String, con: String, ten: String) -> bool:
    var hs := {"nguoi": nguoi, "con": con, "ten": sach_ten(ten)}
    var f := FileAccess.open(FILE, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(hs))
    f.close()
    _hs = hs
    return true


## Bỏ xuống dòng, ký tự điều khiển, dấu % (nhiều câu chữ dùng định dạng %s), khoảng trắng thừa.
static func sach_ten(s: String) -> String:
    var out := ""
    for ch in s:
        out += " " if ch.unicode_at(0) < 32 or ch == "%" else ch
    while out.contains("  "):
        out = out.replace("  ", " ")
    return out.strip_edges().left(NAME_MAX).strip_edges()


static func la_ba() -> bool:
    return ban_be() and str(ho_so().get("nguoi", "")) == "nam"


static func con_trai() -> bool:
    return ban_be() and str(ho_so().get("con", "")) == "trai"


static func ten_be() -> String:
    return str(ho_so().get("ten", "Bé")) if ban_be() else "Nhi Anh"


## Đổi câu chữ gốc (viết cho mẹ của Nhi Anh) sang đúng gia đình người chơi. Tên bé thay SAU CÙNG.
static func t(s: String) -> String:
    if not ban_be():
        return s
    if la_ba():
        for c in [
            ["ba bắt con phải hướng dẫn cho mẹ", "\u0001 bảo con phải hướng dẫn cho ba"],
            ["bóc lột ba", "năn nỉ \u0001"],
            ["ngủ sớm đẹp da", "ngủ sớm cho khoẻ"],
            ["BÓC LỘT CHỒNG", "NĂN NỈ VỢ"], ["Bóc lột chồng", "Năn nỉ vợ"], ["bóc lột chồng", "năn nỉ vợ"], ["bóc lột", "năn nỉ"],
            ["chồng lo hết", "vợ lo hết"],
            ["CHỒNG", "VỢ"], ["Chồng", "Vợ"],
            ["Mẹ", "Ba"], ["mẹ", "ba"],
            ["\u0001", "mẹ"],
        ]:
            s = s.replace(c[0], c[1])
    return s.replace("Nhi Anh", ten_be())


static func anh_be() -> String:
    return IMG_TRAI if con_trai() else IMG_GAI


static func anh_huong_dan() -> String:
    return anh_be() if ban_be() else "res://assets/guide_nhi_anh.png"


## ảnh nút + cửa hàng: Chồng, hoặc Vợ nếu người chơi là nam
static func anh_ban_doi() -> String:
    return "res://assets/vo.png" if la_ba() else "res://assets/chong.png"


## Khách số 6 là bé của gia đình. Con trai thì dùng ảnh bé trai (số 8), khách số 8 đổi thành bé gái cho khỏi trùng mặt.
static func ten_khach(who: int, goc: String) -> String:
    if ban_be() and who == 6:
        return ten_be()
    if con_trai() and who == 8:
        return "Bé Na"
    return goc


static func so_anh_khach(who: int) -> int:
    if con_trai() and (who == 6 or who == 8):
        return 14 - who
    return who


static func server(goc: String) -> String:
    return SERVER_BAN_BE if ban_be() else goc


static func cert(goc: String) -> String:
    return CERT_BAN_BE if ban_be() else goc
