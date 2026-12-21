# Ảnh đại diện 6 khách hàng (phong cách người Việt, tự vẽ bằng code — Claude acc2, 21/12/2026).
# 0 Bé Na · 1 Ông Tư · 2 Cô Mai · 3 Chú Bảy · 4 Bà Ba (đội nón lá) · 5 Anh Khoa
import pathlib
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "customers"
SKIN, SKIN_OLD, DARK = "#f6cfa8", "#eebf95", "#2b2420"

def face(skin, eyes="dot", cheeks=True, mouth="smile", wrinkles=False, glasses=False):
    s = f'<circle cx="64" cy="70" r="30" fill="{skin}"/>'
    s += f'<circle cx="35" cy="72" r="5" fill="{skin}"/><circle cx="93" cy="72" r="5" fill="{skin}"/>'
    if eyes == "dot":
        s += f'<circle cx="53" cy="70" r="3.4" fill="{DARK}"/><circle cx="75" cy="70" r="3.4" fill="{DARK}"/>'
        s += '<circle cx="54.2" cy="68.8" r="1.1" fill="#fff"/><circle cx="76.2" cy="68.8" r="1.1" fill="#fff"/>'
    else:  # mắt cười híp
        s += f'<path d="M48 71 q5 -5 10 0" stroke="{DARK}" stroke-width="2.6" fill="none" stroke-linecap="round"/>'
        s += f'<path d="M70 71 q5 -5 10 0" stroke="{DARK}" stroke-width="2.6" fill="none" stroke-linecap="round"/>'
    if glasses:
        s += f'<circle cx="53" cy="70" r="7.5" fill="none" stroke="#5a4a3a" stroke-width="2"/><circle cx="75" cy="70" r="7.5" fill="none" stroke="#5a4a3a" stroke-width="2"/><path d="M60.5 70 h7" stroke="#5a4a3a" stroke-width="2"/>'
    if cheeks:
        s += '<circle cx="46" cy="80" r="4.5" fill="#f29a9a" opacity="0.55"/><circle cx="82" cy="80" r="4.5" fill="#f29a9a" opacity="0.55"/>'
    if mouth == "smile":
        s += f'<path d="M56 84 q8 7 16 0" stroke="{DARK}" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
    elif mouth == "open":
        s += '<path d="M56 83 q8 10 16 0 z" fill="#a0413c"/>'
    if wrinkles:
        s += '<path d="M44 64 q4 -2 8 0 M76 64 q4 -2 8 0" stroke="#c99a74" stroke-width="1.6" fill="none"/>'
    return s

def body(color, collar=None):
    s = f'<path d="M22 128 q4 -26 42 -28 q38 2 42 28 z" fill="{color}"/>'
    if collar:
        s += f'<path d="M52 101 l12 12 l12 -12" stroke="{collar}" stroke-width="3" fill="none"/>'
    return s

def wrap(bg, inner):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
            f'<defs><clipPath id="c"><circle cx="64" cy="64" r="62"/></clipPath></defs>'
            f'<circle cx="64" cy="64" r="62" fill="{bg}"/><g clip-path="url(#c)">{inner}</g>'
            f'<circle cx="64" cy="64" r="61" fill="none" stroke="#ffffff" stroke-opacity="0.7" stroke-width="3"/></svg>')

