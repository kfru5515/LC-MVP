# 몸에 덧그리는 무늬(Decal) 이미지: 벨트·신발·목걸이·망토 무늬
#   python3 overlays.py → out/ov_*.png
#   "tint" 이미지는 흰색으로 그려 Decal.Color3(아이템 색)로 물들이고, "fix" 이미지는 제 색 그대로 쓴다.
#   면 하나 전체에 늘어나 붙는다 (벨트 = LowerTorso 면, 신발 = LowerLeg·Foot 면, 목걸이 = UpperTorso 앞면, 망토 = 망토 판 뒷면)
import math, os, cairocffi as cairo

OUT = os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT, exist_ok=True)


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def surf(w=256, h=256):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    return s, cairo.Context(s)


def vgrad(c, x, y, w, h, a, b, alpha=1):
    g = cairo.LinearGradient(x, y, x, y + h)
    g.add_color_stop_rgba(0, a, a, a, alpha)
    g.add_color_stop_rgba(1, b, b, b, alpha)
    c.set_source(g)
    c.rectangle(x, y, w, h)
    c.fill()


def save(s, name):
    s.write_to_png(os.path.join(OUT, "ov_" + name + ".png"))


GOLD = rgb("#e0b44a")
IRON = rgb("#8a9098")
JADE = rgb("#62c48e")
REDC = rgb("#b42a24")

# ---------- 벨트 (LowerTorso 면, 위쪽 절반에 띠) ----------
s, c = surf()
vgrad(c, 0, 10, 256, 100, 1.0, 0.72)
c.set_source_rgba(0, 0, 0, 0.25)
c.rectangle(0, 10, 256, 4); c.fill()
c.rectangle(0, 106, 256, 4); c.fill()
c.set_dash([6, 4]); c.set_source_rgba(0, 0, 0, 0.3); c.set_line_width(2)
for yy in (24, 96):
    c.move_to(0, yy); c.line_to(256, yy); c.stroke()
save(s, "belt_band_tint")

# 앞 장식 (제 색)
s, c = surf()  # leather: 쇠 버클 + 옆 주머니
c.set_source_rgb(*IRON); c.rectangle(100, 14, 56, 92); c.fill()
c.set_source_rgb(*[v * 0.5 for v in IRON]); c.set_line_width(6); c.rectangle(110, 26, 36, 68); c.stroke()
c.set_source_rgb(0.42, 0.28, 0.16); c.rectangle(186, 70, 50, 70); c.fill()
c.set_source_rgb(0.3, 0.2, 0.1); c.rectangle(184, 64, 54, 22); c.fill()
save(s, "belt_leather_fix")
s, c = surf()  # silk: 매듭 + 늘어진 끈 (끈 색은 흰색 → 물들인 띠 위의 금실 테두리만 제 색)
c.set_source_rgb(*GOLD); c.set_line_width(4)
c.move_to(0, 16); c.line_to(256, 16); c.stroke(); c.move_to(0, 104); c.line_to(256, 104); c.stroke()
c.set_source_rgba(0, 0, 0, 0.35)
c.arc(80, 60, 30, 0, 2 * math.pi); c.fill()
for dx in (64, 96):
    c.move_to(dx - 10, 80); c.line_to(dx + 10, 80); c.line_to(dx + 4, 250); c.line_to(dx - 16, 250); c.close_path(); c.fill()
save(s, "belt_silk_fix")
s, c = surf()  # gold: 금 띠판 다섯 + 옥 패물
for k in range(5):
    x = 18 + k * 48
    c.set_source_rgb(*GOLD); c.rectangle(x, 22, 34, 76); c.fill()
    c.set_source_rgb(*[v * 0.6 for v in GOLD]); c.set_line_width(3); c.rectangle(x + 5, 28, 24, 64); c.stroke()
c.set_source_rgb(*JADE); c.arc(190, 170, 34, 0, 2 * math.pi); c.fill()
c.set_source_rgb(0.15, 0.4, 0.28); c.arc(190, 170, 11, 0, 2 * math.pi); c.fill()
c.set_source_rgb(*REDC); c.rectangle(186, 106, 8, 30); c.fill(); c.rectangle(182, 204, 16, 46); c.fill()
save(s, "belt_gold_fix")

# ---------- 신발 ----------
s, c = surf()  # 정강이 아래쪽 장화목 (LowerLeg 면): 아래 55%
vgrad(c, 0, 115, 256, 141, 1.0, 0.7)
c.set_source_rgba(0, 0, 0, 0.3); c.rectangle(0, 115, 256, 10); c.fill()
save(s, "boot_shaft_tint")
s, c = surf()  # 발 (Foot 면 전체)
vgrad(c, 0, 0, 256, 256, 0.95, 0.65)
c.set_source_rgba(0, 0, 0, 0.45); c.rectangle(0, 220, 256, 36); c.fill()  # 밑창
save(s, "boot_foot_tint")
s, c = surf()  # low: 발목 끈 (장화목 면)
c.set_source_rgba(0.25, 0.15, 0.08, 1); c.rectangle(0, 128, 256, 22); c.fill()
for x in (60, 128, 196):
    c.set_source_rgb(*IRON); c.arc(x, 139, 7, 0, 2 * math.pi); c.fill()
