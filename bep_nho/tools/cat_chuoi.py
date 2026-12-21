"""Cắt ảnh 1 hàng 7 món (ChatGPT vẽ, nền trong suốt) thành 7 icon vuông 256px.
Dùng: python -I cat_chuoi.py <ảnh.png> <id chuỗi: rau|banhmi|trung|cachua|sua|ngot|dacbiet> <thư mục ra> [số món=7]
Tách theo mảng hình liền nhau (không theo cột), mảnh nhỏ (khói, lá rời) gộp vào món gần nhất.
Nếu ảnh nền trắng/đặc thì tự xoá nền theo màu góc ảnh."""
import sys
import numpy as np
from PIL import Image
from collections import deque


def label(mask):
    """Gán nhãn mảng liền nhau (4 hướng). Trả (lab, n)."""
    h, w = mask.shape
    lab = np.zeros((h, w), dtype=np.int32)
    n = 0
    ys, xs = np.nonzero(mask)
    for y0, x0 in zip(ys.tolist(), xs.tolist()):
        if lab[y0, x0]:
            continue
        n += 1
        lab[y0, x0] = n
        q = deque([(y0, x0)])
        while q:
            y, x = q.popleft()
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    q.append((yy, xx))
    return lab, n


def dilate(m, it):
    for _ in range(it):
        d = m.copy()
        d[1:] |= m[:-1]; d[:-1] |= m[1:]; d[:, 1:] |= m[:, :-1]; d[:, :-1] |= m[:, 1:]
        m = d
    return m

src, cid, out = sys.argv[1], sys.argv[2], sys.argv[3]
count = int(sys.argv[4]) if len(sys.argv) > 4 else 7
im = Image.open(src).convert("RGBA")
a = np.array(im)
if a[2, 2, 3] > 200:
    # nền đặc hoặc ô caro giả (trắng/xám): điểm sáng, gần như không màu, nối liền với mép ảnh = nền
    rgb = a[:, :, :3].astype(int)
    cand = ((rgb.max(axis=2) - rgb.min(axis=2)) < 22) & (rgb.min(axis=2) > 170)
    h0, w0 = cand.shape
    bgm = np.zeros_like(cand)
    q = deque()
    for y in range(h0):
        for x in (0, w0 - 1):
            if cand[y, x] and not bgm[y, x]:
                bgm[y, x] = True; q.append((y, x))
    for x in range(w0):
        for y in (0, h0 - 1):
            if cand[y, x] and not bgm[y, x]:
                bgm[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= yy < h0 and 0 <= xx < w0 and cand[yy, xx] and not bgm[yy, xx]:
                bgm[yy, xx] = True; q.append((yy, xx))
    a[bgm, 3] = 0
    # viền 1px sáng còn sót quanh món -> làm mờ
    edge = dilate(bgm, 1) & ~bgm & cand
    a[edge, 3] = 90
mask = a[:, :, 3] > 30
# gán nhãn trên ảnh thu nhỏ 1/2 cho nhanh rồi phóng nhãn lên lại
small_mask = mask[::2, ::2]
lab_s, n = label(small_mask)
lab = np.repeat(np.repeat(lab_s, 2, axis=0), 2, axis=1)[:mask.shape[0], :mask.shape[1]] * mask
sizes = np.bincount(lab.ravel(), minlength=n + 1)[1:]
objs = []
for i in range(1, n + 1):
    xs_i = np.nonzero((lab_s == i).any(axis=0))[0] * 2
    objs.append((None, slice(int(xs_i.min()), int(xs_i.max()) + 2)) if xs_i.size else (None, slice(0, 0)))
# 'count' mảng lớn nhất = món; nhưng 1 món có thể vỡ thành nhiều mảng lớn -> gộp theo khoảng cách ngang
comps = []
for i in range(n):
    sl = objs[i]
    comps.append({"id": i + 1, "x0": sl[1].start, "x1": sl[1].stop, "size": sizes[i]})
comps.sort(key=lambda c: c["x0"])
groups = [[c] for c in comps if c["size"] > mask.sum() * 0.004]
small = [c for c in comps if mask.sum() * 0.0004 < c["size"] <= mask.sum() * 0.004]  # hạt li ti (nhiễu nền) bỏ luôn
def span(g):
    return min(c["x0"] for c in g), max(c["x1"] for c in g)
def gap(g1, g2):
    return span(g2)[0] - span(g1)[1]
groups.sort(key=lambda g: span(g)[0])
while len(groups) > count:
    gs = [gap(groups[i], groups[i + 1]) for i in range(len(groups) - 1)]
    i = int(np.argmin(gs))
    groups[i] = groups[i] + groups[i + 1]
    del groups[i + 1]
for c in small:
    cx = (c["x0"] + c["x1"]) / 2
    best = min(range(len(groups)), key=lambda k: 0 if span(groups[k])[0] <= cx <= span(groups[k])[1] else min(abs(cx - span(groups[k])[0]), abs(cx - span(groups[k])[1])))
    groups[best].append(c)
# mỗi món = (các mảng, khoảng cột x0..x1)
items = [(g, list(span(g))) for g in groups]
# thiếu món: 2 món dính nhau -> cắt món rộng nhất tại cột ít điểm nhất ở khúc giữa
colcount = mask.sum(axis=0)
while len(items) < count:
    k = max(range(len(items)), key=lambda j: items[j][1][1] - items[j][1][0])
    g, (x0, x1) = items[k]
    lo, hi = x0 + (x1 - x0) * 3 // 10, x0 + (x1 - x0) * 7 // 10
    cut = lo + int(np.argmin(colcount[lo:hi]))
    items[k:k + 1] = [(g, [x0, cut]), (g, [cut, x1])]
if len(items) != count:
    sys.exit("found %d items, need %d" % (len(items), count))
crops = []
for g, (x0, x1) in items:
    ids = [c["id"] for c in g]
    sel = np.isin(lab, ids)
    sel = dilate(sel, 3)  # giữ cả viền mờ quanh món
    colmask = np.zeros(sel.shape[1], dtype=bool)
    colmask[x0:x1] = True
    sel &= colmask[None, :]
    part = a.copy()
    part[~sel, 3] = 0
    ys, xs = np.where(sel & (a[:, :, 3] > 0))
    crops.append(Image.fromarray(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1]))
biggest = max(max(cr.size) for cr in crops)
for k, crop in enumerate(crops, 1):
    side = max(int(max(crop.size) * 1.08), int(biggest * 0.6))  # món nhỏ (hạt) không bị phóng quá to
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(crop, ((side - crop.size[0]) // 2, (side - crop.size[1]) // 2))
    sq.resize((256, 256), Image.LANCZOS).save("%s/%s_%d.png" % (out, cid, k))
    print(cid, k, crop.size)
