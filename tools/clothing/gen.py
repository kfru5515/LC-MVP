# 방어구 옷 이미지 (로블록스 셔츠/바지 템플릿 585x559) 생성기
#   python3 gen.py → out/<look>_shirt.png, out/<look>_pants.png, out/preview.png
#   템플릿 좌표는 로블록스 표준 (몸통 앞 231,74 128x128 등). 갑옷 무늬는 cairo로 그린다.
import math, os, cairocffi as cairo

W, H = 585, 559
OUT = os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT, exist_ok=True)

# 템플릿 영역 (x, y, w, h)
T = {
    "t_front": (231, 74, 128, 128), "t_back": (427, 74, 128, 128),
    "t_right": (165, 74, 64, 128), "t_left": (361, 74, 64, 128),
    "t_up": (231, 8, 128, 64), "t_down": (231, 204, 128, 64),
    # 오른팔(템플릿 왼쪽 아래)
    "ra_in": (19, 355, 64, 128), "ra_back": (85, 355, 64, 128), "ra_out": (151, 355, 64, 128), "ra_front": (217, 355, 64, 128),
    "ra_up": (217, 289, 64, 64), "ra_down": (217, 485, 64, 64),
    # 왼팔
    "la_front": (308, 355, 64, 128), "la_out": (374, 355, 64, 128), "la_back": (440, 355, 64, 128), "la_in": (506, 355, 64, 128),
    "la_up": (308, 289, 64, 64), "la_down": (308, 485, 64, 64),
}


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def shade(c, k):
    return tuple(max(0, min(1, v * k)) for v in c)


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


class Painter:
    def __init__(self):
        self.s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
        self.c = cairo.Context(self.s)

    def clip(self, key):
        x, y, w, h = T[key]
        self.c.save()
        self.c.rectangle(x, y, w, h)
        self.c.clip()
        return x, y, w, h

    def unclip(self):
        self.c.restore()

    def rect(self, x, y, w, h, col, a=1):
        self.c.set_source_rgba(*col, a)
        self.c.rectangle(x, y, w, h)
        self.c.fill()

    def grad_rect(self, x, y, w, h, top, bot):
        g = cairo.LinearGradient(x, y, x, y + h)
        g.add_color_stop_rgb(0, *top)
        g.add_color_stop_rgb(1, *bot)
        self.c.set_source(g)
        self.c.rectangle(x, y, w, h)
        self.c.fill()

    def line(self, x1, y1, x2, y2, col, wd=1, a=1):
        self.c.set_source_rgba(*col, a)
        self.c.set_line_width(wd)
        self.c.move_to(x1, y1)
        self.c.line_to(x2, y2)
        self.c.stroke()

    def circle(self, cx, cy, r, col, a=1, stroke=None, sw=1.5):
        self.c.arc(cx, cy, r, 0, 2 * math.pi)
        self.c.set_source_rgba(*col, a)
        if stroke:
            self.c.fill_preserve()
            self.c.set_source_rgb(*stroke)
            self.c.set_line_width(sw)
            self.c.stroke()
        else:
            self.c.fill()

    def save(self, path):
        self.s.write_to_png(path)


# ---------------- 무늬 ----------------
def scales(p, x, y, w, h, col, row=7, colw=8, edge=None):
    """미늘(비늘) 갑편: 아래로 둥근 작은 판이 엇갈려 겹친다"""
    edge = edge or shade(col, 0.55)
    hi = shade(col, 1.25)
    r = 0
    yy = y - row
    while yy < y + h + row:
        off = (colw / 2) if r % 2 else 0
        xx = x - colw + off
        while xx < x + w + colw:
            c = p.c
            c.move_to(xx, yy)
            c.line_to(xx + colw, yy)
            c.line_to(xx + colw, yy + row * 0.6)
            c.curve_to(xx + colw, yy + row * 1.25, xx, yy + row * 1.25, xx, yy + row * 0.6)
            c.close_path()
            g = cairo.LinearGradient(xx, yy, xx, yy + row * 1.2)
            g.add_color_stop_rgb(0, *hi)
            g.add_color_stop_rgb(1, *shade(col, 0.85))
            c.set_source(g)
            c.fill_preserve()
            c.set_source_rgb(*edge)
            c.set_line_width(0.9)
            c.stroke()
            xx += colw
        yy += row
        r += 1


