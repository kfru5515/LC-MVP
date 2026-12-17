"""LC MVP 스킬 이펙트 텍스처 생성기.
모두 흰색 + 알파(모양) RGBA PNG. Roblox에서 ImageColor3 / ParticleEmitter.Color 로 색을 입힌다."""
import math
import os
import sys

import cairocffi as cairo
import cv2
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def save_alpha(name, a, rgb=None):
    """a: float32 0..1 alpha. rgb: optional float 0..1 brightness (white by default)."""
    a = np.clip(a, 0, 1)
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    v = np.full((h, w), 255, np.uint8) if rgb is None else (np.clip(rgb, 0, 1) * 255).astype(np.uint8)
    img[..., 0] = v
    img[..., 1] = v
    img[..., 2] = v
    img[..., 3] = (a * 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name + ".png"), img)


def grid(n, m=None):
    m = m or n
    y, x = np.mgrid[0:n, 0:m].astype(np.float32)
    return (x + 0.5) / m * 2 - 1, (y + 0.5) / n * 2 - 1


def fbm(n, octaves=5, seed=0):
    r = np.random.default_rng(seed)
    acc = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = 4 * 2 ** o
        base = r.random((s, s)).astype(np.float32)
        acc += cv2.resize(base, (n, n), interpolation=cv2.INTER_CUBIC) * amp
        tot += amp
        amp *= 0.5
    acc /= tot
    return (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)


def cairo_alpha(w, h, draw):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    ctx = cairo.Context(surf)
    ctx.set_source_rgba(1, 1, 1, 1)
    draw(ctx)
    surf.flush()
    buf = np.frombuffer(surf.get_data(), np.uint8).reshape(h, surf.get_stride() // 4, 4)[:, :w]
    return buf[..., 3].astype(np.float32) / 255.0


# 1) glow ---------------------------------------------------------------
x, y = grid(256)
r = np.sqrt(x * x + y * y)
save_alpha("glow", np.exp(-r * r * 5.0) * (r < 1))

# 2) flare: 4갈래 빛 + 중심 ------------------------------------------------
x, y = grid(512)
r = np.sqrt(x * x + y * y)
core = np.exp(-r * r * 30)
halo = np.exp(-r * r * 6) * 0.45
streak_h = np.exp(-(y * y) * 2500) * np.exp(-np.abs(x) * 2.2)
streak_v = np.exp(-(x * x) * 2500) * np.exp(-np.abs(y) * 2.2)
diag = lambda u, v: np.exp(-((u - v) ** 2) * 1800) * np.exp(-np.abs(u + v) * 4.5) * 0.35
fl = core + halo + streak_h + streak_v + diag(x, y) + diag(x, -y)
save_alpha("flare", fl * (r < 1))

# 3) spark streak (세로로 긴 불꽃, VelocityParallel 용) ----------------------
x, y = grid(256)
sp = np.exp(-(x * x) * 120) * np.clip(1 - np.abs(y), 0, 1) ** 1.5
sp += np.exp(-(x * x + y * y) * 40) * 0.6
save_alpha("spark", sp)

# 4) shockwave ring -----------------------------------------------------
x, y = grid(512)
r = np.sqrt(x * x + y * y)
edge = np.exp(-((r - 0.9) ** 2) * 900)
inner = np.clip((r - 0.35) / 0.55, 0, 1) ** 2.2 * 0.5 * (r < 0.9)
save_alpha("ring", edge + inner)

# 5) slash crescent (위에서 본 칼날 궤적, 위쪽이 진행 방향) -------------------------
W, H = 1024, 1024
x, y = grid(H, W)
r = np.sqrt(x * x + (y - 0.0) ** 2)
ang = np.arctan2(x, -y)  # 0 = 위
span = math.radians(150)
t = np.clip(1 - np.abs(ang) / (span / 2), 0, 1)  # 가운데 1, 끝 0
thick = 0.04 + 0.34 * np.sin(np.clip(t, 0, 1) * math.pi / 2) ** 1.1
outer = 0.94
d = outer - r  # 바깥 날 기준 안쪽 거리
blade = np.clip(1 - np.abs(d - thick * 0.15) / 0.012, 0, 1) * (t > 0)  # 날카로운 바깥 선
body = np.clip(1 - d / thick, 0, 1) ** 1.25 * (d > 0) * (t > 0)
line = np.interp(np.clip(r, 0, 1), np.linspace(0, 1, 400), np.random.default_rng(5).random(400)).astype(np.float32)
line = cv2.GaussianBlur(line, (0, 0), 1.2)
streaks = 0.7 + 0.3 * line
sl = (blade * 1.0 + body * streaks * 0.95) * np.clip(t * 1.6, 0, 1)
bright = np.clip(0.75 + blade * 0.25, 0, 1)
save_alpha("slash", sl, bright)

# 6) 도가 법진 (바닥 문양) ---------------------------------------------------
S = 1024
TRI = ["111", "011", "101", "001", "110", "010", "100", "000"]  # 팔괘 (1=양효)


def draw_seal(ctx):
    c = S / 2
    ctx.translate(c, c)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)

    def circle(rr, w):
        ctx.set_line_width(w)
        ctx.arc(0, 0, rr, 0, 2 * math.pi)
        ctx.stroke()

    circle(500, 10)
    circle(476, 4)
    # 눈금
    for i in range(144):
        a = i / 144 * 2 * math.pi
        l = 18 if i % 6 == 0 else 9
        ctx.set_line_width(4 if i % 6 == 0 else 2.5)
        ctx.move_to(math.cos(a) * 470, math.sin(a) * 470)
        ctx.line_to(math.cos(a) * (470 - l), math.sin(a) * (470 - l))
        ctx.stroke()
    circle(440, 3)
    # 팔괘
    for k, tri in enumerate(TRI):
        ctx.save()
        ctx.rotate(k / 8 * 2 * math.pi)
        for j, bit in enumerate(tri):
            yy = -(405 - j * 26)
            ctx.set_line_width(13)
            if bit == "1":
                ctx.move_to(-62, yy)
                ctx.line_to(62, yy)
            else:
                ctx.move_to(-62, yy)
                ctx.line_to(-12, yy)
                ctx.move_to(12, yy)
                ctx.line_to(62, yy)
            ctx.stroke()
        ctx.restore()
    circle(318, 6)
    # 팔각 두 겹
    for rot in (0, math.pi / 8):
        ctx.set_line_width(4)
        for i in range(9):
            a = rot + i / 8 * 2 * math.pi
            (ctx.move_to if i == 0 else ctx.line_to)(math.cos(a) * 300, math.sin(a) * 300)
        ctx.stroke()
    # 작은 원 고리
    for i in range(16):
        a = i / 16 * 2 * math.pi
        ctx.set_line_width(3)
        ctx.arc(math.cos(a) * 250, math.sin(a) * 250, 11, 0, 2 * math.pi)
        ctx.stroke()
    circle(222, 5)
    circle(205, 2.5)
    # 별 (팔방)
    ctx.set_line_width(3)
    pts = [(math.cos(i / 8 * 2 * math.pi) * 205, math.sin(i / 8 * 2 * math.pi) * 205) for i in range(8)]
    for i in range(8):
        ctx.move_to(*pts[i])
        ctx.line_to(*pts[(i + 3) % 8])
    ctx.stroke()
    circle(130, 6)


