"""강호 지도 바탕 그림(PNG) 만들기.

입력
  heights.txt : Studio에서 뽑은 16스터드 칸 지면 높이 (250열 x 150줄, 한 글자 = (높이+60)/5, 문자 33부터)
  ../../src/ReplicatedStorage/MapRaster.lua : 칸 종류 (물·풀·모래·바위·눈·성)
  WorldMap 벡터 (강·길·만리장성) 은 아래 DATA에 적어 둔다 (Studio WorldMap 모듈에서 뽑은 값)

출력
  worldmap.png (1024 x 614) : 옛 지도풍 채색 + 언덕 음영 + 등고선 + 물가 + 길·강·장성

  python3 tools/mapimage/render_map.py
"""
import math
import os
import re
import sys

import cairocffi as cairo
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))

MIN_X, MAX_X, MIN_Z, MAX_Z = -2500, 1500, -900, 1500
NX, NZ, CELL = 250, 150, 16
BASE_W = 1024  # 벡터(cairo) 좌표 기준 폭
BASE_H = round(BASE_W * (MAX_Z - MIN_Z) / (MAX_X - MIN_X))  # 614
K = 2  # 실제 그림 = 기준의 K배 (2048 x 1228) → 1024 x 614 조각 4장으로 나눠 올린다 (Roblox 그림 한 장 최대 1024)
OUT_W, OUT_H = BASE_W * K, BASE_H * K
SX = BASE_W / (MAX_X - MIN_X)
SZ = BASE_H / (MAX_Z - MIN_Z)

DATA = {
    "town": (-38, 2),
    "regions": [
        ((249, 287), []), ((420, 30), []), ((-430, -30), []), ((-760, 230), []),
        ((1020, -60), [(640, -230)]), ((0, -470), []), ((620, -560), []), ((-560, -480), []),
        ((-1130, -420), []), ((0, 430), []), ((520, 560), []), ((1120, 520), []),
        ((-560, 640), []), ((-930, 460), []), ((-1180, 780), []), ((-1060, 1180), [(-300, 860)]),
        ((0, 1100), [(240, 640)]), ((1080, 1150), []), ((-1720, 20), [(-1400, -60)]),
        ((-2170, -250), [(-1400, -60), (-1720, 20)]),
    ],
    "rivers": [
        ([(-1500, -260), (-1000, -200), (-600, -330), (-200, -300), (200, -320), (600, -260), (1000, -330), (1500, -280)], 46),
        ([(-1500, 1000), (-1000, 1040), (-600, 960), (-200, 900), (300, 920), (700, 1000), (1100, 960), (1500, 1020)], 60),
    ],
    "wall": {"x0": -1000, "x1": 1304, "z": -862},
}


def px(x, z):
    return (x - MIN_X) * SX, (z - MIN_Z) * SZ


# ---------------------------------------------------------------- 입력
def load_heights():
    rows = open(os.path.join(HERE, "heights.txt"), encoding="ascii").read().split("\n")[:NZ]
    h = np.array([[(ord(c) - 33) * 5 - 60 for c in r] for r in rows], dtype=np.float32)
    assert h.shape == (NZ, NX), h.shape
    return h


def load_classes():
    src = open(os.path.join(ROOT, "src", "ReplicatedStorage", "MapRaster.lua"), encoding="utf-8").read()
    keys = re.findall(r'"([A-Z]\d\d)"', re.search(r"keys = \{(.*?)\}", src).group(1))
    data = re.sub(r"\s", "", re.search(r"data = \[\[(.*?)\]\]", src, re.S).group(1))
    digits = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-"
    val = {c: i for i, c in enumerate(digits)}
    grid = np.full((NZ, NX), "X", dtype="<U1")
    for p in range(0, len(data) - 7, 8):
        v = [val[c] for c in data[p:p + 8]]
        i, j, w, hh, k = v[0] * 64 + v[1], v[2] * 64 + v[3], v[4] * 64 + v[5], v[6], keys[v[7] - 1]  # Lua 1부터
        grid[j:j + hh, i:i + w] = k[0]
    return grid


# ---------------------------------------------------------------- 그리기 도우미
def up(a, order=3):
    """칸 격자(NZ x NX) → 출력 크기. 칸 가운데가 픽셀 자리에 맞도록."""
    ys = (np.arange(OUT_H) + 0.5) / OUT_H * NZ - 0.5
    xs = (np.arange(OUT_W) + 0.5) / OUT_W * NX - 0.5
    yy, xx = np.meshgrid(ys, xs, indexing="ij")
    return ndimage.map_coordinates(a, [yy, xx], order=order, mode="nearest")