def lamellar(p, x, y, w, h, col, lace, rows=6):
    """찰갑: 세로로 긴 판이 줄마다 끈으로 엮인다"""
    rh = h / rows
    for i in range(rows):
        yy = y + i * rh
        n = max(3, int(w / 7))
        pw = w / n
        for j in range(n):
            xx = x + j * pw
            g = cairo.LinearGradient(xx, yy, xx + pw, yy)
            g.add_color_stop_rgb(0, *shade(col, 0.8))
            g.add_color_stop_rgb(0.5, *shade(col, 1.2))
            g.add_color_stop_rgb(1, *shade(col, 0.75))
            p.c.set_source(g)
            p.c.rectangle(xx + 0.5, yy + 0.5, pw - 1, rh - 1.5)
            p.c.fill()
        p.rect(x, yy + rh - 2.5, w, 2, lace)  # 끈
        for j in range(n):
            p.rect(x + j * pw + pw / 2 - 0.8, yy + rh * 0.35, 1.6, 1.6, lace)


def leather(p, x, y, w, h, col):
    p.grad_rect(x, y, w, h, shade(col, 1.1), shade(col, 0.8))
    # 바느질
    p.c.set_dash([3, 2])
    p.line(x + 4, y + 3, x + 4, y + h - 3, shade(col, 0.5), 1)
    p.line(x + w - 4, y + 3, x + w - 4, y + h - 3, shade(col, 0.5), 1)
    p.c.set_dash([])


def plates(p, x, y, w, h, col, rows=4):
    """판갑: 가로로 넓은 판 몇 장"""
    rh = h / rows
    for i in range(rows):
        yy = y + i * rh
        p.grad_rect(x, yy, w, rh - 1.5, shade(col, 1.25), shade(col, 0.8))
        p.line(x, yy + rh - 1, x + w, yy + rh - 1, shade(col, 0.45), 1.5)
        for j in range(3):
            p.circle(x + w * (0.2 + 0.3 * j), yy + 3, 1.2, shade(col, 1.6))


def pattern(p, kind, x, y, w, h, L):
    if kind == "scales":
        scales(p, x, y, w, h, L["plate"])
    elif kind == "lamellar":
        lamellar(p, x, y, w, h, L["plate"], L["trim"])
    elif kind == "leather":
        leather(p, x, y, w, h, L["plate"])
    else:
        plates(p, x, y, w, h, L["plate"])


