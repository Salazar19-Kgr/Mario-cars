#!/usr/bin/env python3
"""Genera el audio y el icono originales de KRYTON (solo biblioteca estándar)."""
import math, random, struct, wave, zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "game"
RATE = 22050

def save_wav(name, data):
    peak = max(1e-6, max(abs(v) for v in data))
    with wave.open(str(ROOT / "audio" / name), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(v / peak * 26000)) for v in data))

def tone(buf, start, length, freq, vol, attack=0.02):
    a = int(start * RATE)
    for i in range(int(length * RATE)):
        if a + i >= len(buf): break
        t = i / RATE
        env = min(1.0, t / attack) * (1 - t / length) ** 2
        w = math.sin(2*math.pi*freq*t) + 0.35*math.sin(4*math.pi*freq*t) + 0.15*math.sin(6*math.pi*freq*t)
        buf[a + i] += w * env * vol

def intro():
    buf = [0.0] * int(11 * RATE)
    tone(buf, 0.3, 4.0, 55, 0.6, 1.2)
    for n, f in enumerate((220, 277.18, 329.63, 440)):
        tone(buf, 1.0 + n * 0.22, 2.8, f, 0.3)
    random.seed(7); low = 0.0
    for i in range(int(0.9 * RATE)):
        k = i / (0.9 * RATE)
        low += (random.uniform(-1, 1) - low) * (0.02 + 0.4 * k)
        buf[int(4.5 * RATE) + i] += low * math.sin(math.pi * k) * 0.9
    for f in (293.66, 369.99, 440): tone(buf, 5.3, 2.4, f, 0.28)
    tone(buf, 7.8, 3.0, 73.42, 0.7, 0.01)
    for n, f in enumerate((329.63, 415.30, 493.88, 659.25, 830.61)):
        tone(buf, 7.8 + n * 0.12, 3.0 - n * 0.12, f, 0.26)
    save_wav("intro.wav", buf)

def select():
    buf = [0.0] * int(0.14 * RATE)
    tone(buf, 0, 0.14, 880, 0.5, 0.005); tone(buf, 0.04, 0.1, 1318.5, 0.4, 0.005)
    save_wav("select.wav", buf)

def icon(size=512):
    def inside(x, y, poly):
        hit = False
        for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
            if (y1 > y) != (y2 > y) and x < (x2-x1)*(y-y1)/(y2-y1) + x1: hit = not hit
        return hit
    hexa = lambda r: [(r*math.cos(-math.pi/2 + i*math.pi/3), r*math.sin(-math.pi/2 + i*math.pi/3)) for i in range(6)]
    outer, inner = hexa(118), hexa(104)
    shapes = [([(-42,-55),(-18,-55),(-18,55),(-42,55)], (235,248,255)),
              ([(-10,-6),(30,-55),(56,-55),(8,3)], (51,230,255)),
              ([(-10,6),(8,-3),(56,55),(30,55)], (168,89,255))]
    raw = bytearray()
    for py in range(size):
        raw.append(0)
        for px in range(size):
            x, y = (px - size/2) * 256/size, (py - size/2) * 256/size
            c = (6, 9, 24)
            if inside(x, y, outer) and not inside(x, y, inner): c = (51, 230, 255)
            for poly, color in shapes:
                if inside(x, y, poly): c = color
            raw.extend(c)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    (ROOT / "textures" / "icon.png").write_bytes(png)

if __name__ == "__main__":
    intro(); select(); icon()
    print("Recursos generados en", ROOT)
