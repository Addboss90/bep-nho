extends RefCounted
## Việc kế tiếp (acc3 23/12/2026): 2 dòng dưới bàn chỉ sẵn việc nên làm ngay, thay cho câu hướng dẫn cố định.
## Dòng 1: đơn gần xong nhất. Dòng 2: việc xây kế tiếp. Chỉ đọc game, không đổi gì. Người mới (dưới DON_DAU đơn) vẫn thấy câu cũ.

const Chains := preload("res://merge_chains.gd")
const DON_DAU := 3

static func chu(game: Node) -> String:
	if int(game.served) < DON_DAU:
		return ""
	return _don(game) + "\n" + _xay(game)

static func _don(game: Node) -> String:
	var ord: Variant = game.orders
	var tot := {}; var thieu_it := 1 << 20
	for i in ord._orders.size():
		var o: Dictionary = ord._orders[i]
		var kind := int(o["kind"]); var tier := int(o["tier"])
		var ten: String = game.Vai.ten_khach(int(o["who"]), ord.CUSTOMERS[int(o["who"])][0])
		if ord.find_match(i) >= 0:
			return "✓ Món của %s có rồi, bấm thẻ khách để giao!" % ten
		var thieu: int = Chains.base_value(tier) - int(game.dish_info.units_on_board(kind, tier))
		if thieu < thieu_it:
			thieu_it = thieu
			tot = {"kind": kind, "tier": tier, "ten": ten}
	if tot.is_empty():
		return ""
	var mon := Chains.name_of(tot["kind"], tot["tier"])
	if thieu_it > 0:
		if game.gens.nearest_empty(game.board, 0) < 0:
			return "Bàn đầy rồi: ghép, cất KHO hoặc bán bớt món nhé"
		return "Gần xong nhất: %s cho %s, thiếu %d %s" % [mon, tot["ten"], thieu_it, Chains.name_of(tot["kind"], 1)]
	var phu: Array = game.recipe_plan(tot["kind"], tot["tier"])["thieu"]
	if not phu.is_empty():
		return "Nấu %s cho %s: cần thêm %s" % [mon, tot["ten"], Chains.names_of(phu)]
	return "Đủ đồ nấu %s cho %s, ghép lại là giao được" % [mon, tot["ten"]]

static func _xay(game: Node) -> String:
	var t: Variant = game.town
	if t == null or t.all_done():
		return "Còn %d đơn nữa là lên bếp cấp %d" % [game.ORDERS_PER_LEVEL - int(game.orders_on_level), int(game.kitchen_level) + 1]
	var v: Dictionary = t.AREAS[t.area]["tasks"][t.done]
	var con := int(v["cost"]) - int(game.coins)
	if con <= 0:
		return "Đủ xu rồi: vào NHÀ HÀNG để \"%s\"" % v["name"]
	return "Còn %d xu nữa là được \"%s\"" % [con, v["name"]]