# ---------------- 문양 (가슴) ----------------
def emblem(p, kind, cx, cy, r, L):
    tr, ac = L["trim"], L["accent"]
    c = p.c
    if kind == "mirrors":  # 명광개 호심경 두 개
        for dx in (-r * 0.95, r * 0.95):
            g = cairo.RadialGradient(cx + dx - r * 0.25, cy - r * 0.25, 1, cx + dx, cy, r * 0.8)
            g.add_color_stop_rgb(0, 1, 0.97, 0.8)
            g.add_color_stop_rgb(1, *tr)
            c.arc(cx + dx, cy, r * 0.8, 0, 2 * math.pi)
            c.set_source(g)
            c.fill_preserve()
            c.set_source_rgb(*shade(tr, 0.5))
            c.set_line_width(2)
            c.stroke()
    elif kind == "disc":
        p.circle(cx, cy, r, tr, stroke=shade(tr, 0.45), sw=2)
        p.circle(cx, cy, r * 0.55, ac, stroke=shade(tr, 0.6), sw=1.5)
    elif kind == "taiji":
        p.circle(cx, cy, r, (1, 1, 1), stroke=shade(tr, 0.5), sw=2)
        c.move_to(cx, cy - r)
        c.arc(cx, cy, r, -math.pi / 2, math.pi / 2)
        c.arc(cx, cy + r / 2, r / 2, math.pi / 2, -math.pi / 2, )
        c.arc_negative(cx, cy - r / 2, r / 2, math.pi / 2, -math.pi / 2)
        c.set_source_rgb(0.08, 0.08, 0.1)
        c.fill()
        p.circle(cx, cy - r / 2, r * 0.14, (0.08, 0.08, 0.1))
        p.circle(cx, cy + r / 2, r * 0.14, (1, 1, 1))
    elif kind == "lotus":
        for i in range(8):
            a = i * math.pi / 4
            c.save()
            c.translate(cx, cy)
            c.rotate(a)
            c.scale(0.45, 1)
            c.arc(0, -r * 0.55, r * 0.5, 0, 2 * math.pi)
            c.restore()
            c.set_source_rgb(*ac)
            c.fill_preserve()
            c.set_source_rgb(*shade(ac, 0.6))
            c.set_line_width(1)
            c.stroke()
        p.circle(cx, cy, r * 0.3, tr)
    elif kind == "plum":
        for i in range(5):
            a = i * 2 * math.pi / 5 - math.pi / 2
            p.circle(cx + math.cos(a) * r * 0.5, cy + math.sin(a) * r * 0.5, r * 0.42, ac, stroke=shade(ac, 0.7), sw=1)
        p.circle(cx, cy, r * 0.25, tr)
    elif kind == "sun":
        for i in range(12):
            a = i * math.pi / 6
            p.line(cx + math.cos(a) * r * 0.6, cy + math.sin(a) * r * 0.6, cx + math.cos(a) * r * 1.15, cy + math.sin(a) * r * 1.15, tr, 2.5)
        p.circle(cx, cy, r * 0.6, ac, stroke=tr, sw=2)
    elif kind == "bagua":
        p.circle(cx, cy, r, shade(L["plate"], 0.6), stroke=tr, sw=2)
        for i in range(8):
            a = i * math.pi / 4
            c.save()
            c.translate(cx + math.cos(a) * r * 0.7, cy + math.sin(a) * r * 0.7)
            c.rotate(a + math.pi / 2)
            for k in range(3):
                p.rect(-r * 0.18, -r * 0.12 + k * r * 0.1, r * 0.36, r * 0.05, tr)
            c.restore()
        p.circle(cx, cy, r * 0.3, tr)
    elif kind == "dragon":
        c.set_source_rgb(*tr)
        c.set_line_width(3)
        c.move_to(cx - r, cy + r * 0.6)
        c.curve_to(cx - r * 0.2, cy - r * 1.2, cx + r * 0.4, cy + r * 1.1, cx + r, cy - r * 0.6)
        c.stroke()
        p.circle(cx + r, cy - r * 0.6, r * 0.22, tr)
        p.circle(cx, cy, r * 0.25, ac)
    elif kind == "demon":
        c.move_to(cx - r, cy - r * 0.9)
        c.line_to(cx - r * 0.5, cy - r * 0.2)
        c.line_to(cx + r * 0.5, cy - r * 0.2)
        c.line_to(cx + r, cy - r * 0.9)
        c.line_to(cx + r * 0.7, cy + r * 0.6)
        c.line_to(cx, cy + r)
        c.line_to(cx - r * 0.7, cy + r * 0.6)
        c.close_path()
        c.set_source_rgb(0.08, 0.06, 0.07)
        c.fill()
        p.circle(cx - r * 0.35, cy + r * 0.1, r * 0.13, ac)
        p.circle(cx + r * 0.35, cy + r * 0.1, r * 0.13, ac)
    elif kind == "tiger":
        p.circle(cx, cy, r, tr, stroke=shade(tr, 0.4), sw=2)
        for i in range(-2, 3):
            p.line(cx + i * r * 0.35, cy - r * 0.8, cx + i * r * 0.25, cy + r * 0.2, (0.1, 0.08, 0.06), 2.5)
        p.circle(cx, cy + r * 0.4, r * 0.2, ac)
    elif kind == "water":
        for k in range(4):
            p.c.arc(cx, cy, r * (0.3 + k * 0.25), 0, 2 * math.pi)
            p.c.set_source_rgb(*mix(tr, ac, k / 3))
            p.c.set_line_width(2)
            p.c.stroke()
    elif kind == "talisman":
        p.rect(cx - r * 0.4, cy - r, r * 0.8, r * 2, (0.95, 0.85, 0.4))
        for k in range(5):
            p.line(cx - r * 0.25, cy - r * 0.7 + k * r * 0.35, cx + r * 0.25, cy - r * 0.6 + k * r * 0.35, (0.7, 0.1, 0.1), 1.6)
    elif kind == "bamboo":
        for k in (-1, 0, 1):
            p.rect(cx + k * r * 0.5 - r * 0.15, cy - r, r * 0.3, r * 2, ac)
            for j in range(3):
                p.rect(cx + k * r * 0.5 - r * 0.18, cy - r + j * r * 0.7, r * 0.36, 2, shade(ac, 0.6))
    elif kind == "fist":
        p.circle(cx, cy, r, shade(tr, 0.8), stroke=shade(tr, 0.4), sw=2)
        for k in range(4):
            p.rect(cx - r * 0.55 + k * r * 0.28, cy - r * 0.35, r * 0.24, r * 0.5, shade(tr, 1.2))
    elif kind == "needle":
        for k in range(-3, 4):
            p.line(cx + k * r * 0.25, cy - r, cx + k * r * 0.1, cy + r, ac, 1.4)
        p.circle(cx, cy, r * 0.35, shade(L["plate"], 0.5), stroke=ac, sw=1.5)
    elif kind == "cloud":
        for k, (dx, dy, rr) in enumerate([(-0.5, 0.1, 0.45), (0, -0.15, 0.55), (0.5, 0.1, 0.45)]):
            p.circle(cx + dx * r, cy + dy * r, rr * r, ac, stroke=tr, sw=1.5)
    elif kind == "toggles":  # 가죽 조끼 매듭 단추
        for k in range(4):
            yy = cy - r + k * r * 0.65
            p.line(cx - r * 0.5, yy, cx + r * 0.5, yy + r * 0.3, shade(L["plate"], 0.45), 2)
            p.line(cx + r * 0.5, yy, cx - r * 0.5, yy + r * 0.3, shade(L["plate"], 0.45), 2)
            p.circle(cx - r * 0.55, yy, 2.2, tr)
            p.circle(cx + r * 0.55, yy, 2.2, tr)