seal = cairo_alpha(S, S, draw_seal)
glow = cv2.GaussianBlur(seal, (0, 0), 6) * 0.9
save_alpha("seal", np.clip(seal + glow, 0, 1))

# 7) smoke puff ----------------------------------------------------------
x, y = grid(256)
r = np.sqrt(x * x + y * y)
n = fbm(256, 5, 11)
sm = np.clip(1 - r, 0, 1) ** 1.2 * (0.45 + 0.75 * n)
sm = np.clip((sm - 0.15) * 1.6, 0, 1)
save_alpha("smoke", cv2.GaussianBlur(sm, (0, 0), 2))

# 8) lightning (세로, Beam 용) ---------------------------------------------
BW, BH = 256, 1024


def draw_bolt(ctx):
    def branch(x0, y0, x1, y1, w, depth):
        pts = [(x0, y0)]
        segs = 14
        for i in range(1, segs):
            tt = i / segs
            jit = (rng.random() - 0.5) * 70 * (1 - abs(tt - 0.5))
            pts.append((x0 + (x1 - x0) * tt + jit, y0 + (y1 - y0) * tt))
        pts.append((x1, y1))
        ctx.set_line_width(w)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        ctx.move_to(*pts[0])
        for p in pts[1:]:
            ctx.line_to(*p)
        ctx.stroke()
        if depth > 0:
            for _ in range(2):
                i = rng.integers(3, segs - 3)
                px, py = pts[i]
                branch(px, py, px + (rng.random() - 0.5) * 160, py + 120 + rng.random() * 140, w * 0.45, depth - 1)

    branch(BW / 2, 0, BW / 2, BH, 9, 2)


core = cairo_alpha(BW, BH, draw_bolt)
glow = cv2.GaussianBlur(core, (0, 0), 7)
save_alpha("bolt", np.clip(core + glow * 1.4, 0, 1))

