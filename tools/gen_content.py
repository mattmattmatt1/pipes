#!/usr/bin/env python3
"""Generate baked levels, WAV sfx/music, and PNG icons for Pipes."""

from __future__ import annotations

import json
import math
import random
import struct
import wave
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
SFX = ROOT / "assets" / "sfx"
IMG = ROOT / "assets" / "images"
DATA.mkdir(parents=True, exist_ok=True)
SFX.mkdir(parents=True, exist_ok=True)
IMG.mkdir(parents=True, exist_ok=True)

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pipegen import ascii_level, generate_levels  # noqa: E402


def write_wav(path: Path, samples: list[float], sr: int = 44100) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames += struct.pack("<h", int(v * 32767))
        wf.writeframes(bytes(frames))


def env(i: int, n: int, attack: float = 0.01, release: float = 0.08) -> float:
    a = int(n * attack)
    r = int(n * release)
    if i < a and a > 0:
        return i / a
    if i > n - r and r > 0:
        return (n - i) / r
    return 1.0


def tone(freq: float, dur: float, sr: int = 44100, vol: float = 0.35, decay: float = 4.0) -> list[float]:
    n = int(sr * dur)
    out = []
    for i in range(n):
        t = i / sr
        s = math.sin(2 * math.pi * freq * t)
        s += 0.22 * math.sin(2 * math.pi * freq * 2 * t)
        s *= math.exp(-t * decay) * env(i, n) * vol
        out.append(s)
    return out


def mix(tracks: list[list[float]]) -> list[float]:
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    peak = max(1e-6, max(abs(v) for v in out))
    if peak > 0.95:
        out = [v * 0.95 / peak for v in out]
    return out


def noise(n: int, rng: random.Random) -> list[float]:
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def lowpass(samples: list[float], coef: float) -> list[float]:
    out = []
    acc = 0.0
    for s in samples:
        acc = acc * (1.0 - coef) + s * coef
        out.append(acc)
    return out


def generate_audio() -> None:
    rng = random.Random(7)
    sr = 44100

    # Metal tick: noise burst + high ping
    n = int(sr * 0.07)
    click = [noise(1, rng)[0] * math.exp(-i / sr * 70) * 0.55 for i in range(n)]
    ping = tone(1960, 0.06, vol=0.22, decay=32)
    write_wav(SFX / "rotate.wav", mix([click, ping, tone(980, 0.04, vol=0.1, decay=40)]))

    n = int(sr * 0.045)
    tap_n = [noise(1, rng)[0] * math.exp(-i / sr * 90) * 0.28 for i in range(n)]
    write_wav(SFX / "tap.wav", mix([tap_n, tone(1400, 0.035, vol=0.12, decay=50)]))

    # Water: filtered noise + rising tone
    n = int(sr * 0.42)
    whoosh = lowpass([rng.uniform(-1, 1) * math.exp(-i / sr * 4.2) for i in range(n)], 0.18)
    whoosh = [s * 0.55 for s in whoosh]
    sweep = []
    for i in range(n):
        t = i / sr
        f = 280 + 420 * t
        sweep.append(math.sin(2 * math.pi * f * t) * math.exp(-t * 3.2) * 0.16)
    write_wav(SFX / "fill.wav", mix([whoosh, sweep, tone(180, 0.4, vol=0.1, decay=4)]))

    win: list[float] = []
    t = 0.0
    for f in (523.25, 659.25, 783.99, 1046.50, 1318.51):
        chunk = mix([tone(f, 0.22, vol=0.22, decay=4.5), tone(f * 0.5, 0.22, vol=0.08, decay=5)])
        start = int(t * sr)
        if len(win) < start + len(chunk):
            win.extend([0.0] * (start + len(chunk) - len(win)))
        for i, v in enumerate(chunk):
            win[start + i] += v
        t += 0.07
    write_wav(SFX / "win.wav", win)
    write_wav(SFX / "hint.wav", mix([tone(784, 0.14, vol=0.18, decay=10), tone(1175, 0.16, vol=0.12, decay=8)]))
    write_wav(SFX / "star.wav", mix([tone(1318.5, 0.12, vol=0.2, decay=12), tone(1975.5, 0.1, vol=0.1, decay=16)]))

    dur = 16.0
    n = int(sr * dur)
    music = []
    freqs = [110.0, 164.81, 196.0, 261.63, 329.63]
    amps = [0.09, 0.055, 0.04, 0.03, 0.018]
    for i in range(n):
        t = i / sr
        s = 0.0
        for k, f in enumerate(freqs):
            s += math.sin(2 * math.pi * f * t + 0.2 * k) * amps[k]
            s += 0.015 * math.sin(2 * math.pi * f * 2 * t)
        pulse = 0.72 + 0.28 * math.sin(2 * math.pi * t / 4.0)
        fade = min(1.0, i / (sr * 0.6), (n - i) / (sr * 0.6))
        music.append(s * pulse * fade * 0.7)
    write_wav(SFX / "music.wav", music)


def convert_images() -> None:
    try:
        from PIL import Image
    except ImportError:
        print("PIL missing, skip image convert")
        return
    session = Path(
        "/home/matt/.grok/sessions/%2Fhome%2Fmatt%2FDocuments%2Fpipes/"
        "01a012f2-01b0-7440-9a71-fec359415327/images"
    )
    icon_src = session / "1.jpg"
    bg_src = session / "2.jpg"
    if icon_src.exists():
        im = Image.open(icon_src).convert("RGBA")
        im.resize((512, 512), Image.Resampling.LANCZOS).save(IMG / "icon.png")
        im.resize((192, 192), Image.Resampling.LANCZOS).save(IMG / "icon_192.png")
        im.save(ROOT / "icon.png")
    if bg_src.exists():
        Image.open(bg_src).convert("RGB").save(IMG / "bg.jpg", quality=88)


def main() -> None:
    levels_only = "--levels" in sys.argv
    levels = generate_levels(60)
    slim = []
    for lv in levels:
        slim.append(
            {
                "id": lv["id"],
                "w": lv["w"],
                "h": lv["h"],
                "source": lv["source"],
                "sink": lv["sink"],
                "cells": lv["cells"],
                "par": lv["par"],
            }
        )
    (DATA / "levels.json").write_text(json.dumps(slim, separators=(",", ":")))
    print(f"wrote {len(levels)} levels")
    for i, lv in enumerate(levels):
        if i < 8 or i in (15, 27, 41, 59):
            print(
                f"  {lv['id']:2d}: {lv['w']}x{lv['h']} path={lv['path_len']} "
                f"sep={lv['sep']} kisses={lv['kisses']} sols={lv['solutions']} "
                f"short={lv['shortest']} par={lv['par']}"
            )
            if i < 4:
                print(ascii_level(lv))
    if levels_only:
        return
    generate_audio()
    print("wrote audio")
    convert_images()
    print("wrote images")


if __name__ == "__main__":
    main()