# ---------------- 셔츠 ----------------
def shirt(L):
    p = Painter()
    cloth = L["cloth"]
    # 바탕(속옷): 전체 영역
    for k in T:
        x, y, w, h = T[k]
        p.grad_rect(x, y, w, h, shade(cloth, 1.08), shade(cloth, 0.88))
    # 몸통 갑편 (앞·뒤·옆)
    for key in ("t_front", "t_back", "t_right", "t_left"):
        x, y, w, h = p.clip(key)
        pattern(p, L["pattern"], x, y + 14, w, h - 14, L)
        # 위쪽 깃/어깨 띠
        p.grad_rect(x, y, w, 14, shade(L["trim"], 1.15), shade(L["trim"], 0.75))
        # 허리띠 (아래)
        p.grad_rect(x, y + h - 22, w, 16, shade(L["belt"], 1.1), shade(L["belt"], 0.7))
        p.line(x, y + h - 22, x + w, y + h - 22, shade(L["trim"], 1.2), 1.5)
        p.line(x, y + h - 6, x + w, y + h - 6, shade(L["trim"], 1.2), 1.5)
        # 테두리 장식선
        if key in ("t_front", "t_back"):
            p.line(x + 3, y + 14, x + 3, y + h - 22, L["trim"], 2)
            p.line(x + w - 3, y + 14, x + w - 3, y + h - 22, L["trim"], 2)
        p.unclip()
    # 앞 가슴 문양 + 허리띠 버클
    x, y, w, h = p.clip("t_front")
    if L.get("collar", True):
        # V자 깃
        p.c.move_to(x + w * 0.34, y)
        p.c.line_to(x + w / 2, y + 30)
        p.c.line_to(x + w * 0.66, y)
        p.c.close_path()
        p.c.set_source_rgb(*shade(cloth, 0.7))
        p.c.fill()
        p.line(x + w * 0.34, y, x + w / 2, y + 30, L["trim"], 2.5)
        p.line(x + w * 0.66, y, x + w / 2, y + 30, L["trim"], 2.5)
    emblem(p, L["emblem"], x + w / 2, y + 58, L.get("emr", 18), L)
    p.circle(x + w / 2, y + h - 14, 7, L["trim"], stroke=shade(L["trim"], 0.45), sw=1.5)
    p.unclip()
    # 등 문양 (작게)
    x, y, w, h = p.clip("t_back")
    if L.get("backEmblem", True):
        emblem(p, L["emblem"], x + w / 2, y + 55, L.get("emr", 18) * 0.8, L)
    p.unclip()
    # 어깨 위
    x, y, w, h = p.clip("t_up")
    pattern(p, L["pattern"], x, y, w, h, L)
    p.unclip()
    # 팔: 위쪽 어깨 갑편 + 아래쪽 팔뚝 보호대(완갑)
    for side in ("ra", "la"):
        for face in ("in", "back", "out", "front"):
            x, y, w, h = p.clip(f"{side}_{face}")
            # 소매(천) 바탕
            p.grad_rect(x, y, w, h, shade(L["sleeve"], 1.05), shade(L["sleeve"], 0.82))
            # 어깨 갑편 (위 40%)
            if face != "in":
                pattern(p, L["pattern"], x, y, w, h * 0.42, L)
                p.grad_rect(x, y + h * 0.42 - 3, w, 4, shade(L["trim"], 1.1), shade(L["trim"], 0.7))
            # 팔뚝 완갑 (아래 30%)
            bx = y + h * 0.66
            p.grad_rect(x, bx, w, h * 0.28, shade(L["bracer"], 1.2), shade(L["bracer"], 0.75))
            p.line(x, bx, x + w, bx, L["trim"], 2)
            p.line(x, bx + h * 0.28, x + w, bx + h * 0.28, L["trim"], 2)
            for k in range(3):
                p.circle(x + w * (0.25 + 0.25 * k), bx + h * 0.14, 1.5, shade(L["trim"], 1.3))
            p.unclip()
        x, y, w, h = p.clip(f"{side}_up")
        pattern(p, L["pattern"], x, y, w, h, L)
        p.unclip()
    return p


