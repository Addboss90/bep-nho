# Cửa hàng quà (shop_panel.gd) — nạp ẢO, không phải tiền thật. Claude làm client, Codex thêm server.

Chủ yêu cầu: bấm gói (100 / 200 năng lượng, 500 xu) -> client gửi lệnh lên máy chủ Bếp Nhỏ -> máy chủ LUÔN duyệt -> client được cộng.
Giao diện ghi "Quà của bếp", "Nhận ...", không giá tiền, không giống màn thanh toán thật.

## Client (gắn vào main.gd)
```
var shop = preload("res://shop_panel.gd").new()
add_child(shop)
shop.setup(client_id)
shop.granted.connect(_on_shop_granted)
# nút "QUÀ" (vd. cạnh ô xu) -> shop.open()

func _on_shop_granted(grant_id: String, energy_add: int, coins_add: int) -> void:
    energy += energy_add      # ĐƯỢC vượt MAX_ENERGY
    coins += coins_add
    _refresh(); _save_game()
    shop.acknowledge_grant(grant_id) # Chỉ xác nhận sau khi tiến trình đã lưu bền vững
```
Mã grant đang chờ được lưu trong `user://bep_nho_shop_pending.json` và thử lại bằng cùng grant_id. main.gd lưu grant đã áp dụng cùng game state để phản hồi lặp không cộng quà lần hai. Chỉ gọi `acknowledge_grant` sau khi `_save_game()` thành công.

## Server (server.py, Codex thêm)
POST /api/v1/shop/claim  body {"client_id": 32 hex, "pack": "energy_100"|"energy_200"|"coins_500", "grant_id": 32 hex}
-> 200 {"ok": true, "grant_id": <như gửi lên>, "energy_add": N, "coins_add": M}; pack lạ -> 400.
- Bảng grants(grant_id PRIMARY KEY, client_id, pack, at). grant_id đã có -> trả lại đúng kết quả cũ (client tự bỏ qua, không cộng trùng).
- validate_state: energy cho phép 0..9999.
- Gói nằm ở 1 dict trên server (giống PACKS trong shop_panel.gd) để sau đổi giá trị không cần build lại APK... (client vẫn hiện tên gói theo PACKS).

## Đã thử
Bản sao + máy chủ giả cục bộ: nhận 100 năng lượng (12 -> 112... cộng đúng), bấm gói thứ 2 khi đang chờ bị chặn (không gửi trùng),
nhận 500 xu đúng, gói lạ bị từ chối ở client. Chưa thử với máy chủ VPS vì endpoint chưa có.
