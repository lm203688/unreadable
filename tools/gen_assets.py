#!/usr/bin/env python3
"""Deterministic icon and procedural audio generator for The Unreadable."""
import math
import os
import random
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
AUDIO = os.path.join(ASSETS, "audio")
os.makedirs(AUDIO, exist_ok=True)
SERIF_BOLD = os.path.join(ASSETS, "fonts", "DejaVuSerif-Bold.ttf")
SERIF_ITALIC = os.path.join(ASSETS, "fonts", "DejaVuSerif-Italic.ttf")


def make_icon():
    rng = random.Random(72072)
    S = 1024
    yy, xx = np.mgrid[0:S, 0:S]
    t = yy / float(S)
    arr = np.zeros((S, S, 3), dtype=np.float32)
    arr[:, :, 0] = 12 + 44 * t
    arr[:, :, 1] = 9 + 28 * t
    arr[:, :, 2] = 7 + 18 * t

    def glow(cx, cy, radius, color, strength):
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        a = np.clip(1.0 - d / radius, 0, 1) ** 2 * strength
        for i in range(3):
            arr[:, :, i] += (color[i] - arr[:, :, i]) * a

    glow(512, 500, 660, (188, 132, 72), 0.58)
    glow(512, 470, 330, (248, 210, 145), 0.48)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # desk grain
    for i in range(34):
        y = rng.randrange(0, S)
        x0 = rng.randrange(-100, S)
        ln = rng.randrange(180, 720)
        d.line([(x0, y), (x0 + ln, y + rng.randrange(-14, 14))], fill=(230, 190, 140, rng.randrange(8, 24)), width=rng.randrange(2, 6))

    # sheet shadow + tilted page
    page = Image.new("RGBA", (760, 880), (0, 0, 0, 0))
    pd = ImageDraw.Draw(page, "RGBA")
    pts = [(26, 34), (60, 12), (722, 15), (738, 46), (742, 842), (712, 868), (40, 865), (18, 836)]
    shadow = Image.new("RGBA", page.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).polygon([(x + 16, y + 22) for x, y in pts], fill=(0, 0, 0, 170))
    shadow = shadow.filter(ImageFilter.GaussianBlur(22))

    paper = Image.new("RGBA", page.size, (0, 0, 0, 0))
    pp = ImageDraw.Draw(paper, "RGBA")
    pp.polygon(pts, fill=(232, 211, 176, 255))
    # edge darkening
    for i in range(14):
        inset = i * 3
        col = (120 + i * 4, 88 + i * 3, 54 + i * 2, 14)
        pp.rectangle([18 + inset, 14 + inset, 742 - inset, 865 - inset], outline=col, width=3)
    # paper washes, stains, fibers
    for _ in range(18):
        x = rng.randrange(40, 700)
        y = rng.randrange(40, 830)
        r = rng.randrange(30, 110)
        pp.ellipse([x - r, y - r, x + r, y + r], fill=(120, 84, 46, rng.randrange(8, 22)))
    for _ in range(95):
        x = rng.randrange(30, 730)
        y = rng.randrange(30, 850)
        ln = rng.randrange(12, 46)
        ang = rng.uniform(-0.5, 0.5)
        pp.line([(x, y), (x + math.cos(ang) * ln, y + math.sin(ang) * ln)],
                fill=(255, 244, 214, rng.randrange(20, 70)), width=rng.randrange(1, 3))
    # faux script rows
    for row in range(15):
        y = 132 + row * 46
        x = 120 + rng.randrange(-12, 12)
        while x < 650:
            seg = rng.randrange(22, 76)
            if x + seg > 665:
                break
            pts2 = [(x, y), (x + seg * 0.4, y + rng.randrange(-3, 4)),
                    (x + seg * 0.7, y + rng.randrange(-3, 4)), (x + seg, y)]
            pp.line(pts2, fill=(66, 44, 27, rng.randrange(70, 120)), width=3)
            x += seg + rng.randrange(12, 24)
    # gutter holes
    pp.line([(96, 40), (96, 836)], fill=(60, 40, 24, 90), width=3)
    for hy in range(120, 800, 120):
        pp.ellipse([82, hy - 10, 102, hy + 10], fill=(34, 22, 14, 235))
        pp.ellipse([87, hy - 5, 97, hy + 5], fill=(10, 8, 6, 255))

    # central ink bloom: irregular layered blot with mint rim and eye-like spiral
    cx, cy = 418, 448
    def blob(radius, color, lobes=5, phase=0.0):
        poly = []
        for k in range(96):
            a = 2 * math.pi * k / 96
            r = radius * (1 + 0.09 * math.sin(a * lobes + phase) + 0.05 * math.sin(a * 11 - phase * 2))
            poly.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
        pp.polygon(poly, fill=color)

    blob(238, (12, 12, 20, 70), 4, 0.3)
    blob(204, (44, 72, 78, 160), 5, 0.9)
    blob(184, (13, 12, 17, 250), 5, 0.9)
    blob(128, (84, 196, 176, 135), 4, 2.0)
    blob(116, (11, 10, 15, 255), 4, 2.0)
    # spiral strokes
    for arm in range(3):
        pts3 = []
        for k in range(80):
            a = arm * 2.094 + k * 0.085
            r = 8 + k * 2.25
            pts3.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
        pp.line(pts3, fill=(116, 226, 206, 185), width=7)
    # droplets
    for _ in range(26):
        a = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(205, 330)
        rr = rng.uniform(4, 15)
        px, py = cx + math.cos(a) * dist, cy + math.sin(a) * dist
        pp.ellipse([px - rr, py - rr, px + rr, py + rr], fill=(13, 12, 18, rng.randrange(150, 230)))

    # wax seal bottom right
    sx, sy = 605, 745
    pp.ellipse([sx - 92, sy - 86, sx + 92, sy + 98], fill=(48, 10, 9, 230))
    pp.ellipse([sx - 82, sy - 82, sx + 82, sy + 82], fill=(142, 34, 27, 255))
    pp.ellipse([sx - 62, sy - 62, sx + 62, sy + 62], fill=(164, 46, 36, 255))
    pp.arc([sx - 66, sy - 66, sx + 66, sy + 66], 0, 360, fill=(248, 194, 132, 120), width=4)
    try:
        font = ImageFont.truetype(SERIF_BOLD, 76)
        bbox = pp.textbbox((0, 0), "I", font=font)
        pp.text((sx - (bbox[2] - bbox[0]) / 2 - bbox[0], sy - (bbox[3] - bbox[1]) / 2 - bbox[1] + 2),
                "I", font=font, fill=(242, 198, 128, 240))
    except Exception:
        pass

    page = Image.alpha_composite(shadow, paper)
    rotated = page.rotate(5.5, resample=Image.BICUBIC, expand=True, center=(page.width // 2, page.height // 2))
    px = (S - rotated.width) // 2 - 12
    py = (S - rotated.height) // 2 - 18
    img = Image.alpha_composite(img, rotated) if False else img
    img.paste(rotated, (px, py), rotated)

    # soft vignette
    vig = Image.new("L", (S, S), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-230, -230, S + 230, S + 230], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(110))
    black = Image.new("RGBA", (S, S), (5, 4, 3, 255))
    img = Image.composite(img, black, vig)
    img.convert("RGB").save(os.path.join(ASSETS, "icon.png"))
    img.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(ASSETS, "icon_512.png"))
    print("icon written")