# ---------------- 바지 ----------------
def pants(L):
    p = Painter()
    leg = L["leg"]
    for k in T:
        x, y, w, h = T[k]
        p.grad_rect(x, y, w, h, shade(leg, 1.05), shade(leg, 0.85))
    # 허리(몸통 영역 아래쪽은 하체로 보인다): 갑편 치마 시작
    for key in ("t_front", "t_back", "t_right", "t_left"):
        x, y, w, h = p.clip(key)
        p.grad_rect(x, y + h - 30, w, 12, shade(L["belt"], 1.1), shade(L["belt"], 0.7))
        pattern(p, L["pattern"], x, y + h - 18, w, 18, L)
        p.unclip()
    # 다리: 위 45% 갑편 치마(피갑), 무릎 보호, 아래 정강이 보호대/신발 위
    for side in ("ra", "la"):
        for face in ("in", "back", "out", "front"):
            x, y, w, h = p.clip(f"{side}_{face}")
            if face != "in":
                pattern(p, L["pattern"], x, y, w, h * 0.46, L)
                p.grad_rect(x, y + h * 0.46 - 2, w, 4, shade(L["trim"], 1.1), shade(L["trim"], 0.7))
                p.rect(x, y, w, 3, L["trim"])
            # 정강이 보호대
            gy = y + h * 0.64
            p.grad_rect(x + 3, gy, w - 6, h * 0.3, shade(L["bracer"], 1.15), shade(L["bracer"], 0.7))
            p.line(x + 3, gy, x + w - 3, gy, L["trim"], 1.5)
            for k in range(2):
                p.line(x + 3, gy + 8 + k * 10, x + w - 3, gy + 8 + k * 10, shade(L["bracer"], 0.5), 1.2)
            p.unclip()
    return p


