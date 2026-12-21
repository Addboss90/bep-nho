# -*- coding: utf-8 -*-
"""Vẽ hình SVG cho 7 chuỗi ghép x 7 cấp + rương (acc3, 21/12/2026). Hình tự vẽ bằng hình khối đơn giản,
cùng kiểu assets/ingredients (nền tròn kem, viền dày bo tròn). Chạy: python tools/make_chain_svgs.py
Ra: assets/chains/<id>_<cap>.svg, chest.svg, chest_open.svg"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "chains")
TIER_RING = ["#cfd8dc", "#9ccc65", "#4fc3f7", "#ba68c8", "#ffb74d", "#ff8a65", "#ffd54f"]
SW = 'stroke-width="4" stroke-linejoin="round" stroke-linecap="round"'


def svg(body, tier=None):
    ring = ""
    if tier:
        ring = f'<circle cx="48" cy="48" r="44" fill="none" stroke="{TIER_RING[tier-1]}" stroke-width="4"/>'
        if tier >= 5:  # sao nhỏ cho món cao cấp
            for i in range(tier - 4):
                x = 72 - i * 11
                ring += star(x, 14, 5, "#ffd54f", "#b8860b")
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">'
            '<circle cx="48" cy="48" r="42" fill="#fff3d7"/>' + body + ring + "</svg>")


def star(cx, cy, r, fill, stroke):
    import math
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append(f"{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}")
    return f'<polygon points="{" ".join(pts)}" fill="{fill}" stroke="{stroke}" stroke-width="1.5" stroke-linejoin="round"/>'


def bowl(fill="#e57373", soup="#f4a261", stroke="#8d3b3b", w=30):
    return (f'<path d="M{48-w} 50h{2*w}c0 18-14 28-{w} 28s-{w}-10-{w}-28z" fill="{fill}" stroke="{stroke}" {SW}/>'
            f'<ellipse cx="48" cy="50" rx="{w}" ry="7" fill="{soup}" stroke="{stroke}" {SW}/>')


def pot(fill="#78909c", soup="#e76f51", stroke="#37474f"):
    return (f'<path d="M20 44h56v22c0 8-6 12-12 12H32c-6 0-12-4-12-12z" fill="{fill}" stroke="{stroke}" {SW}/>'
            f'<ellipse cx="48" cy="44" rx="28" ry="7" fill="{soup}" stroke="{stroke}" {SW}/>'
            f'<path d="M14 50h6M76 50h6" stroke="{stroke}" stroke-width="5" stroke-linecap="round"/>'
            '<path d="M38 30c-3-5 3-7 0-12M50 30c-3-5 3-7 0-12M62 30c-3-5 3-7 0-12" fill="none" stroke="#b0bec5" stroke-width="3" stroke-linecap="round"/>')


def plate(y=66, rx=34):
    return f'<ellipse cx="48" cy="{y}" rx="{rx}" ry="11" fill="#eceff1" stroke="#90a4ae" {SW}/>'


def carrot(x=48, y=48, s=1.0, rot=0):
    return (f'<g transform="translate({x} {y}) rotate({rot}) scale({s}) translate(-48 -48)">'
            f'<path d="M46 30c-6-9-4-16 2-17 5 0 6 8 4 15 5-9 12-10 14-5 2 5-6 10-16 12" fill="#4f9b55" stroke="#286442" {SW}/>'
            f'<path d="M36 36c10-8 26-5 32 4 3 6-8 28-17 34-6 4-19-25-15-38z" fill="#f47b20" stroke="#a8491d" {SW}/>'
            '<path d="m41 45 7 2m-3 9 7 1m0 9 5-2" stroke="#ffd078" stroke-width="3" stroke-linecap="round"/></g>')


def egg(x=48, y=50, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s}) translate(-48 -50)">'
            f'<path d="M48 18c-14 0-24 22-24 36 0 14 11 22 24 22s24-8 24-22c0-14-10-36-24-36z" fill="#fffdf6" stroke="#b08d57" {SW}/>'
            '<path d="M38 40c2-6 5-10 8-12" stroke="#fff" stroke-width="4" stroke-linecap="round"/></g>')


def fried_egg(x=48, y=52, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s}) translate(-48 -52)">'
            f'<path d="M24 50c-4-14 10-24 22-20 10-8 28 0 26 14 8 8 0 24-14 22-8 8-26 6-28-4-8 0-10-8-6-12z" fill="#fff" stroke="#b0a080" {SW}/>'
            f'<circle cx="49" cy="51" r="10" fill="#ffb300" stroke="#c77800" {SW}/></g>')


def tomato(x=48, y=52, r=24):
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="#e53935" stroke="#8e1b1b" {SW}/>'
            f'<path d="M{x-10} {y-r+2}l10 6 10-6-4 9 8 2-14 1-6 6-4-7-10 0 8-3z" fill="#43a047" stroke="#1b5e20" stroke-width="2.5" stroke-linejoin="round"/>'
            f'<path d="M{x-r*0.55} {y-r*0.15}c2-6 5-9 9-11" stroke="#ff8a80" stroke-width="4" stroke-linecap="round" fill="none"/>')


def bread_loaf(x=48, y=52, w=26, h=18, fill="#d9a557"):
    return (f'<path d="M{x-w} {y+h*0.6}c-4-{h*1.4} 8-{h*1.8} {w} -{h*1.6} {w*0.9} 0 {w+6} {h*0.4} {w} {h*1.6}z" fill="{fill}" stroke="#8a5a1f" {SW}/>'
            f'<path d="M{x-w*0.5} {y-h*0.4}l5 8m6-12 5 8m6-10 5 8" stroke="#f5d79a" stroke-width="3" stroke-linecap="round"/>')


def baguette():
    return ('<path d="M16 70c-4-6 44-48 60-52 8-2 8 6 4 10-14 16-52 50-64 42z" fill="#d9a557" stroke="#8a5a1f" stroke-width="4" stroke-linejoin="round"/>'
            '<path d="M34 56l8 4m4-14 8 4m4-14 8 4" stroke="#f5d79a" stroke-width="3" stroke-linecap="round"/>')


def sandwich(full=False):
    s = ('<path d="M18 56h60c0 10-8 16-30 16S18 66 18 56z" fill="#d9a557" stroke="#8a5a1f" stroke-width="4" stroke-linejoin="round"/>'
         '<path d="M18 50c6 4 12-2 18 2s12-2 18 2 12-2 18 2 6-4 6-4v6H18z" fill="#66bb6a" stroke="#2e7d32" stroke-width="3" stroke-linejoin="round"/>')
    if full:
        s += '<rect x="20" y="44" width="56" height="7" rx="3" fill="#e57373" stroke="#8d3b3b" stroke-width="3"/>'
        s += '<path d="M22 44l8-6h36l8 6z" fill="#ffd54f" stroke="#b8860b" stroke-width="3" stroke-linejoin="round"/>'
    s += '<path d="M16 42c0-12 14-18 32-18s32 6 32 18z" fill="#e0b26b" stroke="#8a5a1f" stroke-width="4" stroke-linejoin="round"/>'
    s += '<path d="M34 32h2m10-2h2m10 2h2" stroke="#fff3d7" stroke-width="3" stroke-linecap="round"/>'
    return s


def cheese_wedge(x=48, y=50, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s}) translate(-48 -50)">'
            f'<path d="M20 62V44l46-16 10 16v18z" fill="#ffd54f" stroke="#b8860b" {SW}/><path d="M20 44h56" stroke="#b8860b" stroke-width="3"/>'
            '<circle cx="34" cy="54" r="4" fill="#f9a825"/><circle cx="56" cy="56" r="3" fill="#f9a825"/><circle cx="64" cy="38" r="3" fill="#f9a825"/></g>')


def pizza(big=False):
    r = 34 if big else 28
    s = (f'<circle cx="48" cy="50" r="{r}" fill="#d9a557" stroke="#8a5a1f" {SW}/>'
         f'<circle cx="48" cy="50" r="{r-6}" fill="#ffca28" stroke="#e65100" stroke-width="2"/>')
    import math
    for i in range(6 if not big else 9):
        a = i * 2 * math.pi / (6 if not big else 9)
        rr = (r - 13) if i % 2 == 0 else (r - 20)
        s += f'<circle cx="{48 + rr * math.cos(a):.1f}" cy="{50 + rr * math.sin(a):.1f}" r="4.5" fill="#e53935" stroke="#8e1b1b" stroke-width="2"/>'
    s += '<circle cx="48" cy="50" r="4" fill="#43a047"/>'
    if big:
        s += '<path d="M48 16v68M14 50h68" stroke="#e65100" stroke-width="2" opacity=".6"/>'
    return s


def cake(layers=1, cherry=True):
    s = ""
    w = 30
    y = 74
    colors = ["#f8bbd0", "#fff59d", "#b3e5fc"]
    for i in range(layers):
        h = 16
        ww = w - i * 7
        s += f'<rect x="{48-ww}" y="{y-h}" width="{2*ww}" height="{h}" rx="5" fill="{colors[i%3]}" stroke="#ad5c74" {SW}/>'
        s += f'<path d="M{48-ww} {y-h+4}c5 6 8-4 13 2s8-4 13 2 8-4 13 2 8-4 {2*ww-39} 2" fill="none" stroke="#fff" stroke-width="3"/>'
        y -= h
    if cherry:
        s += f'<circle cx="48" cy="{y-5}" r="6" fill="#e53935" stroke="#8e1b1b" stroke-width="3"/><path d="M48 {y-11}c2-6 6-8 9-8" stroke="#2e7d32" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    return s


def leaf(x, y, rot, fill="#66bb6a"):
    return (f'<g transform="translate({x} {y}) rotate({rot})"><path d="M0 0c6-14 20-14 26-10-6 14-20 16-26 10z" fill="{fill}" stroke="#2e7d32" stroke-width="3" stroke-linejoin="round"/>'
            '<path d="M2 -1c8-4 14-6 20-8" stroke="#2e7d32" stroke-width="2" fill="none"/></g>')


def noodles(color="#ffe082", stroke="#c49000"):
    return (''.join(f'<path d="M{30+i*7} 50c-4 6 4 10 0 16" fill="none" stroke="{color}" stroke-width="4" stroke-linecap="round"/>' for i in range(6))
            + f'<path d="M26 50h44" stroke="{stroke}" stroke-width="1"/>')


D = {}
# ---- 0 Rau củ
D["rau"] = [
    '<ellipse cx="48" cy="62" rx="22" ry="8" fill="#8d6e63" stroke="#5d4037" stroke-width="4"/><path d="M40 50c0-10 16-10 16 0s-16 10-16 0z" fill="#d7a86e" stroke="#7b5a32" stroke-width="4"/><path d="M48 44v-6" stroke="#7b5a32" stroke-width="3" stroke-linecap="round"/>',
    '<ellipse cx="48" cy="68" rx="24" ry="8" fill="#8d6e63" stroke="#5d4037" stroke-width="4"/><path d="M48 66V44" stroke="#2e7d32" stroke-width="5" stroke-linecap="round"/>' + leaf(48, 46, -150) + leaf(48, 44, -30),
    carrot(),
    carrot(40, 50, 0.85, -18) + carrot(56, 50, 0.85, 18) + '<path d="M34 64h28" stroke="#c0392b" stroke-width="6" stroke-linecap="round"/>',
    '<rect x="16" y="56" width="64" height="16" rx="5" fill="#bcaaa4" stroke="#6d4c41" stroke-width="4"/>' + ''.join(f'<ellipse cx="{28+i*13}" cy="50" rx="6" ry="6" fill="#f47b20" stroke="#a8491d" stroke-width="3"/><circle cx="{28+i*13}" cy="50" r="2" fill="#ffd078"/>' for i in range(4)),
    bowl("#5c6bc0", "#f4a261", "#283593") + '<circle cx="40" cy="49" r="3" fill="#f47b20"/><circle cx="54" cy="51" r="3" fill="#f47b20"/><path d="M44 52h4" stroke="#43a047" stroke-width="3" stroke-linecap="round"/>',
    pot("#78909c", "#f4a261") + '<circle cx="38" cy="44" r="3" fill="#f47b20"/><circle cx="52" cy="43" r="3" fill="#43a047"/><circle cx="62" cy="45" r="3" fill="#f47b20"/>',
]
# ---- 1 Lò bánh mì
D["banhmi"] = [
    '<path d="M28 74V40c0-10 8-14 20-14s20 4 20 14v34z" fill="#f5f5f5" stroke="#9e9e9e" stroke-width="4" stroke-linejoin="round"/><path d="M28 50h40" stroke="#9e9e9e" stroke-width="3"/><path d="M48 72V54" stroke="#c49000" stroke-width="3" stroke-linecap="round"/><path d="M48 56c-6-2-8-6-8-10 6 2 8 6 8 10zm0 0c6-2 8-6 8-10-6 2-8 6-8 10zm0 8c-6-2-8-6-8-10 6 2 8 6 8 10zm0 0c6-2 8-6 8-10-6 2-8 6-8 10z" fill="#e0b84a" stroke="#c49000" stroke-width="1.5"/>',
    '<path d="M22 60c-2-16 12-26 26-26s28 10 26 26c-2 10-50 10-52 0z" fill="#f3e0c0" stroke="#a1887f" stroke-width="4" stroke-linejoin="round"/><path d="M36 46c4-3 8-3 12 0" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round"/>',
    bread_loaf(),
    baguette(),
    sandwich(False),
    sandwich(True),
    plate(70, 38) + '<g transform="translate(0 -6)">' + bread_loaf(36, 56, 16, 12) + bread_loaf(60, 56, 16, 12, "#c98f3f") + '</g>' + '<path d="M40 38c-4 10 6 8 8 18" stroke="#43a047" stroke-width="3" fill="none"/>',
]
# ---- 2 Trứng
D["trung"] = [
    egg(),
    '<path d="M18 58h48" stroke="#455a64" stroke-width="6" stroke-linecap="round"/><path d="M66 58h14" stroke="#795548" stroke-width="7" stroke-linecap="round"/>' + fried_egg(42, 46, 0.75),
    '<rect x="18" y="38" width="60" height="26" rx="12" fill="#ffd54f" stroke="#c77800" stroke-width="4"/><path d="M32 38v26M48 38v26M64 38v26" stroke="#ffb300" stroke-width="3"/>',
    bowl("#eceff1", "#fffde7", "#78909c") + '<path d="M28 46c0-14 40-14 40 0" fill="#fffde7" stroke="#bdbdbd" stroke-width="3"/>' + fried_egg(48, 38, 0.55),
    plate(70, 30) + '<path d="M28 66l6-26h28l6 26z" fill="#ffe082" stroke="#c77800" stroke-width="4" stroke-linejoin="round"/><path d="M34 40h28l-2 8H36z" fill="#8d4f12" stroke="#5d3008" stroke-width="3" stroke-linejoin="round"/>',
    bowl("#8d6e63", "#ffe082", "#4e342e") + '<circle cx="42" cy="49" r="4" fill="#a1887f"/><circle cx="55" cy="51" r="3" fill="#a1887f"/><path d="M44 46h8" stroke="#66bb6a" stroke-width="3" stroke-linecap="round"/>',
    plate(70, 38) + egg(32, 52, 0.55) + fried_egg(54, 56, 0.6) + '<rect x="56" y="30" width="20" height="12" rx="5" fill="#ffd54f" stroke="#c77800" stroke-width="3"/>',
]
# ---- 3 Cà chua
D["cachua"] = [
    tomato(38, 56, 12) + tomato(58, 52, 13) + tomato(48, 38, 11),
    tomato(),
    '<path d="M34 76V40l-4-10h36l-4 10v36z" fill="#e53935" stroke="#8e1b1b" stroke-width="4" stroke-linejoin="round"/><rect x="36" y="22" width="24" height="10" rx="3" fill="#fff" stroke="#8e1b1b" stroke-width="3"/><rect x="38" y="48" width="20" height="14" rx="3" fill="#fff3d7"/>',
    plate(68, 34) + noodles("#ffe082") + '<path d="M32 50c8-8 24-8 32 0-8 6-24 6-32 0z" fill="#e53935" stroke="#8e1b1b" stroke-width="3"/>',
    bowl("#26a69a", "#ff8a65", "#00695c") + '<circle cx="40" cy="49" r="3" fill="#e53935"/><path d="M50 47l6 4" stroke="#43a047" stroke-width="3" stroke-linecap="round"/><circle cx="58" cy="50" r="2.5" fill="#ffd54f"/>',
    pot("#b0bec5", "#e53935") + '<circle cx="40" cy="44" r="3" fill="#ffccbc"/><circle cx="56" cy="43" r="3" fill="#43a047"/>',
    pot("#546e7a", "#d84315", "#263238") + '<circle cx="34" cy="44" r="3" fill="#ffccbc"/><circle cx="48" cy="42" r="3" fill="#43a047"/><circle cx="62" cy="44" r="3" fill="#ffd54f"/><path d="M20 70h56" stroke="#ff7043" stroke-width="4" stroke-dasharray="4 4"/>',
]
# ---- 4 Sữa & phô mai
D["sua"] = [
    '<path d="M32 26h32l-4 50H36z" fill="#e3f2fd" stroke="#1565c0" stroke-width="4" stroke-linejoin="round"/><path d="M34 40h28l-3 34H37z" fill="#fff"/>',
    plate(66, 28) + '<rect x="30" y="44" width="36" height="18" rx="4" fill="#fff59d" stroke="#c0a000" stroke-width="4"/><path d="M36 44l6-8h24l-6 8" fill="#fffde7" stroke="#c0a000" stroke-width="3" stroke-linejoin="round"/>',
    '<path d="M22 36h52v34H22z" fill="#ffd54f" stroke="#b8860b" stroke-width="4" stroke-linejoin="round" transform="rotate(-6 48 52)"/><circle cx="36" cy="48" r="4" fill="#f9a825"/><circle cx="58" cy="58" r="3" fill="#f9a825"/>',
    cheese_wedge(),
    sandwich(False).replace("#66bb6a", "#ffd54f").replace("#2e7d32", "#b8860b"),
    pizza(False),
    pizza(True),
]
# ---- 5 Bánh ngọt
D["ngot"] = [
    '<path d="M28 74V36h40v38z" fill="#fff" stroke="#90a4ae" stroke-width="4" stroke-linejoin="round"/><path d="M28 36l6-10h28l6 10" fill="#eceff1" stroke="#90a4ae" stroke-width="4" stroke-linejoin="round"/><rect x="34" y="46" width="12" height="12" rx="2" fill="#fff" stroke="#b0bec5" stroke-width="2.5"/><rect x="50" y="46" width="12" height="12" rx="2" fill="#fff" stroke="#b0bec5" stroke-width="2.5"/><rect x="42" y="58" width="12" height="12" rx="2" fill="#fff" stroke="#b0bec5" stroke-width="2.5"/><path d="M28 40h40" stroke="#f48fb1" stroke-width="5"/>',
    '<path d="M18 48l10-8v16zM78 48l-10-8v16z" fill="#f48fb1" stroke="#ad1457" stroke-width="3" stroke-linejoin="round"/><circle cx="48" cy="48" r="18" fill="#f06292" stroke="#ad1457" stroke-width="4"/><path d="M36 42c6-8 18-8 24 0M36 54c6 8 18 8 24 0" stroke="#fff" stroke-width="3" fill="none"/>',
    '<circle cx="48" cy="50" r="26" fill="#d7a86e" stroke="#7b5a32" stroke-width="4"/>' + ''.join(f'<circle cx="{x}" cy="{y}" r="3.5" fill="#5d4037"/>' for x, y in [(38, 40), (56, 42), (46, 54), (60, 58), (34, 58)]),
    plate(68, 30) + '<path d="M24 58c-2-14 10-22 24-22s26 8 24 22z" fill="#e8b56a" stroke="#8a5a1f" stroke-width="4" stroke-linejoin="round"/><path d="M30 48c6 4 30 4 36 0" stroke="#fff8e1" stroke-width="5" stroke-linecap="round"/>',
    plate(70, 32) + '<path d="M24 66V46c0-8 10-14 24-14s24 6 24 14v20z" fill="#ffe082" stroke="#c49000" stroke-width="4" stroke-linejoin="round"/><path d="M30 46h36" stroke="#fff8e1" stroke-width="3"/>',
    cake(2),
    cake(3),
]
# ---- 6 Món đặc biệt
D["dacbiet"] = [
    leaf(26, 58, -35) + leaf(46, 62, -70, "#81c784") + leaf(40, 52, -10, "#4caf50"),
    '<rect x="24" y="40" width="18" height="32" rx="5" fill="#ef5350" stroke="#8e1b1b" stroke-width="4"/><rect x="26" y="30" width="14" height="10" rx="2" fill="#bdbdbd" stroke="#616161" stroke-width="3"/><rect x="54" y="40" width="18" height="32" rx="5" fill="#eceff1" stroke="#616161" stroke-width="4"/><rect x="56" y="30" width="14" height="10" rx="2" fill="#bdbdbd" stroke="#616161" stroke-width="3"/>',
    pot("#8d6e63", "#ffcc80", "#4e342e"),
    bowl("#fff", "#ffe0b2", "#8d6e63") + noodles("#fffde7", "#bdbdbd").replace("50c", "48c") + leaf(54, 46, -20),
    bowl("#c62828", "#ffcc80", "#7f0000") + '<path d="M36 46h12l-2 6H38z" fill="#a1887f" stroke="#5d4037" stroke-width="2"/>' + leaf(52, 46, -20) + '<path d="M66 30l-14 20M72 32l-14 20" stroke="#795548" stroke-width="3" stroke-linecap="round"/>',
    plate(70, 40) + bowl("#ef5350", "#ffcc80", "#8e1b1b", 14).replace('M34 50', 'M20 50').replace('cx="48"', 'cx="34"') + '<g transform="translate(14 -2)">' + bowl("#42a5f5", "#ffe082", "#0d47a1", 14).replace('cx="48"', 'cx="48"') + '</g>',
    plate(72, 40) + cake(1, False).replace('y="58"', 'y="52"') + pot("#ffb300", "#d84315", "#8d6e63").replace("M20 44", "M20 30").replace('cy="44"', 'cy="30"') if False else
    plate(72, 40) + '<g transform="translate(-14 -6) scale(0.7) translate(20 20)">' + pot("#ffb300", "#d84315", "#8d6e63") + '</g>' + '<g transform="translate(18 0) scale(0.6) translate(32 30)">' + cake(2) + '</g>' + '<g transform="translate(6 18) scale(0.45) translate(60 60)">' + tomato() + '</g>',
]

CHEST = ('<path d="M18 46h60v28c0 3-2 5-5 5H23c-3 0-5-2-5-5z" fill="#a1662f" stroke="#5d3a17" {sw}/>'
         '<path d="M18 46c0-14 10-22 30-22s30 8 30 22z" fill="#c27c3a" stroke="#5d3a17" {sw}/>'
         '<path d="M18 46h60" stroke="#ffd54f" stroke-width="6"/><path d="M48 24v55" stroke="#ffd54f" stroke-width="6"/>'
         '<rect x="42" y="40" width="12" height="14" rx="3" fill="#ffe082" stroke="#8d6e00" stroke-width="3"/>').format(sw=SW)
CHEST_OPEN = ('<path d="M24 30l24-18 24 18" fill="none" stroke="#ffe082" stroke-width="3" opacity=".8"/>'
              + star(30, 22, 6, "#ffd54f", "#b8860b") + star(66, 18, 5, "#ffd54f", "#b8860b") + star(50, 10, 4, "#fff59d", "#b8860b")
              + '<path d="M18 46h60v28c0 3-2 5-5 5H23c-3 0-5-2-5-5z" fill="#a1662f" stroke="#5d3a17" {sw}/>'
              '<ellipse cx="48" cy="46" rx="28" ry="8" fill="#ffd54f" stroke="#b8860b" stroke-width="3"/>'
              '<path d="M16 44c-2-14 8-26 32-30 24-4 34 8 32 22z" fill="#c27c3a" stroke="#5d3a17" {sw} transform="rotate(-18 16 44) translate(0 -8)"/>'
              '<path d="M18 52h60" stroke="#ffd54f" stroke-width="6"/>').format(sw=SW)


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for cid, items in D.items():
        assert len(items) == 7, cid
        for t, body in enumerate(items, 1):
            with open(os.path.join(OUT, f"{cid}_{t}.svg"), "w", encoding="utf-8") as f:
                f.write(svg(body, t))
            n += 1
    for name, body in (("chest", CHEST), ("chest_open", CHEST_OPEN)):
        with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(svg(body))
        n += 1
    print("da ve", n, "hinh vao", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