save(s, "boot_low_fix")
s, c = surf()  # war: 쇠 정강이 판 (앞면, 정강이 거의 전체)
g = cairo.LinearGradient(60, 0, 196, 0)
g.add_color_stop_rgb(0, *[v * 0.7 for v in IRON]); g.add_color_stop_rgb(0.5, *[min(1, v * 1.35) for v in IRON]); g.add_color_stop_rgb(1, *[v * 0.7 for v in IRON])
c.set_source(g)
c.move_to(56, 24); c.line_to(200, 24); c.line_to(186, 220); c.line_to(128, 246); c.line_to(70, 220); c.close_path(); c.fill()
c.set_source_rgb(*GOLD); c.set_line_width(5)
c.move_to(56, 24); c.line_to(200, 24); c.stroke()
for y in (80, 140):
    c.set_source_rgba(0, 0, 0, 0.35); c.set_line_width(3); c.move_to(66, y); c.line_to(190, y); c.stroke()
save(s, "boot_war_fix")
s, c = surf()  # cloud: 흰 구름 테 (장화목 위 끝)
c.set_source_rgb(0.95, 0.95, 0.97)
for x in range(-10, 270, 44):
    c.arc(x + 22, 128, 24, math.pi, 2 * math.pi); c.fill()
c.rectangle(0, 126, 256, 16); c.fill()
c.set_source_rgb(*GOLD); c.rectangle(0, 142, 256, 5); c.fill()
save(s, "boot_cloud_fix")
s, c = surf()  # cloud: 발등 들린 코 (Foot 앞면)
c.set_source_rgb(0.95, 0.95, 0.97)
c.move_to(80, 220); c.curve_to(90, 60, 166, 60, 176, 220); c.close_path(); c.fill()
c.set_source_rgb(*GOLD); c.set_line_width(5)
c.move_to(80, 220); c.curve_to(90, 60, 166, 60, 176, 220); c.stroke()
save(s, "boot_cloudtoe_fix")

# ---------- 목걸이 (UpperTorso 앞면) ----------
def cord(c, col, w=5, dash=None):
    c.set_source_rgb(*col); c.set_line_width(w)
    if dash:
        c.set_dash(dash)
    c.move_to(70, 0); c.curve_to(80, 60, 110, 90, 128, 96); c.stroke()
    c.move_to(186, 0); c.curve_to(176, 60, 146, 90, 128, 96); c.stroke()
    c.set_dash([])


s, c = surf()  # bead: 나무 구슬 줄 (제 색)
for t in [i / 9 for i in range(10)]:
    for sx in (-1, 1):
        x = 128 + sx * (58 * (1 - t) ** 1.2)
        y = 96 * t ** 0.8
        c.set_source_rgb(0.47, 0.31, 0.2); c.arc(x, y, 8, 0, 2 * math.pi); c.fill()
save(s, "neck_bead_fix")
s, c = surf()
c.set_source_rgb(1, 1, 1); c.arc(128, 112, 20, 0, 2 * math.pi); c.fill()
save(s, "neck_bead_tint")
s, c = surf()  # chain
cord(c, (0.82, 0.84, 0.88), 4, [6, 3])
save(s, "neck_chain_fix")
s, c = surf()
c.set_source_rgb(1, 1, 1)
c.move_to(128, 92); c.line_to(150, 120); c.line_to(128, 150); c.line_to(106, 120); c.close_path(); c.fill()
save(s, "neck_chain_tint")
s, c = surf()  # bi: 붉은 끈 + 옥 벽
cord(c, REDC, 5)
save(s, "neck_bi_fix")
s, c = surf()
c.set_source_rgb(1, 1, 1); c.arc(128, 124, 30, 0, 2 * math.pi); c.fill()
c.set_operator(cairo.OPERATOR_CLEAR); c.arc(128, 124, 10, 0, 2 * math.pi); c.fill()
save(s, "neck_bi_tint")

# ---------- 망토 뒷면 무늬 (제 색, 가운데는 비워 망토 색이 보인다) ----------
W, H = 256, 512
def cape(name, edge, edgeW, extra=None):
    s, c = surf(W, H)
    c.set_source_rgb(*edge)
    c.rectangle(0, H - edgeW, W, edgeW); c.fill()  # 아랫단
    c.rectangle(0, 0, W, 18); c.fill()  # 어깨 깃
    # 천 주름: 어깨에서 모여 아래로 퍼지는 그림자·빛 (옆 테두리는 그리지 않는다 — 판자처럼 보여서)
    for k, x in enumerate((40, 88, 128, 168, 216)):
        dark = k % 2 == 0
        c.move_to(128 + (x - 128) * 0.35 - 6, 18); c.line_to(128 + (x - 128) * 0.35 + 6, 18)
        c.line_to(x + 16, H - edgeW); c.line_to(x - 16, H - edgeW); c.close_path()
        g = cairo.LinearGradient(x - 16, 0, x + 16, 0)
        a = 0.22 if dark else 0.12
        col = (0, 0, 0) if dark else (1, 1, 1)
        g.add_color_stop_rgba(0, *col, 0); g.add_color_stop_rgba(0.5, *col, a); g.add_color_stop_rgba(1, *col, 0)
        c.set_source(g); c.fill()
    if extra:
        extra(c)
    s.write_to_png(os.path.join(OUT, "ov_cape_" + name + ".png"))


cape("v2_short", (0.3, 0.22, 0.14), 26)
cape("v2_long", (0.35, 0.28, 0.2), 30)
def cloud_band(c):
    c.set_source_rgb(*rgb("#78a0dc"))
    c.rectangle(8, 170, W - 16, 26); c.fill()
    c.set_source_rgb(1, 1, 1)
    for x in range(20, W, 54):
        c.arc(x + 14, 183, 9, 0, 2 * math.pi); c.fill()
cape("v2_silkworm", GOLD, 30, cloud_band)
cape("v2_crane", (0.1, 0.09, 0.09), 60)
print("ok")