# ---------------- 디자인 표 ----------------
LOOKS = {
    # 단계 장비
    "vest": dict(cloth="#e8dcc0", sleeve="#d9c9a6", plate="#8a5a32", trim="#c49a52", accent="#6b3d20", belt="#4a2c18", bracer="#7a4e2c", leg="#5a4a3a", pattern="leather", emblem="toggles", emr=20),
    "lamellar": dict(cloth="#d8d0c4", sleeve="#9aa0a8", plate="#9ea6b0", trim="#b8322a", accent="#e0e4ea", belt="#3a3236", bracer="#7c848e", leg="#3c3a40", pattern="lamellar", emblem="disc"),
    "mingguang": dict(cloth="#7a1418", sleeve="#8e1c1e", plate="#b8282a", trim="#e8b84a", accent="#f6e6a8", belt="#3a1a10", bracer="#c89a3e", leg="#5a1214", pattern="scales", emblem="mirrors", emr=15),
    "xuan": dict(cloth="#1c1e26", sleeve="#262a36", plate="#3a3e4c", trim="#d8b04a", accent="#b82830", belt="#14141a", bracer="#4a4e5e", leg="#16161c", pattern="scales", emblem="dragon", emr=20),
    "demon": dict(cloth="#240a0e", sleeve="#3a0c12", plate="#a01822", trim="#2a2228", accent="#ff3040", belt="#120608", bracer="#3a2a30", leg="#1a0608", pattern="scales", emblem="demon", emr=18),
    # 문파 신물 갑옷
    "sect_shaolin": dict(cloth="#d88a28", sleeve="#c4761c", plate="#c89a3a", trim="#7a3a14", accent="#f8d878", belt="#6a2a10", bracer="#a8782a", leg="#7a3a14", pattern="plates", emblem="lotus"),
    "sect_wudang": dict(cloth="#2a3c6a", sleeve="#34487c", plate="#c8ccd8", trim="#1c2a52", accent="#ffffff", belt="#1a2440", bracer="#9aa4ba", leg="#1e2a4a", pattern="lamellar", emblem="taiji"),
    "sect_huashan": dict(cloth="#6a2a3a", sleeve="#7a3446", plate="#e8dcd8", trim="#c84a6a", accent="#f6a0b8", belt="#4a1a28", bracer="#d8c8c8", leg="#4a1e2a", pattern="scales", emblem="plum"),
    "sect_emei": dict(cloth="#8a6a2a", sleeve="#9a7a38", plate="#efe6cc", trim="#c8a040", accent="#f8e0a0", belt="#5a4218", bracer="#d8c8a0", leg="#5a4a2a", pattern="plates", emblem="lotus"),
    "sect_kunlun": dict(cloth="#2a5a7a", sleeve="#346a8c", plate="#cfe6f4", trim="#6ab4e0", accent="#ffffff", belt="#1c3a52", bracer="#a8cce0", leg="#1e3e56", pattern="scales", emblem="cloud"),
    "sect_kongtong": dict(cloth="#4a3a2a", sleeve="#5a4632", plate="#8a6a46", trim="#c8a060", accent="#3a2a1c", belt="#2a1e14", bracer="#6a5038", leg="#3a2c20", pattern="plates", emblem="fist"),
    "sect_qingcheng": dict(cloth="#2a4a2e", sleeve="#345a38", plate="#6a9a5a", trim="#c8b87a", accent="#a8d888", belt="#1e3420", bracer="#5a7a48", leg="#1e3422", pattern="lamellar", emblem="bamboo"),
    "sect_diancang": dict(cloth="#8a3a14", sleeve="#9a461c", plate="#e8a83a", trim="#7a2a0c", accent="#ffd860", belt="#5a2410", bracer="#c88a30", leg="#5a2610", pattern="scales", emblem="sun"),
    "sect_zhongnan": dict(cloth="#e4e0d6", sleeve="#d4d0c4", plate="#2a2a30", trim="#8a8a92", accent="#f0f0ea", belt="#1a1a1e", bracer="#3a3a42", leg="#26262c", pattern="plates", emblem="talisman"),
    "sect_beggars": dict(cloth="#6a6a3a", sleeve="#5a5a30", plate="#8a7a4a", trim="#4a6a2a", accent="#9ac85a", belt="#5a4020", bracer="#7a6a42", leg="#4a4228", pattern="leather", emblem="bamboo"),
    "sect_tang": dict(cloth="#2a1a36", sleeve="#36223e", plate="#5a3a72", trim="#1a1220", accent="#7cf06a", belt="#140c1a", bracer="#4a3058", leg="#1e1426", pattern="scales", emblem="needle"),
    "sect_namgung": dict(cloth="#1e4a7a", sleeve="#28588c", plate="#9cc8ee", trim="#e8eef6", accent="#ffffff", belt="#16365a", bracer="#7aaedc", leg="#18385c", pattern="lamellar", emblem="cloud"),
    "sect_murong": dict(cloth="#1e5a5a", sleeve="#286a6a", plate="#c8d6d8", trim="#4ab0b0", accent="#a8eef0", belt="#163e3e", bracer="#9ab8ba", leg="#184444", pattern="plates", emblem="water"),
    "sect_peng": dict(cloth="#3a1612", sleeve="#4a1c16", plate="#2a2a2e", trim="#b8321e", accent="#e8a030", belt="#1a0c0a", bracer="#3a3a40", leg="#24100c", pattern="plates", emblem="tiger"),
    "sect_zhuge": dict(cloth="#3a2a1a", sleeve="#4a3620", plate="#8a6a3a", trim="#d8b060", accent="#f0e0b0", belt="#2a1c10", bracer="#6a5232", leg="#2a1e12", pattern="lamellar", emblem="bagua"),
}