SR = 22050


def save_wav(name, samples):
    samples = np.clip(samples, -1.0, 1.0)
    data = (samples * 32767.0).astype(np.int16)
    path = os.path.join(AUDIO, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wav", name, round(len(data) / SR, 2))


def env_ad(n, attack=0.02, decay=1.0, power=1.0):
    t = np.linspace(0, 1, n)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-t * decay) ** power
    return a * d


def noise(n, seed=1):
    return np.random.default_rng(seed).normal(0.0, 1.0, n)


def lowpass(sig, alpha=0.08):
    out = np.zeros_like(sig)
    acc = 0.0
    for i in range(len(sig)):
        acc += alpha * (sig[i] - acc)
        out[i] = acc
    return out


def make_audio():
    # Seamless 8-second low desk drone (all partials complete whole cycles).
    dur = 8.0
    n = int(SR * dur)
    t = np.arange(n) / SR
    drone = (0.16 * np.sin(2 * math.pi * 55.0 * t)
             + 0.07 * np.sin(2 * math.pi * 82.5 * t + 0.4)
             + 0.045 * np.sin(2 * math.pi * 110.0 * t + 1.1)
             + 0.025 * np.sin(2 * math.pi * 165.0 * t + 2.0))
    drone *= 0.82 + 0.18 * np.sin(2 * math.pi * 0.125 * t)
    drone += 0.02 * np.sin(2 * math.pi * 27.5 * t)
    save_wav("desk_drone.wav", drone)

    # lift: soft airy chime, 0.38s
    n = int(SR * 0.38)
    t = np.arange(n) / SR
    sig = 0.16 * np.sin(2 * math.pi * (620 * t + 260 * t * t)) * np.exp(-t * 9.0)
    sig += 0.06 * lowpass(noise(n, 11), 0.22) * np.exp(-t * 12.0)
    save_wav("lift.wav", sig)

    # step: paper fibre tick, 0.20s
    n = int(SR * 0.20)
    t = np.arange(n) / SR
    sig = 0.11 * np.sin(2 * math.pi * 185 * t) * np.exp(-t * 28.0)
    sig += 0.05 * lowpass(noise(n, 23), 0.35) * np.exp(-t * 20.0)
    save_wav("step.wav", sig)

    # slip: muted descending paper crumple, 0.34s
    n = int(SR * 0.34)
    t = np.arange(n) / SR
    sig = 0.15 * np.sin(2 * math.pi * (170 - 110 * t) * t) * np.exp(-t * 8.0)
    sig += 0.06 * lowpass(noise(n, 31), 0.28) * np.exp(-t * 9.0)
    save_wav("slip.wav", sig)

    # solve: warm low chime, 1.1s
    n = int(SR * 1.1)
    t = np.arange(n) / SR
    sig = (0.13 * np.sin(2 * math.pi * 196 * t)
           + 0.08 * np.sin(2 * math.pi * 293.66 * t + 0.5)
           + 0.04 * np.sin(2 * math.pi * 440 * t + 1.0)) * np.exp(-t * 3.6)
    sig += 0.05 * lowpass(noise(n, 41), 0.05) * np.exp(-t * 18.0)
    save_wav("solve.wav", sig)

    # turn: cloth/paper page sweep, 0.95s
    n = int(SR * 0.95)
    t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / 0.95, 0, 1)) ** 1.6
    sig = 0.15 * lowpass(noise(n, 53), 0.12) * env
    sig += 0.06 * lowpass(noise(n, 54), 0.45) * env * (0.5 + 0.5 * np.sin(2 * math.pi * 7 * t))
    sig += 0.10 * np.sin(2 * math.pi * 130 * t) * np.exp(-((t - 0.8) ** 2) / 0.004)
    save_wav("turn.wav", sig)

    # click: tiny dry tick, 0.09s
    n = int(SR * 0.09)
    t = np.arange(n) / SR
    sig = 0.13 * np.sin(2 * math.pi * 900 * t) * np.exp(-t * 95.0)
    sig += 0.05 * noise(n, 61) * np.exp(-t * 130.0)
    save_wav("click.wav", sig)

    # light: lamp lever + soft shimmer, 0.26s
    n = int(SR * 0.26)
    t = np.arange(n) / SR
    sig = 0.12 * np.sin(2 * math.pi * 1300 * t) * np.exp(-t * 50.0)
    sig += 0.08 * np.sin(2 * math.pi * 520 * t) * np.exp(-((t - 0.07) ** 2) / 0.0012)
    sig += 0.04 * np.sin(2 * math.pi * 780 * t) * np.exp(-((t - 0.11) ** 2) / 0.0015)
    save_wav("light.wav", sig)

    # seal: wax stamp thump + warm resonance, 0.72s
    n = int(SR * 0.72)
    t = np.arange(n) / SR
    sig = 0.22 * np.sin(2 * math.pi * 82 * t) * np.exp(-t * 24.0)
    sig += 0.08 * lowpass(noise(n, 71), 0.18) * np.exp(-t * 34.0)
    sig += 0.08 * np.sin(2 * math.pi * 246.94 * t) * np.exp(-t * 6.0)
    save_wav("seal.wav", sig)


if __name__ == "__main__":
    make_icon()
    make_audio()