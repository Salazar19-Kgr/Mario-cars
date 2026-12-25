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
    buf = [0.0] * int(21 * RATE)
    for n in range(14):  # una nota por letra de la marca
        tone(buf, 0.2 + n * 0.09, 0.3, 220 * 2 ** (n / 12), 0.25, 0.005)
    for f in (130.81, 196.0, 261.63, 329.63):
        tone(buf, 1.6, 1.9, f, 0.25)
    bass = (110.0, 146.83, 130.81, 98.0)
    melody = (440.0, 523.25, 659.25, 523.25)
    for d in range(4):  # entrada de cada piloto
        start = 3.6 + d * 2.2
        for i in range(8):
            tone(buf, start + i * 0.275, 0.25, bass[d], 0.4, 0.005)
        for i, f in enumerate(melody):
            tone(buf, start + 0.9 + i * 0.14, 0.3, f * bass[d] / 110.0, 0.18, 0.005)
    for i in range(3):
        tone(buf, 12.4 + i * 0.6, 0.3, 440, 0.6, 0.005)
    tone(buf, 14.2, 0.8, 880, 0.7, 0.005)
    for i in range(22):  # tema de carrera
        start = 14.2 + i * 0.28
        tone(buf, start, 0.24, bass[(i // 4) % 4], 0.45, 0.005)
        tone(buf, start + 0.14, 0.2, melody[i % 4] * bass[(i // 4) % 4] / 110.0, 0.18, 0.005)
    save_wav("intro.wav", buf)

def select():
    buf = [0.0] * int(0.14 * RATE)
    tone(buf, 0, 0.14, 880, 0.5, 0.005); tone(buf, 0.04, 0.1, 1318.5, 0.4, 0.005)
    save_wav("select.wav", buf)

def icon(size=512):
    raw = bytearray()
    for py in range(size):
        raw.append(0)
        for px in range(size):
            x, y = px / size, py / size
            c = (18, 31, 51)
            wave_y = y + 0.04 * math.sin(x * 9)
            if 0.16 < x < 0.86 and 0.24 < wave_y < 0.76:
                c = (232, 234, 234) if (int((x - 0.16) / 0.14) + int((wave_y - 0.24) / 0.13)) % 2 == 0 else (133, 36, 30)
            raw.extend(c)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    (ROOT / "textures" / "icon.png").write_bytes(png)

def engine():
    # Bucle de 0,5 s: todas las frecuencias completan ciclos enteros.
    buf = []
    for i in range(RATE // 2):
        t = i / RATE
        buf.append(sum(math.sin(2 * math.pi * f * t) / n for n, f in enumerate((70, 140, 210, 280, 350), 1)) * (0.8 + 0.2 * math.sin(2 * math.pi * 28 * t)))
    save_wav("engine.wav", buf)

if __name__ == "__main__":
    intro(); select(); engine(); icon()
    print("Recursos generados en", ROOT)
