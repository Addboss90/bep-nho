"""Cắt ảnh lưới nhân vật (ChatGPT vẽ) thành ảnh đại diện 256px.
Dùng: python -I cat_luoi.py <ảnh.png> <số thứ tự ô đầu> <thư mục ra> [hàng=3] [cột=3]
Ô i (trái->phải, trên->dưới) lưu thành <thư mục ra>/<đầu+i>.png. Tự xoá nền ô caro giả / nền đặc."""
import sys
from collections import deque
import numpy as np
from PIL import Image

src, start, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
rows = int(sys.argv[4]) if len(sys.argv) > 4 else 3
cols = int(sys.argv[5]) if len(sys.argv) > 5 else 3
a = np.array(Image.open(src).convert("RGBA"))
h, w = a.shape[:2]
if a[2, 2, 3] > 200:
    rgb = a[:, :, :3].astype(int)
    cand = ((rgb.max(axis=2) - rgb.min(axis=2)) < 22) & (rgb.min(axis=2) > 170)
    bg = np.zeros_like(cand)
    q = deque()
    for y in range(h):
        for x in (0, w - 1):
            if cand[y, x]:
                bg[y, x] = True; q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if cand[y, x] and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    # khe giữa các ô cũng là nền: gieo thêm hạt dọc đường chia lưới
    for k in range(1, cols):
        x = w * k // cols
        for y in range(h):
            if cand[y, x] and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    for k in range(1, rows):
        y = h * k // rows
        for x in range(w):
            if cand[y, x] and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= yy < h and 0 <= xx < w and cand[yy, xx] and not bg[yy, xx]:
                bg[yy, xx] = True; q.append((yy, xx))
    a[bg, 3] = 0
for r in range(rows):
    for c in range(cols):
        cell = a[h * r // rows:h * (r + 1) // rows, w * c // cols:w * (c + 1) // cols].copy()
        m = cell[:, :, 3] > 30
        # bỏ đốm nhiễu: chỉ giữ hàng/cột có đủ điểm
        ys = np.nonzero(m.sum(axis=1) > 3)[0]
        xs = np.nonzero(m.sum(axis=0) > 3)[0]
        crop = Image.fromarray(cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
        side = int(max(crop.size) * 1.06)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        # chân dung: canh đáy để vai chạm mép dưới như ảnh đại diện
        sq.paste(crop, ((side - crop.size[0]) // 2, side - crop.size[1]))
        n = start + r * cols + c
        sq.resize((256, 256), Image.LANCZOS).save("%s/%d.png" % (out, n))
        print(n, crop.size)
