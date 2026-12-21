# acc3 đề xuất cho server.py (Codex tự dán, acc3 không sửa server/):
# thay hàm validate_state cũ bằng hàm này. Khác bản cũ: energy tối đa 9999 (quà),
# nhận thêm khoá "generators", "orders", "chests" (bản 0.4.0); save cũ 0.3.0 không có các khoá này vẫn hợp lệ.

def _is_int(v):
    return isinstance(v, int) and not isinstance(v, bool)

def _is_num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)

def validate_state(state):
    if not isinstance(state, dict):
        return "state must be an object"
    board = state.get("board")
    kinds = state.get("board_kinds")
    if not isinstance(board, list) or len(board) != 49:
        return "board must contain 49 cells"
    if not isinstance(kinds, list) or len(kinds) != 49:
        return "board_kinds must contain 49 cells"
    for tier, kind in zip(board, kinds):
        if not _is_int(tier) or tier < 0 or tier > 7:
            return "invalid item tier"
        if not _is_int(kind) or (kind != -1 and not 0 <= kind <= 6):
            return "invalid item kind"
        if (tier == 0) != (kind == -1):
            return "empty-cell item kind mismatch"
    for key, low, high in (
        ("energy", 0, 9999),
        ("coins", 0, 2_000_000_000),
        ("served", 0, 2_000_000_000),
        ("kitchen_level", 1, 2_000_000_000),
        ("orders_on_level", 0, 3),
        ("order_tier", 2, 6),
    ):
        value = state.get(key)
        if not _is_int(value) or not low <= value <= high:
            return "invalid " + key
    progress = state.get("energy_progress", 0)
    if not _is_num(progress) or not 0 <= progress < 30:
        return "invalid energy_progress"

    gens = state.get("generators", [])
    if not isinstance(gens, list) or len(gens) > 49:
        return "invalid generators"
    seen = set()
    for g in gens:
        if not isinstance(g, dict):
            return "invalid generator"
        cell = g.get("cell")
        if not _is_int(cell) or not 0 <= cell < 49 or cell in seen:
            return "invalid generator cell"
        seen.add(cell)
        gk = g.get("kinds")
        if not isinstance(gk, list) or not 1 <= len(gk) <= 7 or not all(_is_int(k) and 0 <= k <= 6 for k in gk):
            return "invalid generator kinds"
        for key, low, high in (("charges", 0, 99), ("max", 1, 99)):
            if not _is_int(g.get(key)) or not low <= g.get(key) <= high:
                return "invalid generator " + key
        if not _is_num(g.get("recharge", 0)) or not 0 <= g.get("recharge", 0) <= 86400:
            return "invalid generator recharge"
        if not _is_int(g.get("refill_at", 0)) or g.get("refill_at", 0) < 0:
            return "invalid generator refill_at"

    orders = state.get("orders", [])
    if not isinstance(orders, list) or len(orders) > 3:
        return "invalid orders"
    for o in orders:
        if not isinstance(o, dict) or not all(_is_int(o.get(k)) for k in ("kind", "tier", "who")):
            return "invalid order"
        if not (0 <= o["kind"] <= 6 and 1 <= o["tier"] <= 7 and 0 <= o["who"] <= 99):
            return "invalid order values"

    chests = state.get("chests", [])
    if not isinstance(chests, list) or len(chests) > 100 or not all(_is_int(c) and 2 <= c <= 999 for c in chests):
        return "invalid chests"
    return None
