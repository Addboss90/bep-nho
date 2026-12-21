"""Cắt ảnh lưới đồ vật isometric (nền trong suốt) thành từng món, giữ trọn món kể cả khi lấn sang ô bên.
Dùng: python -I cat_khu.py <ảnh.png> <hàng> <cột> <thư mục ra> <tiền tố>
Ra: <tiền tố>_<hàng>_<cột>.png (rộng tối đa 384px). Mỗi mảng hình thuộc ô chứa tâm của nó."""
import sys
from collections import deque
import numpy as np
from PIL import Image

src, rows, cols, out, pre = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5]
im = Image.open(src).convert("RGBA")
a = np.array(im)
h, w = a.shape[:2]
mask = a[:, :, 3] > 40
# gán nhãn trên ảnh thu 1/2
sm = mask[::2, ::2]
H, W = sm.shape
lab = np.zeros((H, W), dtype=np.int32)
n = 0
for y0, x0 in zip(*np.nonzero(sm)):
    if lab[y0, x0]:
        continue
    n += 1
    lab[y0, x0] = n
    q = deque([(y0, x0)])
    while q:
        y, x = q.popleft()
        for yy in (y - 1, y, y + 1):
            for xx in (x - 1, x, x + 1):
                if 0 <= yy < H and 0 <= xx < W and sm[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    q.append((yy, xx))
full = np.repeat(np.repeat(lab, 2, axis=0), 2, axis=1)[:h, :w]
# mỗi điểm ảnh thuộc ô nào: theo tâm mảng; mảng quá rộng/cao (2 món dính nhau) thì chia theo vị trí điểm
cellmap = np.full((h, w), -1, dtype=np.int32)
yy_idx = np.minimum(rows - 1, (np.arange(h) * rows // h))[:, None]
xx_idx = np.minimum(cols - 1, (np.arange(w) * cols // w))[None, :]
pos_cell = yy_idx * cols + xx_idx
for i in range(1, n + 1):
    ys, xs = np.nonzero(lab == i)
    if ys.size < 30:
        continue
    sel = full == i
    wide = (xs.max() - xs.min()) * 2 > 1.25 * w / cols or (ys.max() - ys.min()) * 2 > 1.25 * h / rows
    if wide:
        cellmap[sel] = pos_cell[sel] if False else np.broadcast_to(pos_cell, (h, w))[sel]
    else:
        r = min(rows - 1, int(ys.mean() * 2 * rows / h))
        cc = min(cols - 1, int(xs.mean() * 2 * cols / w))
        cellmap[sel] = r * cols + cc
cells = {}
for k in np.unique(cellmap):
    if k >= 0:
        cells[(int(k) // cols, int(k) % cols)] = int(k)
for (r, c), k in sorted(cells.items()):
    sel = cellmap == k
    if sel.sum() < 200:
        continue
    # nới 2px để giữ viền mờ
    d = sel.copy()
    for _ in range(2):
        e = d.copy()
        e[1:] |= d[:-1]; e[:-1] |= d[1:]; e[:, 1:] |= d[:, :-1]; e[:, :-1] |= d[:, 1:]
        d = e
    part = a.copy()
    part[~d, 3] = 0
    ys, xs = np.nonzero(d & (a[:, :, 3] > 0))
    crop = Image.fromarray(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    if crop.size[0] > 384:
        crop = crop.resize((384, int(crop.size[1] * 384 / crop.size[0])), Image.LANCZOS)
    crop.save("%s/%s_%d_%d.png" % (out, pre, r, c))
    print(r, c, crop.size)