hair_black = "#2a2220"
avatars = {
    # Bé Na: tóc đen hai bím, nơ hồng
    0: wrap("#f29bb2", body("#ff7aa0", "#fff") +
        f'<circle cx="30" cy="60" r="11" fill="{hair_black}"/><circle cx="98" cy="60" r="11" fill="{hair_black}"/>' +
        face(SKIN, mouth="open") +
        f'<path d="M34 66 q2 -34 30 -34 q28 0 30 34 q-8 -16 -30 -18 q-22 2 -30 18 z" fill="{hair_black}"/>' +
        '<path d="M86 40 l10 -8 l2 12 z M86 40 l12 6 l-10 6 z" fill="#ff4f86"/>'),
    # Ông Tư: tóc bạc, râu bạc, kính, áo bà ba nâu
    1: wrap("#8fb3d9", body("#8a6a4a", "#d9c7a8") +
        face(SKIN_OLD, eyes="smile", wrinkles=True, glasses=True, mouth="none") +
        '<path d="M36 62 q0 -28 28 -28 q28 0 28 28 q-6 -10 -12 -12 q-16 -8 -32 0 q-6 2 -12 12 z" fill="#e8e8e8"/>' +
        '<path d="M50 84 q14 -6 28 0 q-4 16 -14 18 q-10 -2 -14 -18 z" fill="#f2f2f2"/>' +
        f'<path d="M57 86 q7 4 14 0" stroke="{DARK}" stroke-width="2" fill="none"/>'),
    # Cô Mai: tóc dài đen, áo dài vàng cổ cao
    2: wrap("#f2c46d", f'<path d="M30 70 q-4 40 6 58 h56 q10 -18 6 -58 z" fill="{hair_black}"/>' + body("#ffd54a") +
        '<rect x="56" y="96" width="16" height="10" rx="3" fill="#ffd54a" stroke="#e0a800"/>' +
        face(SKIN) +
        f'<path d="M34 70 q-2 -38 30 -38 q32 0 30 38 q-4 -22 -22 -24 q-10 8 -22 8 q-12 2 -16 16 z" fill="{hair_black}"/>'),
    # Chú Bảy: tóc ngắn, ria mép, áo sơ mi xanh lá
    3: wrap("#8fd19e", body("#3f9a5c", "#e8f5ea") +
        face(SKIN_OLD, mouth="smile") +
        f'<path d="M36 62 q0 -30 28 -30 q28 0 28 30 q-4 -12 -28 -14 q-24 2 -28 14 z" fill="#3a302a"/>' +
        f'<path d="M52 80 q6 -4 12 0 q6 -4 12 0 q-6 4 -12 1 q-6 3 -12 -1 z" fill="#3a302a"/>'),
    # Bà Ba: tóc bạc búi, nón lá, áo bà ba tím
    4: wrap("#c9a3e6", body("#8e5cc2", "#e6d6f5") +
        face(SKIN_OLD, eyes="smile", wrinkles=True) +
        '<path d="M38 66 q0 -22 26 -24 q26 2 26 24 q-6 -10 -26 -12 q-20 2 -26 12 z" fill="#d9d9d9"/>' +
        '<path d="M40 56 Q46 104 64 103 Q82 104 88 56" stroke="#7a5c3a" stroke-width="1.6" fill="none"/>' +
        '<path d="M64 4 L8 50 Q64 62 120 50 Z" fill="#e9d49a"/>' +
        '<path d="M64 4 L8 50 Q64 62 120 50 Z" fill="none" stroke="#b89a56" stroke-width="2"/>' +
        '<path d="M64 4 L26 47 M64 4 L45 52 M64 4 L64 55 M64 4 L83 52 M64 4 L102 47" stroke="#c9ad6a" stroke-width="1.3"/>' +
        '<path d="M20 44 Q64 54 108 44" stroke="#c9ad6a" stroke-width="1.3" fill="none"/>'),
    # Anh Khoa: tóc dựng, áo thun cam
    5: wrap("#f0a070", body("#ff8a3d") +
        face(SKIN, mouth="open") +
        f'<path d="M36 64 q-2 -26 16 -32 l4 -8 l6 7 l8 -9 l5 10 l9 -6 l1 10 q12 8 11 28 q-6 -14 -28 -16 q-22 2 -32 16 z" fill="{hair_black}"/>'),
}
OUT.mkdir(parents=True, exist_ok=True)
for i, s in avatars.items():
    (OUT / f"{i}.svg").write_text(s, encoding="utf-8")
print("ok", len(avatars))


