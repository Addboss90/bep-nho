# Nhạc nền (music.gd) — Claude acc2 tự soạn, Codex gắn

Nhạc chill êm dịu theo ý chủ: vòng 29 giây, 66 nhịp/phút, Cmaj7-Am7-Fmaj7-G6, đệm êm + giai điệu hộp nhạc thưa + tiếng suối róc rách + giọt nước + chim líu lo. Tạo bằng code trong luồng phụ lúc mở game (~1,5 giây trên PC, điện thoại chậm hơn vài giây — nhạc chỉ vào trễ, không giật), lặp liền mạch; tự tạm dừng khi app vào nền. Không dùng file nhạc của ai.

## Gắn vào main.gd
```
var music = preload("res://music.gd").new()
add_child(music)            # tự phát nếu người chơi chưa tắt
```
Nút bật/tắt (thanh trên cùng hoặc cài đặt): `btn.text = "🎵" if music.toggle() else "🔇"`.
Lựa chọn được nhớ trong user://settings.cfg (mục audio/music). Âm lượng: `music.volume_db` (mặc định -12 dB).
Nên tạm dừng khi app vào nền: NOTIFICATION_APPLICATION_PAUSED -> `music._player.stream_paused = true`, RESUMED -> false.

## Đã thử (bản sao Godot 4.8)
Tạo xong 1469 ms, dài 29,1 s, đỉnh 10981/32767 (không vỡ tiếng), tắt/bật đúng.