# 9) trail band (가로 = 길이, 세로 = 폭) ----------------------------------------
x, y = grid(64, 256)
band = np.exp(-(y * y) * 6) * (0.65 + 0.35 * np.exp(-(y * y) * 60))
save_alpha("trail", band)

# 10) wind swirl --------------------------------------------------------
def draw_wind(ctx):
    ctx.translate(256, 256)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for k in range(3):
        ctx.save()
        ctx.rotate(k * 2 * math.pi / 3)
        steps = 60
        for i in range(steps):
            t0, t1 = i / steps, (i + 1) / steps
            a0, a1 = t0 * math.pi * 1.25, t1 * math.pi * 1.25
            r0, r1 = 60 + t0 * 180, 60 + t1 * 180
            ctx.set_line_width(2 + 16 * math.sin(t0 * math.pi))
            ctx.move_to(math.cos(a0) * r0, math.sin(a0) * r0)
            ctx.line_to(math.cos(a1) * r1, math.sin(a1) * r1)
            ctx.stroke()
        ctx.restore()


wind = cairo_alpha(512, 512, draw_wind)
save_alpha("wind", np.clip(wind * 0.9 + cv2.GaussianBlur(wind, (0, 0), 5) * 0.6, 0, 1))

# 11) ground crack ------------------------------------------------------
def draw_crack(ctx):
    ctx.translate(256, 256)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)

    def crack(x, y, a, length, w, depth):
        steps = 8
        for i in range(steps):
            a += (rng.random() - 0.5) * 0.7
            nx, ny = x + math.cos(a) * length / steps, y + math.sin(a) * length / steps
            ctx.set_line_width(max(1.2, w * (1 - i / steps)))
            ctx.move_to(x, y)
            ctx.line_to(nx, ny)
            ctx.stroke()
            if depth > 0 and rng.random() < 0.25:
                crack(nx, ny, a + (rng.random() - 0.5) * 1.6, length * 0.45, w * 0.6, depth - 1)
            x, y = nx, ny

    for k in range(9):
        a = k / 9 * 2 * math.pi + rng.random() * 0.4
        crack(math.cos(a) * 18, math.sin(a) * 18, a, 170 + rng.random() * 70, 9, 2)
    ctx.arc(0, 0, 30, 0, 2 * math.pi)
    ctx.fill()


cr = cairo_alpha(512, 512, draw_crack)
save_alpha("crack", np.clip(cr + cv2.GaussianBlur(cr, (0, 0), 3) * 0.5, 0, 1))

# 12) flame -------------------------------------------------------------
x, y = grid(256)
yy = (y + 1) / 2  # 0 위 .. 1 아래
width = 0.15 + 0.55 * np.sin(np.clip(yy, 0, 1) * math.pi * 0.9) ** 1.5
n = fbm(256, 4, 21)
fla = np.clip(1 - np.abs(x) / (width + 1e-3), 0, 1) ** 1.3 * np.clip(yy * 2.2, 0, 1)
fla *= 0.6 + 0.6 * n
save_alpha("flame", cv2.GaussianBlur(np.clip(fla, 0, 1), (0, 0), 3))

# 13) shard (얼음·금강 파편 / 칼기 조각) -----------------------------------------
def draw_shard(ctx):
    ctx.move_to(128, 10)
    ctx.line_to(170, 150)
    ctx.line_to(128, 246)
    ctx.line_to(90, 140)
    ctx.close_path()
    ctx.fill()


sh = cairo_alpha(256, 256, draw_shard)
save_alpha("shard", np.clip(sh * 0.85 + cv2.GaussianBlur(sh, (0, 0), 5) * 0.6, 0, 1))

# 14) note (음표) ---------------------------------------------------------
def draw_note(ctx):
    ctx.save()
    ctx.translate(92, 190)
    ctx.scale(1.35, 1.0)
    ctx.rotate(-0.35)
    ctx.arc(0, 0, 34, 0, 2 * math.pi)
    ctx.fill()
    ctx.restore()
    ctx.rectangle(124, 50, 13, 140)
    ctx.fill()
    ctx.move_to(137, 50)
    ctx.curve_to(180, 70, 200, 110, 170, 150)
    ctx.curve_to(185, 110, 165, 90, 137, 88)
    ctx.close_path()
    ctx.fill()


no = cairo_alpha(256, 256, draw_note)
save_alpha("note", np.clip(no + cv2.GaussianBlur(no, (0, 0), 6) * 0.7, 0, 1))

print("done", sorted(os.listdir(OUT)))