# ---------------- 직업 도포 (갑옷 없을 때) ----------------
def robe_shirt(L):
    p = Painter()
    robe, trim, inner, sash = L["robe"], L["trim"], L["inner"], L["sash"]
    for k in T:
        x, y, w, h = T[k]
        p.grad_rect(x, y, w, h, shade(robe, 1.06), shade(robe, 0.86))
        # 천 주름 결
        for i in range(int(w / 16)):
            p.line(x + 8 + i * 16, y, x + 8 + i * 16, y + h, shade(robe, 0.93), 1, 0.6)
    for key in ("t_front", "t_back", "t_right", "t_left"):
        x, y, w, h = p.clip(key)
        p.grad_rect(x, y + h - 24, w, 18, shade(sash, 1.15), shade(sash, 0.75))
        p.unclip()
    # 앞: 교령 (오른쪽 섶이 왼쪽 위로 겹친다) + 속깃
    x, y, w, h = p.clip("t_front")
    c = p.c
    c.move_to(x + w * 0.3, y); c.line_to(x + w * 0.5, y + 26); c.line_to(x + w * 0.7, y); c.close_path()
    c.set_source_rgb(*inner); c.fill()
    p.c.set_line_cap(cairo.LINE_CAP_BUTT)
    p.line(x + w * 0.28, y, x + w * 0.78, y + h - 24, trim, 10)
    p.line(x + w * 0.72, y, x + w * 0.5, y + 30, trim, 10)
    p.line(x + w * 0.28, y, x + w * 0.78, y + h - 24, shade(trim, 1.35), 1.5)
    # 허리띠 매듭
    p.rect(x + w * 0.62, y + h - 26, 14, 22, shade(sash, 0.7))
    p.unclip()
    # 뒤: 목깃
    x, y, w, h = p.clip("t_back")
    p.rect(x + w * 0.25, y, w * 0.5, 8, trim)
    p.unclip()
    # 소매 끝 + (궁수) 완대
    for side in ("ra", "la"):
        for face in ("in", "back", "out", "front"):
            x, y, w, h = p.clip(f"{side}_{face}")
            p.grad_rect(x, y + h - 20, w, 20, shade(trim, 1.15), shade(trim, 0.8))
            if L.get("bracer"):
                p.grad_rect(x, y + h - 52, w, 30, shade(L["bracer"], 1.15), shade(L["bracer"], 0.75))
                for k in range(3):
                    p.line(x, y + h - 46 + k * 9, x + w, y + h - 46 + k * 9, shade(L["bracer"], 0.55), 1)
            p.unclip()
    return p


