# Hộp HẾT NĂNG LƯỢNG (energy_popup.gd) — acc3, 21/12

Chạm máy khi năng lượng = 0 -> hộp "⚡ Hết năng lượng!": bao lâu nữa có lại 1, bao lâu thì đầy, nút 🎁 MỞ QUÀ (mở shop) và "Chờ hồi".
Không làm phiền: hiện xong thì 45 giây sau mới hiện lại. Gắn bằng integration/va_giai_doan2.py (tự thêm vào main.gd).
Test: tests test_energy_pop (5/5): hiện khi hết, không hiện lại trong 45 giây, có năng lượng thì chạm máy bình thường.
