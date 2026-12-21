# Hướng dẫn chơi lần đầu (tutorial.gd) — acc3 làm, đã gắn sẵn trong integration/main_full.gd

3 bước có bong bóng chữ + ngón tay nhún: chạm MÁY → ghép 2 món giống nhau → kéo món vào khách. Không chặn thao tác
(lớp phủ không nhận chạm, trừ nút "Bỏ qua hướng dẫn"). Xong/bỏ qua thì ghi user://bep_nho_tutorial_done, không hiện lại.

## Gắn
```
var tut = preload("res://tutorial.gd").new()
add_child(tut)                                   # cuối _ready(), sau _refresh()
tut.start({"spawn": cells[0], "merge": grid, "deliver": orders})
# tut.notify("spawn") sau khi chạm máy thành công; tut.notify("merge") khi ghép; tut.notify("deliver") khi giao đơn
```
## Đã thử
Bản sao Godot 4.8: 3 bước chuyển đúng, xong ghi dấu, mở lại không hiện; ảnh màn hình: bong bóng + ngón tay đúng chỗ.