# ---- 21/12 chiều: thêm 27 khách mới (chủ giao), số 6..32 ----
def hair(style, col):
    S = {
        "short": f'<path d="M36 62 q0 -30 28 -30 q28 0 28 30 q-4 -12 -28 -14 q-24 2 -28 14 z" fill="{col}"/>',
        "sidepart": f'<path d="M35 64 q-1 -32 29 -32 q30 0 29 32 q-6 -16 -22 -18 q-4 6 -18 6 q-12 0 -18 12 z" fill="{col}"/>',
        "spiky": f'<path d="M36 64 q-2 -26 16 -32 l4 -8 l6 7 l8 -9 l5 10 l9 -6 l1 10 q12 8 11 28 q-6 -14 -28 -16 q-22 2 -32 16 z" fill="{col}"/>',
        "long": f'<path d="M30 70 q-4 40 6 58 h56 q10 -18 6 -58 z" fill="{col}"/>',
        "longtop": f'<path d="M34 70 q-2 -38 30 -38 q32 0 30 38 q-4 -22 -22 -24 q-10 8 -22 8 q-12 2 -16 16 z" fill="{col}"/>',
        "bangs": f'<path d="M34 68 q-2 -36 30 -36 q32 0 30 36 q-4 -14 -8 -16 q-22 2 -44 0 q-6 4 -8 16 z" fill="{col}"/>',
        "bob": f'<path d="M30 84 q-4 -52 34 -52 q38 0 34 52 q-4 -4 -6 -16 q-2 -14 -6 -16 q-22 2 -44 0 q-4 2 -6 16 q-2 12 -6 16 z" fill="{col}"/>',
        "bun": f'<circle cx="64" cy="30" r="11" fill="{col}"/><path d="M36 64 q0 -28 28 -28 q28 0 28 28 q-6 -12 -28 -14 q-22 2 -28 14 z" fill="{col}"/>',
        "ponytail": f'<path d="M88 50 q24 10 14 40 q-4 -18 -16 -24 z" fill="{col}"/><path d="M36 64 q0 -30 28 -30 q28 0 28 30 q-6 -12 -28 -14 q-22 2 -28 14 z" fill="{col}"/>',
        "bald": f'<path d="M36 74 q-2 -12 4 -16 v10 z M92 74 q2 -12 -4 -16 v10 z" fill="{col}"/>',
        "wavy": f'<path d="M35 66 q-4 -20 8 -28 q6 -10 20 -8 q8 -6 18 2 q14 6 12 34 q-4 -8 -10 -10 q-6 6 -12 0 q-6 6 -12 0 q-6 6 -12 0 q-8 2 -12 10 z" fill="{col}"/>',
        "round": f'<path d="M34 66 q-2 -36 30 -36 q32 0 30 36 q-2 -10 -30 -12 q-28 2 -30 12 z" fill="{col}"/>',
        "grey_bun": '<path d="M38 66 q0 -22 26 -24 q26 2 26 24 q-6 -10 -26 -12 q-20 2 -26 12 z" fill="#d9d9d9"/>',
    }
    return S[style]

def cap(col):
    return f'<path d="M34 54 q2 -24 30 -24 q28 0 30 24 z" fill="{col}"/><path d="M60 52 q30 -4 44 6 q-20 2 -44 0 z" fill="{col}" opacity="0.85"/>'

def conical():
    return ('<path d="M40 56 Q46 104 64 103 Q82 104 88 56" stroke="#7a5c3a" stroke-width="1.6" fill="none"/>'
            '<path d="M64 4 L8 50 Q64 62 120 50 Z" fill="#e9d49a" stroke="#b89a56" stroke-width="2"/>'
            '<path d="M64 4 L26 47 M64 4 L45 52 M64 4 L64 55 M64 4 L83 52 M64 4 L102 47" stroke="#c9ad6a" stroke-width="1.3"/>'
            '<path d="M20 44 Q64 54 108 44" stroke="#c9ad6a" stroke-width="1.3" fill="none"/>')

def person(bg, shirt, style, hcol, skin=SKIN, old=False, glasses=False, mouth="smile", eyes="dot", extra_back="", extra_top="", collar="#ffffff", beard=False, mustache=False, label=None):
    s = extra_back
    if style == "long":
        s += hair("long", hcol)
    s += body(shirt, collar)
    if label:
        s += f'<text x="64" y="124" font-family="Arial" font-weight="bold" font-size="18" fill="#ffffff" text-anchor="middle">{label}</text>'
    s += face(SKIN_OLD if old else skin, eyes=eyes, wrinkles=old, glasses=glasses, mouth=mouth)
    s += hair("longtop" if style == "long" else style, hcol)
    if mustache:
        s += f'<path d="M52 80 q6 -4 12 0 q6 -4 12 0 q-6 4 -12 1 q-6 3 -12 -1 z" fill="{hcol}"/>'
    if beard:
        s += '<path d="M42 78 q2 22 22 24 q20 -2 22 -24 q-4 14 -22 16 q-18 -2 -22 -16 z" fill="#4a3a30" opacity="0.55"/>'
    s += extra_top
    return wrap(bg, s)

