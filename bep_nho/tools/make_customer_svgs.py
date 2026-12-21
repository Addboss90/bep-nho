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