def fbm(shape, seed, octaves=5, base=6):
    rng = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = base * 2 ** o
        g = rng.random((n + 1, int(n * shape[1] / shape[0]) + 1)).astype(np.float32)
        ys = np.linspace(0, g.shape[0] - 1, shape[0])
        xs = np.linspace(0, g.shape[1] - 1, shape[1])
        yy, xx = np.meshgrid(ys, xs, indexing="ij")
        out += amp * ndimage.map_coordinates(g, [yy, xx], order=3, mode="reflect")
        tot += amp
        amp *= 0.5
    return out / tot


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def rgb(*c):
    return np.array(c, np.float32) / 255.0


def catmull(points, steps=16):
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = (np.array(pts[k], float) for k in (i - 1, i, i + 1, i + 2))
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(np.array(points[-1], float))
    return out


# ---------------------------------------------------------------- 본 그림
def main():
    hgt = load_heights()
    cls = load_classes()

    # 높이: 칸 사이를 부드럽게
    H = ndimage.gaussian_filter(up(ndimage.gaussian_filter(hgt, 0.6)), 1.0 * K)

    # 칸 종류 → 부드러운 섞임 비율
    names = "GDRSCWX"
    w = {}
    for n in names:
        m = ndimage.gaussian_filter((cls == n).astype(np.float32), 0.7)
        w[n] = ndimage.gaussian_filter(up(m, order=1), 1.6 * K)
    total = sum(w.values()) + 1e-6
    for n in names:
        w[n] /= total

    noise = fbm((OUT_H, OUT_W), 3)
    noise2 = fbm((OUT_H, OUT_W), 11, base=24, octaves=3)

    # 땅 색 (높이에 따라)
    t_low = np.clip((H - 0) / 60, 0, 1)
    t_mid = np.clip((H - 60) / 120, 0, 1)
    t_hi = np.clip((H - 180) / 160, 0, 1)
    grass = lerp(rgb(184, 196, 122), rgb(136, 166, 92), t_low)
    grass = lerp(grass, rgb(112, 132, 86), t_mid)
    grass = lerp(grass, rgb(128, 116, 92), t_hi)
    grass = grass * (0.92 + 0.16 * noise[..., None])
    sand = lerp(rgb(226, 204, 156), rgb(206, 172, 120), np.clip(H / 160, 0, 1)) * (0.95 + 0.1 * noise2[..., None])
    rock = lerp(rgb(150, 138, 120), rgb(124, 114, 104), np.clip(H / 300, 0, 1))
    snow = lerp(rgb(226, 230, 234), rgb(246, 248, 252), np.clip(H / 300, 0, 1))
    city = np.broadcast_to(rgb(206, 176, 132), grass.shape)
    paper = rgb(228, 210, 168)
    land = (grass * w["G"][..., None] + sand * w["D"][..., None] + rock * w["R"][..., None]
            + snow * w["S"][..., None] + city * w["C"][..., None] + paper * w["X"][..., None])
    land_w = 1 - w["W"]
    land = land / np.maximum(land_w, 1e-3)[..., None]

    # 언덕 음영 (북서쪽 빛)
    px_studs = (MAX_X - MIN_X) / OUT_W
    gy, gx = np.gradient(H, px_studs)
    slope = np.arctan(np.hypot(gx, gy) * 3.0)  # 높이를 과장해 산이 또렷하게
    aspect = np.arctan2(-gx, gy)
    az, alt = math.radians(315), math.radians(42)
    shade = np.sin(alt) * np.cos(slope) + np.cos(alt) * np.sin(slope) * np.cos(az - aspect)
    shade = np.clip(shade, 0, 1) / np.sin(alt)  # 평지 = 1
    shade = np.clip(0.3 + 0.7 * shade, 0.38, 1.3)
    land = land * shade[..., None]

    # 등고선 (40스터드마다, 높은 곳만 진하게)
    lev = H / 40.0
    frac = np.abs(lev - np.round(lev))
    edge = np.clip(1 - frac / (0.06 + 0.02 * (np.hypot(gx, gy) * 20)), 0, 1)
    edge *= np.clip((H - 20) / 60, 0, 1) * 0.35 * land_w
    land = land * (1 - edge[..., None] * 0.6) + rgb(96, 70, 48) * edge[..., None] * 0.6

    # 물: 물가에서 멀수록 짙게, 물가에 밝은 띠
    wm = w["W"]
    water_mask = wm > 0.5
    dist_in = ndimage.distance_transform_edt(water_mask)
    dist_out = ndimage.distance_transform_edt(~water_mask)
    deep = np.clip(dist_in / (14 * K), 0, 1)
    water = lerp(rgb(124, 176, 196), rgb(64, 112, 150), deep)
    ripple = 0.5 + 0.5 * np.sin((dist_in * 1.1 / K) + noise2 * 6)
    water = water * (0.97 + 0.05 * ripple[..., None] * (deep[..., None] < 0.9))
    t = np.clip((wm - 0.35) / 0.3, 0, 1)
    img = land * (1 - t[..., None]) + water * t[..., None]
    # 물가 테두리 (진한 선 + 바깥쪽 옅은 물빛 번짐)
    shore = np.clip(1 - np.abs(dist_out - 0.6 * K) / (1.2 * K), 0, 1) * (~water_mask)
    img = img * (1 - shore[..., None] * 0.45) + rgb(60, 96, 120) * shore[..., None] * 0.45
    halo = np.clip(1 - dist_out / (5 * K), 0, 1) * (~water_mask) * 0.18
    img = img * (1 - halo[..., None]) + rgb(150, 190, 200) * halo[..., None]

    # 종이 질감·옛 지도 빛바램
    grain = fbm((OUT_H, OUT_W), 77, base=40, octaves=3)
    img = img * (0.93 + 0.1 * grain[..., None])
    img = img * 0.84 + rgb(236, 220, 180) * 0.16
    yy, xx = np.mgrid[0:OUT_H, 0:OUT_W]
    vx = np.minimum(xx, OUT_W - 1 - xx) / (60.0 * K)
    vy = np.minimum(yy, OUT_H - 1 - yy) / (60.0 * K)
    vig = np.clip(np.minimum(vx, vy), 0, 1)
    img = img * (0.78 + 0.22 * vig[..., None])

    base = (np.clip(img, 0, 1) * 255).astype(np.uint8)

    # 숲: 풀밭 중턱에 옛 지도식 나무 점 (짙은 초록 동그라미 + 그림자)
    forest_mask = fbm((OUT_H, OUT_W), 5, base=8, octaves=4)
    rng = np.random.default_rng(9)
    trees = []
    for _ in range(26000):
        x, y = rng.random() * BASE_W, rng.random() * BASE_H  # 기준 좌표
        iy, ix = int(y * K), int(x * K)
        if w["G"][iy, ix] > 0.75 and 25 < H[iy, ix] < 230 and forest_mask[iy, ix] > 0.56 and slope[iy, ix] < 0.9:
            trees.append((x, y, 1.1 + rng.random() * 0.9, H[iy, ix]))
    trees.sort(key=lambda t: t[1])

    # ------------------------------------------------ 벡터 (cairo): 강·길·장성
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, OUT_W, OUT_H)
    rgba = np.dstack([base[..., 2], base[..., 1], base[..., 0], np.full(base.shape[:2], 255, np.uint8)])
    buf = surf.get_data()
    np.frombuffer(buf, np.uint8)[:] = rgba.reshape(-1)
    surf.mark_dirty()
    ctx = cairo.Context(surf)
    ctx.scale(K, K)  # 아래 벡터는 모두 기준(1024) 좌표로 그린다
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)

    for x, y, r, h in trees:
        ctx.arc(x + 0.7, y + 0.8, r, 0, 2 * math.pi)
        ctx.set_source_rgba(40 / 255, 50 / 255, 30 / 255, 0.35)
        ctx.fill()
        g = 0.85 + min(h, 200) / 1000
        ctx.arc(x, y, r, 0, 2 * math.pi)
        ctx.set_source_rgba(64 / 255 * g, 104 / 255 * g, 58 / 255 * g, 0.92)
        ctx.fill()
        ctx.arc(x - r * 0.3, y - r * 0.35, r * 0.4, 0, 2 * math.pi)
        ctx.set_source_rgba(140 / 255, 170 / 255, 100 / 255, 0.5)
        ctx.fill()

    def path(points):
        sp = catmull(points)
        x, y = px(*sp[0])
        ctx.move_to(x, y)
        for p in sp[1:]:
            ctx.line_to(*px(*p))

    # 강: 지형 물칸이 좁아 끊겨 보이는 곳을 이어 주는 물줄기 (가운데 밝은 결)
    for pts, width in DATA["rivers"]:
        wpx = max(3.0, width * SX * 0.9)
        path(pts)
        ctx.set_source_rgba(60 / 255, 96 / 255, 120 / 255, 0.85)
        ctx.set_line_width(wpx + 2.2)
        ctx.stroke()
        path(pts)
        ctx.set_source_rgba(86 / 255, 136 / 255, 168 / 255, 1)
        ctx.set_line_width(wpx)
        ctx.stroke()
        path(pts)
        ctx.set_source_rgba(170 / 255, 210 / 255, 226 / 255, 0.45)
        ctx.set_line_width(max(1.0, wpx * 0.25))
        ctx.stroke()

    # 길: 낙양에서 각 지역까지. 겹치는 구간은 한 번만, 흙빛 바탕 + 짙은 점선
    seen = set()
    segs = []
    for pos, via in DATA["regions"]:
        pts = [(0, 0)] + list(via) + [pos]
        key = tuple((round(a / 20), round(b / 20)) for a, b in pts)
        if key in seen:
            continue
        seen.add(key)
        segs.append(pts)
    for pts in segs:
        # 살짝 휘게: 가운데 점을 길 방향의 수직으로 조금 민다 (실제 지형 길도 구불구불)
        smooth = [pts[0]]
        for a, b in zip(pts[:-1], pts[1:]):
            mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            dx, dz = b[0] - a[0], b[1] - a[1]
            ln = math.hypot(dx, dz) or 1
            off = 0.06 * ln * (1 if (int(a[0] + b[1]) // 7) % 2 else -1)
            smooth += [(mx - dz / ln * off, mz + dx / ln * off), b]
        path(smooth)
        ctx.set_source_rgba(236 / 255, 214 / 255, 168 / 255, 0.55)
        ctx.set_line_width(4.2)
        ctx.stroke()
        path(smooth)
        ctx.set_source_rgba(112 / 255, 72 / 255, 40 / 255, 0.9)
        ctx.set_line_width(1.8)
        ctx.set_dash([5, 3.5])
        ctx.stroke()
        ctx.set_dash([])

    # 만리장성: 성벽 띠 + 흉벽 + 망루
    wl = DATA["wall"]
    pts = [(x, wl["z"] + math.sin(x / 80) * 12) for x in range(wl["x0"], int(wl["x1"]) + 1, 20)]
    ctx.move_to(*px(*pts[0]))
    for p in pts[1:]:
        ctx.line_to(*px(*p))
    ctx.set_source_rgba(84 / 255, 60 / 255, 42 / 255, 1)
    ctx.set_line_width(4.5)
    ctx.stroke()
    ctx.move_to(*px(*pts[0]))
    for p in pts[1:]:
        ctx.line_to(*px(*p))
    ctx.set_source_rgba(214 / 255, 192 / 255, 152 / 255, 1)
    ctx.set_line_width(1.6)
    ctx.stroke()
    for k, p in enumerate(pts):
        x, y = px(*p)
        if k % 2 == 0:
            ctx.rectangle(x - 0.9, y - 3.6, 1.8, 1.4)
            ctx.set_source_rgba(84 / 255, 60 / 255, 42 / 255, 1)
            ctx.fill()
        if k % 12 == 0:
            ctx.rectangle(x - 3, y - 4, 6, 7)
            ctx.set_source_rgba(84 / 255, 60 / 255, 42 / 255, 1)
            ctx.fill()
            ctx.rectangle(x - 1.8, y - 2.8, 3.6, 3)
            ctx.set_source_rgba(214 / 255, 192 / 255, 152 / 255, 1)
            ctx.fill()

    # 낙양성: 성벽 사각형
    tx, ty = px(*DATA["town"])
    r = 88 * SX
    ctx.rectangle(tx - r, ty - r, r * 2, r * 2)
    ctx.set_source_rgba(176 / 255, 120 / 255, 70 / 255, 0.35)
    ctx.fill_preserve()
    ctx.set_source_rgba(96 / 255, 60 / 255, 36 / 255, 0.95)
    ctx.set_line_width(2)
    ctx.stroke()

    surf.flush()
    arr = np.frombuffer(surf.get_data(), np.uint8).reshape(OUT_H, OUT_W, 4)
    out = np.dstack([arr[..., 2], arr[..., 1], arr[..., 0]])
    outdir = sys.argv[1] if len(sys.argv) > 1 else HERE
    im = Image.fromarray(out)
    im.resize((BASE_W, BASE_H), Image.LANCZOS).save(os.path.join(outdir, "worldmap.png"))  # 미리보기
    for ty in range(K):
        for tx in range(K):
            tile = im.crop((tx * BASE_W, ty * BASE_H, (tx + 1) * BASE_W, (ty + 1) * BASE_H))
            tile.save(os.path.join(outdir, "worldmap_%d%d.png" % (tx, ty)))
    print("saved", outdir, out.shape)


if __name__ == "__main__":
    main()
