"""배경 텍스처: 먼 산 실루엣(수묵화풍 능선 3겹), 안개 입자."""
import os
import sys

import cv2
import numpy as np

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)


def save(name, a, v=None):
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    vv = np.full((h, w), 255, np.uint8) if v is None else (np.clip(v, 0, 1) * 255).astype(np.uint8)
    img[..., 0] = img[..., 1] = img[..., 2] = vv
    img[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name + ".png"), img)


def noise1d(n, scales, seed):
    r = np.random.default_rng(seed)
    acc = np.zeros(n, np.float32)
    amp = 1.0
    for s in scales:
        pts = r.random(s + 3).astype(np.float32)
        xs = np.linspace(0, s, n)
        acc += np.interp(xs, np.arange(s + 3), pts) * amp
        amp *= 0.5
    return acc


def ridge_layer(name, seed, peaks, sharp, W=2048, H=512):
    x = np.arange(W)
    # 큰 봉우리들 (뾰족한 중국 산수화식 봉우리) + 잔 능선
    h = np.zeros(W, np.float32)
    r = np.random.default_rng(seed)
    for _ in range(peaks):
        c = r.random() * W
        wdt = W * (0.03 + r.random() * 0.07)
        ht = 0.35 + r.random() * 0.6
        d = np.minimum(np.abs(x - c), W - np.abs(x - c))  # 가로로 이어 붙여도 이음새 없게
        h = np.maximum(h, ht * np.exp(-(d / wdt) ** sharp))
    h += noise1d(W, [16, 48, 160, 480], seed + 1) * 0.08
    h = (h - h.min()) / (h.max() - h.min())
    h = 0.18 + h * 0.78
    y = np.arange(H)[:, None] / H  # 0 위 .. 1 아래
    top = 1 - h[None, :]
    inside = np.clip((y - top) * H / 2.0, 0, 1)  # 능선 경계 2px 안티에일리어싱
    # 아래로 갈수록 안개에 잠김 (수묵 번짐)
    fade = np.clip(1 - (y - top) / 0.55, 0, 1) ** 0.8
    a = inside * (0.35 + 0.65 * fade)
    # 능선 바로 아래 약간 진하게 (먹선 느낌)
    edge = np.exp(-((y - top) * H / 6.0) ** 2) * inside
    v = 1 - 0.25 * edge
    save(name, a * 0.98, v)


ridge_layer("ridge_far", 3, 18, 1.2)
ridge_layer("ridge_mid", 9, 12, 1.5)
ridge_layer("ridge_near", 21, 9, 1.8)

# 안개 입자 (넓고 부드러운 구름 조각)
S = 512
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S * 2 - 1
r = np.sqrt((xx / 1.0) ** 2 + (yy / 0.55) ** 2)
rng = np.random.default_rng(4)
n = np.zeros((S, S), np.float32)
amp = 1
for o in range(5):
    s = 4 * 2 ** o
    n += cv2.resize(rng.random((s, s)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC) * amp
    amp *= 0.5
n = (n - n.min()) / (n.max() - n.min())
a = np.clip(1 - r, 0, 1) ** 1.4 * (0.5 + 0.7 * n)
save("mist", cv2.GaussianBlur(np.clip(a, 0, 1), (0, 0), 3))
print("ok")