def animal(bg, kind, main, ear, stripe=None, belly="#ffffff"):
    if kind == "mouse":
        s = f'<circle cx="38" cy="44" r="18" fill="{main}"/><circle cx="90" cy="44" r="18" fill="{main}"/><circle cx="38" cy="44" r="10" fill="{ear}"/><circle cx="90" cy="44" r="10" fill="{ear}"/>'
        s += f'<ellipse cx="64" cy="76" rx="32" ry="30" fill="{main}"/>'
    elif kind == "bear":
        s = f'<circle cx="38" cy="44" r="13" fill="{main}"/><circle cx="90" cy="44" r="13" fill="{main}"/><circle cx="38" cy="44" r="6" fill="{ear}"/><circle cx="90" cy="44" r="6" fill="{ear}"/>'
        s += f'<circle cx="64" cy="74" r="34" fill="{main}"/><ellipse cx="64" cy="88" rx="15" ry="11" fill="{belly}"/>'
    elif kind == "dog":
        s = f'<circle cx="64" cy="74" r="33" fill="{main}"/>'
        s += f'<path d="M34 50 q-14 10 -8 40 q10 -2 14 -16 z M94 50 q14 10 8 40 q-10 -2 -14 -16 z" fill="{ear}"/>'
        s += f'<ellipse cx="64" cy="88" rx="16" ry="12" fill="{belly}"/>'
    else:  # cat
        s = f'<path d="M34 62 L36 26 L58 46 z M94 62 L92 26 L70 46 z" fill="{main}"/><path d="M38 54 L39 34 L52 46 z M90 54 L89 34 L76 46 z" fill="{ear}"/>'
        s += f'<ellipse cx="64" cy="76" rx="34" ry="31" fill="{main}"/>'
        if stripe:
            s += f'<path d="M52 48 l4 12 M64 46 v14 M76 48 l-4 12 M32 72 h10 M32 80 h9 M96 72 h-10 M96 80 h-9" stroke="{stripe}" stroke-width="4" stroke-linecap="round"/>'
        s += f'<ellipse cx="64" cy="90" rx="14" ry="10" fill="{belly}"/>'
    s += f'<circle cx="52" cy="72" r="4" fill="{DARK}"/><circle cx="76" cy="72" r="4" fill="{DARK}"/><circle cx="53.3" cy="70.6" r="1.3" fill="#fff"/><circle cx="77.3" cy="70.6" r="1.3" fill="#fff"/>'
    s += f'<ellipse cx="64" cy="83" rx="4" ry="3" fill="{DARK}"/><path d="M58 89 q6 5 12 0" stroke="{DARK}" stroke-width="2" fill="none" stroke-linecap="round"/>'
    if kind in ("cat", "mouse"):
        s += f'<path d="M40 84 h-14 M40 89 l-13 4 M88 84 h14 M88 89 l13 4" stroke="{DARK}" stroke-width="1.4" opacity="0.6"/>'
    s += '<circle cx="44" cy="84" r="4" fill="#f29a9a" opacity="0.5"/><circle cx="84" cy="84" r="4" fill="#f29a9a" opacity="0.5"/>'
    return wrap(bg, s)