def robe_pants(L):
    p = Painter()
    robe, trim, pants_c, inner = L["robe"], L["trim"], L["pants"], L["inner"]
    for k in T:
        x, y, w, h = T[k]
        p.grad_rect(x, y, w, h, shade(pants_c, 1.05), shade(pants_c, 0.85))
    for key in ("t_front", "t_back", "t_right", "t_left"):
        x, y, w, h = p.clip(key)
        p.grad_rect(x, y, w, h, shade(robe, 1.05), shade(robe, 0.9))
        p.grad_rect(x, y + h - 30, w, 14, shade(L["sash"], 1.1), shade(L["sash"], 0.7))
        p.unclip()
    for side in ("ra", "la"):
        for face in ("in", "back", "out", "front"):
            x, y, w, h = p.clip(f"{side}_{face}")
            # 도포 자락 (넓적다리 위쪽) + 단
            if face != "in":
                p.grad_rect(x, y, w, h * 0.5, shade(robe, 1.05), shade(robe, 0.85))
                p.rect(x, y + h * 0.5 - 8, w, 8, trim)
            # 각반
            p.grad_rect(x, y + h * 0.74, w, h * 0.2, shade(inner, 1.0), shade(inner, 0.8))
            for k in range(3):
                p.line(x, y + h * 0.76 + k * 8, x + w, y + h * 0.8 + k * 8, shade(inner, 0.6), 1)
            p.unclip()
    return p


JOBS = {
    "job_swordsman": dict(robe="#e2e6ee", trim="#305696", inner="#fafafa", sash="#283c6e", pants="#3c4250"),
    "job_archer": dict(robe="#60764a", trim="#785432", inner="#e6dcc4", sash="#6e4828", pants="#463e32", bracer="#6e4828"),
    "job_taoist": dict(robe="#d6ba68", trim="#1e1e22", inner="#f4f0e4", sash="#1e1e22", pants="#28282c"),
    "job_musician": dict(robe="#ceaad2", trim="#6e3c82", inner="#faf4f8", sash="#965096", pants="#5a4664"),
    "job_master": dict(robe="#7e1c1e", trim="#d6aa46", inner="#f6eedc", sash="#d6aa46", pants="#2e1e1e"),
}


def preview(names):
    """미리보기: 앞 몸통 + 양팔 앞 + 다리 앞을 사람 모양으로"""
    from PIL import Image
    cols = 5
    cw, ch = 200, 300
    rowsN = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cw, rowsN * ch), (60, 60, 64))
    for i, n in enumerate(names):
        sh = Image.open(os.path.join(OUT, n + "_shirt.png")).convert("RGBA")
        pa = Image.open(os.path.join(OUT, n + "_pants.png")).convert("RGBA")
        ox, oy = (i % cols) * cw + 36, (i // cols) * ch + 20
        def put(img, box, at):
            x, y, w, h = box
            sheet.paste(img.crop((x, y, x + w, y + h)), at)
        put(pa, T["ra_front"], (ox + 32, oy + 128))
        put(pa, T["la_front"], (ox + 96, oy + 128))
        put(sh, T["t_front"], (ox + 32, oy))
        put(sh, T["ra_front"], (ox - 32, oy))
        put(sh, T["la_front"], (ox + 160, oy))
    sheet.save(os.path.join(OUT, "preview.png"))


if __name__ == "__main__":
    for name, L in LOOKS.items():
        L = {k: (rgb(v) if isinstance(v, str) and v.startswith("#") else v) for k, v in L.items()}
        shirt(L).save(os.path.join(OUT, name + "_shirt.png"))
        pants(L).save(os.path.join(OUT, name + "_pants.png"))
    for name, L in JOBS.items():
        L = {k: rgb(v) for k, v in L.items()}
        robe_shirt(L).save(os.path.join(OUT, name + "_shirt.png"))
        robe_pants(L).save(os.path.join(OUT, name + "_pants.png"))
    preview(list(JOBS.keys()) + list(LOOKS.keys())[:5])
    print("ok", len(LOOKS))
