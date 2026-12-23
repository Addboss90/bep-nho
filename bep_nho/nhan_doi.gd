extends Button
## Nút nhân đôi của máy (acc3 23/12/2026). x1 -> x2 -> x4 -> x1. x2: tốn 2 năng lượng, món ra cao hơn 1 bậc; x4: tốn 4, cao hơn 2 bậc.
## Giá trị ngang nhau, chỉ bớt số lần chạm và đỡ đầy bàn. Phần thưởng của các lần ghép được bỏ qua thì trả bù (bu()).
## Thiếu năng lượng thì tự hạ mức. Chuỗi có nguyên liệu phụ ở bậc bỏ qua thì tự hạ mức (không né công thức).
## Lưu ở tệp riêng, KHÔNG vào bản lưu chính nên máy chủ khỏi đổi.

const Chains := preload("res://merge_chains.gd")
const Nut3D := preload("res://nut3d.gd")
const BAT := false   # CHỜ CHỦ CHỌN (23/12): true = mở nút máy x2 / x4
const CAP_X2 := 5    # bếp cấp 5 mới hiện nút (từ đây khách đòi món bậc 5-6)
const CAP_X4 := 9
const PATH := "user://bep_nho_nhan_doi.txt"
const MAU := [Color("#7d8a96"), Color("#f0912b"), Color("#d8463c")]

var muc := 0         # 0 = x1, 1 = x2, 2 = x4
var _game: Node

func setup(game: Node) -> void:
	_game = game
	custom_minimum_size.x = 74
	muc = clampi(FileAccess.get_file_as_string(PATH).to_int(), 0, 2) if FileAccess.file_exists(PATH) else 0
	pressed.connect(_doi)
	cap_nhat()

func cao_nhat() -> int:
	if not BAT:
		return 0
	var cap := int(_game.kitchen_level)
	return 2 if cap >= CAP_X4 else (1 if cap >= CAP_X2 else 0)

## Mức đang chạy (0..2), đã tính cấp bếp.
func muc_dung() -> int:
	return mini(muc, cao_nhat())

## Mức thật cho 1 lần chạm: hạ dần khi thiếu năng lượng hoặc món vượt bậc phải có nguyên liệu phụ.
func muc_cho(kind: int, tier: int, energy: int) -> int:
	var k := muc_dung()
	while k > 0 and (energy < (1 << k) or not _duoc(kind, tier, k)):
		k -= 1
	return k

static func _duoc(kind: int, tier: int, k: int) -> bool:
	for j in range(1, k + 1):
		if not Chains.valid(kind, tier + j) or not Chains.needs(kind, tier + j).is_empty():
			return false
	return true

## Thưởng của các lần ghép đã bỏ qua: 2^(k-j) lần ghép ra món bậc tier+j. Ghép ra bậc 3 trở lên được 1 năng lượng.
static func bu(tier: int, k: int) -> Dictionary:
	var r := {"ghep": 0, "xu": 0, "nl": 0}
	for j in range(1, k + 1):
		var n := 1 << (k - j)
		r["ghep"] += n
		r["xu"] += n * (tier + j)
		if tier + j >= 3:
			r["nl"] += n
	return r

func _doi() -> void:
	muc = (muc_dung() + 1) % (cao_nhat() + 1)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(str(muc))
	cap_nhat()
	_game.sfx.play("spawn")
	_game.status_label.text = ["Máy về x1: 1 năng lượng, món bậc 1.", "Máy x2: tốn 2 năng lượng, món ra cao hơn 1 bậc.", "Máy x4: tốn 4 năng lượng, món ra cao hơn 2 bậc."][muc]
	_game._o_cu.clear()   # vẽ lại nhãn năng lượng trên các máy
	_game._refresh()

func cap_nhat() -> void:
	visible = cao_nhat() > 0
	if not visible:
		return
	var m := muc_dung()
	if text == "MÁY x%d" % (1 << m):
		return
	text = "MÁY x%d" % (1 << m)
	Nut3D.lap_khung(self, preload("res://assets/nut/nhandoi.png"), MAU[m], Color.WHITE)