BROWN = "#4a3426"
more = {
    6: person("#f7b6c8", "#ff9fbf", "bangs", hair_black, extra_top='<circle cx="86" cy="44" r="5" fill="#ffd1e0"/>'),            # Nhi Anh
    7: person("#9ec5f0", "#3d7fd1", "sidepart", hair_black),                                                                      # Minh Hải
    8: person("#9fe0d6", "#2aa597", "short", hair_black, glasses=True),                                                          # Minh Luân
    9: person("#f5a3a3", "#d84b4b", "bob", BROWN, collar="#ffe0e0"),                                                             # Mẹ Trâm
    10: person("#d9c3a5", "#9a6b3f", "short", "#3a302a", mustache=True),                                                         # Cậu Viêm
    11: person("#e7c3a0", "#8a5a3a", "grey_bun", "#d9d9d9", old=True, eyes="smile", extra_top=conical(), collar="#e8d5c0"),     # Má (nón lá)
    12: person("#b8e0a0", "#5aa63a", "short", hair_black, extra_top=cap("#e2533b")),                                            # Long Lùn
    13: person("#cfd8e0", "#56748a", "bald", "#3a302a", mustache=True),                                                          # Đạt Hói
    14: person("#ffd59e", "#ffb347", "bob", hair_black, mouth="open", extra_top='<rect x="78" y="40" width="12" height="5" rx="2" fill="#ff6fa0"/>'),  # Su Su
    15: person("#a9d8ff", "#4aa3ff", "round", hair_black, mouth="open"),                                                         # SuBin
    16: person("#fff0a0", "#ffd23f", "ponytail", BROWN, extra_top='<path d="M60 30 l4 -8 l4 8 z" fill="#e8402a"/>'),             # Chị Gà
    17: person("#c8c0e8", "#6a5acd", "sidepart", "#2f2a26", glasses=True, mustache=True),                                      # Cậu Thái
    18: person("#a8e6ff", "#1f8fbf", "spiky", "#2f2a26"),                                                                        # Cậu Quang
    19: person("#a8c8f0", "#2f6fc0", "bun", hair_black, collar="#dbe8ff"),                                                       # Mợ Thuỷ
    20: person("#f0b090", "#e06a3a", "sidepart", hair_black, label="6"),                                                         # Anh 6
    21: person("#a0d8b0", "#2e9e5a", "spiky", hair_black, label="7"),                                                            # Anh 7
    22: person("#ffe08a", "#f2a20c", "round", BROWN, mouth="open"),                                                              # Bảo Long
    23: person("#e0c8a8", "#7d5a3c", "short", hair_black, beard=True),                                                           # Anh Lộc
    24: person("#c0e0c0", "#4e8f5e", "wavy", BROWN),                                                                              # Anh Sen
    25: animal("#d8dce8", "cat", "#f2f2f2", "#f4b6c4", stripe="#8e949e", belly="#ffffff"),                                                                         # Chuột
    26: animal("#fff0c0", "cat", "#fafafa", "#f6c0cc", stripe="#a0a6b0", belly="#ffffff"),                                                                           # Bơ
    27: animal("#e6eef5", "cat", "#b8bcc4", "#f6c0cc", stripe="#7d838e", belly="#ffffff"),                                                         # Gạo
    28: animal("#ffd8b0", "cat", "#26262a", "#e8a0b0", belly="#26262a"),                                                                           # Mì
    29: animal("#f5e0e8", "cat", "#f5f0e8", "#f2a65a", stripe="#3a302a"),                                                        # Mi Mi
    30: animal("#dfe7ef", "cat", "#26262a", "#e8a0b0", belly="#ffffff"),                                                         # Mây Mây
    31: animal("#e8d2b8", "cat", "#7a5232", "#f6c0cc", belly="#c9a27a"),                                                        # Gấu
    32: animal("#f0e0c0", "cat", "#f2c040", "#f6c0cc", stripe="#c8901a", belly="#fff3dc"),                                      # Vằn
    33: animal("#fff2b0", "cat", "#c4c8cf", "#f6c0cc", stripe="#80868f", belly="#ffffff"),                                                        # Xoài
    34: animal("#eae4dc", "cat", "#f8f4ee", "#f6c0cc", stripe="#3a302a", belly="#ffffff"),                                      # Bò (trắng đốm đen)
}
for i, s in more.items():
    (OUT / f"{i}.svg").write_text(s, encoding="utf-8")
print("ok more", len(more))


