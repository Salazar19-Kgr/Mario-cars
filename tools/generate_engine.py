#!/usr/bin/env python3
"""Sintetiza el motor V8 del juego: arranque, ralentí y marcha (bucles sin corte)."""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent / "game" / "audio"
rng = np.random.default_rng(7)
# Fuerza de cada cilindro: la desigualdad da el "borboteo" del V8.
CYL = np.array([1.0, 0.62, 0.86, 0.55, 0.95, 0.70, 0.78, 0.58])


def exhaust(seconds=0.12):
    """Respuesta del escape: resonancias amortiguadas."""
    t = np.arange(int(RATE * seconds)) / RATE
    modes = [(62, 30, 1.0), (118, 38, 0.8), (240, 60, 0.55), (470, 95, 0.32), (940, 190, 0.18), (2100, 420, 0.07)]
    return sum(g * np.exp(-d * t) * np.sin(2 * np.pi * f * t) for f, d, g in modes)


def pulses(times, gains, size, wrap):
    """Explosiones de cada cilindro: golpe corto más soplido de gases."""
    out = np.zeros(size)
    n = int(RATE * 0.006)
    shape = np.hanning(n * 2)[n:]
    for k, (at, gain) in enumerate(zip(times, gains)):
        burst = shape * (1.0 + 0.55 * rng.standard_normal(n))
        index = int(at * RATE) + np.arange(n)
        if wrap:
            index %= size
        keep = index < size
        np.add.at(out, index[keep], (burst * gain * CYL[k % 8])[keep])
    return out


def finish(sound, peak):
    # Quita todo lo que hay por debajo de 30 Hz (sin romper los bucles).
    spectrum = np.fft.rfft(sound)
    spectrum[np.fft.rfftfreq(len(sound), 1 / RATE) < 30] = 0
    sound = np.fft.irfft(spectrum, len(sound))
    sound = np.tanh(1.8 * sound / np.percentile(np.abs(sound), 99.5))
    return sound / np.max(np.abs(sound)) * peak


def loop(rpm, seconds, peak, hiss):
    size = int(RATE * seconds)
    # Ciclos completos de 8 explosiones, para que el bucle cierre exacto.
    count = max(8, round(rpm / 15 * seconds / 8) * 8)
    times = np.arange(count) * seconds / count
    times += rng.normal(0, 0.00035, count)
    gains = 1.0 + rng.normal(0, 0.07, count)
    raw = pulses(times % seconds, gains, size, True)
    body = np.fft.irfft(np.fft.rfft(raw) * np.fft.rfft(exhaust(), size), size)
    spectrum = np.fft.rfft(rng.standard_normal(size))
    f = np.fft.rfftfreq(size, 1 / RATE)
    air = np.fft.irfft(spectrum * np.exp(-((f - 1500) / 900) ** 2), size)
    return finish(body / body.std() + hiss * air / air.std(), peak)


def ignition():
    """Motor de arranque, encendido, acelerón y caída a ralentí."""
    seconds = 2.8
    size = int(RATE * seconds)
    t = np.arange(size) / RATE
    crank = np.clip((0.75 - t) / 0.06, 0, 1) * np.clip(t / 0.04, 0, 1)
    turning = 0.55 + 0.45 * np.sin(2 * np.pi * 9 * t) ** 2
    phase = 2 * np.pi * np.cumsum(190 + 25 * np.sin(2 * np.pi * 9 * t)) / RATE
    starter = crank * turning * (np.sin(phase) + 0.5 * np.sin(2.02 * phase) + 0.25 * np.sin(5.1 * phase))
    rpm = np.interp(t, [0, 0.7, 1.1, 1.45, 2.3, seconds], [500, 700, 3900, 3300, 1000, 900])
    fire = np.cumsum(rpm / 15) / RATE
    at = np.interp(np.arange(int(fire[-1])), fire, t)
    at = at[at > 0.68]
    raw = pulses(at, 1.0 + rng.normal(0, 0.1, len(at)), size, False)
    body = np.convolve(raw, exhaust())[:size]
    sound = 0.35 * starter + 1.0 * body / (body[int(RATE * 0.9):].std())
    fade = np.clip((seconds - t) / 0.35, 0, 1)
    return finish(sound, 0.85) * fade * np.clip(t / 0.02, 0, 1)


def save(name, sound):
    with wave.open(str(ROOT / name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((np.clip(sound, -1, 1) * 32767).astype("<i2").tobytes())


save("engine_start.wav", ignition())
save("engine_idle.wav", loop(900, 4.0, 0.7, 0.10))
save("engine_drive.wav", loop(3000, 3.0, 0.8, 0.28))