# ---- 21/12 tối: ảnh "Chồng" (nam trẻ đẹp trai) + Nhi Anh hướng dẫn (bé gái, khổ lớn) ----
chong = wrap("#7ec8f0",
    '<path d="M18 128 q4 -30 46 -32 q42 2 46 32 z" fill="#ffffff"/>'
    '<path d="M52 97 l12 14 l12 -14 l-4 -2 l-8 8 l-8 -8 z" fill="#2f6fc0"/>'
    '<path d="M60 111 l4 -4 l4 4 l-2 17 h-4 z" fill="#1f4f99"/>'
    '<rect x="57" y="88" width="14" height="12" fill="#f3c9a0"/>'
    '<ellipse cx="64" cy="66" rx="27" ry="31" fill="#f6cfa8"/>'
    '<circle cx="37" cy="70" r="5" fill="#f6cfa8"/><circle cx="91" cy="70" r="5" fill="#f6cfa8"/>'
    '<path d="M50 62 q5 -3 10 0 M68 62 q5 -3 10 0" stroke="#2b2420" stroke-width="3" fill="none" stroke-linecap="round"/>'
    '<ellipse cx="55" cy="70" rx="3" ry="3.6" fill="#2b2420"/><ellipse cx="73" cy="70" rx="3" ry="3.6" fill="#2b2420"/>'
    '<circle cx="56" cy="68.8" r="1.1" fill="#fff"/><circle cx="74" cy="68.8" r="1.1" fill="#fff"/>'
    '<path d="M64 72 q-2 8 1 10" stroke="#d9a47c" stroke-width="2" fill="none"/>'
    '<path d="M55 86 q9 6 18 0" stroke="#8a3a30" stroke-width="2.6" fill="none" stroke-linecap="round"/>'
    '<path d="M36 64 q-4 -34 28 -36 q22 -2 30 14 q6 10 0 24 q-2 -14 -10 -18 q-14 6 -34 2 q-10 4 -14 14 z" fill="#1e1a18"/>'
    '<path d="M46 34 q20 -14 40 4 q-18 -4 -30 6 z" fill="#3a302a"/>'
    '<path d="M98 30 l2 -7 l2 7 l7 2 l-7 2 l-2 7 l-2 -7 l-7 -2 z" fill="#fff6c0"/>')
(OUT.parent / "chong.svg").write_text(chong, encoding="utf-8")

guide = ('<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 128 128">'
    '<defs><clipPath id="g"><circle cx="64" cy="64" r="62"/></clipPath></defs>'
    '<circle cx="64" cy="64" r="62" fill="#ffd6e4"/><g clip-path="url(#g)">'
    '<circle cx="64" cy="64" r="50" fill="#ffe8f0"/>'
    '<path d="M20 130 q4 -30 44 -32 q40 2 44 32 z" fill="#ff7aa0"/>'
    '<path d="M42 104 h44 v26 h-44 z" fill="#ffffff"/><path d="M46 104 q18 8 36 0" stroke="#ff9fbf" stroke-width="3" fill="none"/>'
    '<text x="64" y="122" font-family="Arial" font-weight="bold" font-size="9" fill="#ff5a8a" text-anchor="middle">BẾP NHỎ</text>'
    '<circle cx="28" cy="62" r="13" fill="#2a2220"/><circle cx="100" cy="62" r="13" fill="#2a2220"/>'
    '<path d="M22 70 q-8 18 2 30 q2 -14 8 -22 z M106 70 q8 18 -2 30 q-2 -14 -8 -22 z" fill="#2a2220"/>'
    '<circle cx="64" cy="70" r="31" fill="#f6cfa8"/>'
    '<circle cx="34" cy="72" r="5" fill="#f6cfa8"/><circle cx="94" cy="72" r="5" fill="#f6cfa8"/>'
    '<ellipse cx="52" cy="71" rx="5" ry="6" fill="#2b2420"/><ellipse cx="76" cy="71" rx="5" ry="6" fill="#2b2420"/>'
    '<circle cx="54" cy="68.5" r="1.9" fill="#fff"/><circle cx="78" cy="68.5" r="1.9" fill="#fff"/>'
    '<path d="M45 60 q7 -4 13 -1 M70 59 q6 -3 13 1" stroke="#2b2420" stroke-width="2" fill="none" stroke-linecap="round"/>'
    '<circle cx="44" cy="82" r="5" fill="#f29a9a" opacity="0.6"/><circle cx="84" cy="82" r="5" fill="#f29a9a" opacity="0.6"/>'
    '<path d="M55 84 q9 10 18 0 z" fill="#a0413c"/><path d="M58 88 q6 3 12 0" stroke="#ff8a8a" stroke-width="2" fill="none"/>'
    '<path d="M33 66 q2 -36 31 -36 q29 0 31 36 q-6 -14 -14 -16 q-4 6 -17 6 q-13 0 -17 -6 q-8 2 -14 16 z" fill="#2a2220"/>'
    '<path d="M86 34 l13 -10 l3 15 z M86 34 l16 7 l-12 8 z" fill="#ff4f86"/><circle cx="88" cy="37" r="3.5" fill="#ff86ad"/>'
    '</g><circle cx="64" cy="64" r="61" fill="none" stroke="#ffffff" stroke-width="3"/></svg>')
(OUT.parent / "guide_nhi_anh.svg").write_text(guide, encoding="utf-8")
print("ok chong+guide")
