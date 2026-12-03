"""Compose la musique de la vidéo promotionnelle : 32 secondes entraînantes, à nous (aucun droit).

120 battements par minute, 16 mesures (2 s chacune), accords Do - Sol - La mineur - Fa.
Intro (batterie légère et arpèges), puis basse et mélodie, montée, et un dernier accord.

Lancer depuis la racine du projet :  python assets/video/make_music.py
Produit : assets/video/music.wav (44 100 Hz, stéréo).
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
BPM = 120
BEAT = 60 / BPM
BAR = 4 * BEAT
BARS = 16
LENGTH = BARS * BAR + 2.0  # la fin résonne
OUT = Path(__file__).resolve().parent / "music.wav"
random.seed(3)

N = int(LENGTH * RATE)
left = [0.0] * N
right = [0.0] * N


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def osc(shape, phase):
    p = phase % 1.0
    if shape == "square":
        return 1.0 if p < 0.5 else -1.0
    if shape == "pulse":
        return 1.0 if p < 0.25 else -1.0
    if shape == "tri":
        return 4 * abs(p - 0.5) - 1
    if shape == "saw":
        return 2 * p - 1
    return math.sin(2 * math.pi * p)


def note(start, dur, pitch, vol, shape="square", pan=0.0, attack=0.005, release=0.08, vibrato=0.0):
    f = midi(pitch)
    i0 = int(start * RATE)
    n = int((dur + release) * RATE)
    lg, rg = vol * (1 - max(0, pan)), vol * (1 + min(0, pan))
    phase = 0.0
    for k in range(n):
        i = i0 + k
        if i >= N:
            break
        t = k / RATE
        env = min(1.0, t / attack) if t < dur else max(0.0, 1 - (t - dur) / release)
        env *= 1 - 0.35 * min(1.0, t / max(dur, 0.01))
        ff = f * (1 + vibrato * math.sin(2 * math.pi * 5.5 * t)) if vibrato else f
        phase += ff / RATE
        s = osc(shape, phase) * env
        left[i] += s * lg
        right[i] += s * rg


def kick(start, vol=0.9):
    i0 = int(start * RATE)
    phase = 0.0
    for k in range(int(0.35 * RATE)):
        i = i0 + k
        if i >= N:
            break
        t = k / RATE
        f = 50 + 110 * math.exp(-t * 28)
        phase += f / RATE
        s = math.sin(2 * math.pi * phase) * math.exp(-t * 9) * vol
        left[i] += s
        right[i] += s


def noise(start, dur, vol, tone=0.0, pan=0.0):
    """Caisse claire (tone > 0) ou charleston (bruit bref)."""
    i0 = int(start * RATE)
    last = 0.0
    for k in range(int(dur * RATE)):
        i = i0 + k
        if i >= N:
            break
        t = k / RATE
        r = random.uniform(-1, 1)
        hp = r - last  # bruit plus aigu
        last = r
        s = (hp if tone == 0 else r * 0.7 + math.sin(2 * math.pi * 190 * t) * tone) * math.exp(-t * (60 if tone == 0 else 18))
        left[i] += s * vol * (1 - max(0, pan))
        right[i] += s * vol * (1 + min(0, pan))


# Do, Sol, La mineur, Fa (notes MIDI)
CHORDS = [(60, 64, 67), (55, 59, 62), (57, 60, 64), (53, 57, 60)]
ROOTS = [36, 43, 45, 41]
# Mélodie : (temps dans la mesure, durée, note) pour un tour de 4 mesures
MELODY = [
    [(0, 1, 72), (1, 0.5, 74), (1.5, 0.5, 76), (2, 1.5, 79), (3.5, 0.5, 76)],
    [(0, 1, 74), (1, 1, 71), (2, 1, 74), (3, 1, 79)],
    [(0, 1.5, 76), (1.5, 0.5, 74), (2, 1, 72), (3, 1, 69)],
    [(0, 1, 72), (1, 0.5, 69), (1.5, 0.5, 72), (2, 2, 77)],
]

for bar in range(BARS):
    t0 = bar * BAR
    c = bar % 4
    full = bar >= 4
    build = bar in (12, 13)
    for beat in range(4):
        tb = t0 + beat * BEAT
        if bar >= 2 or beat == 0:
            kick(tb, 0.85 if full else 0.6)
        if full and beat in (1, 3):
            noise(tb, 0.25, 0.32, tone=0.35)
        for h in range(2):
            noise(tb + h * BEAT / 2, 0.05, 0.10 if full else 0.06, pan=0.3)
    if build:
        for k in range(8):
            noise(t0 + 2 * BEAT + k * BEAT / 4, 0.12, 0.12 + k * 0.025, tone=0.3)
    # arpège (doubles croches)
    for k in range(16):
        p = CHORDS[c][k % 3] + (12 if k % 6 >= 3 else 0)
        note(t0 + k * BEAT / 4, BEAT / 4 * 0.8, p, 0.055 if full else 0.07, "pulse", pan=-0.35, release=0.04)
    if bar >= 2:
        for k in range(8):
            note(t0 + k * BEAT / 2, BEAT / 2 * 0.8, ROOTS[c] + (12 if k % 2 else 0), 0.16, "tri", release=0.03)
    if full and not build:
        for at, dur, p in MELODY[c]:
            note(t0 + at * BEAT, dur * BEAT * 0.92, p, 0.085, "square", pan=0.2, vibrato=0.004)
            note(t0 + at * BEAT + 0.012, dur * BEAT * 0.92, p + 12, 0.025, "sine", pan=-0.2)
    if full:
        for p in CHORDS[c]:
            note(t0, BAR * 0.95, p - 12, 0.03, "saw", release=0.2)

# accord final
end = BARS * BAR
kick(end, 1.0)
noise(end, 0.6, 0.3, tone=0.4)
for p in (48, 60, 64, 67, 72, 76, 79):
    note(end, 1.2, p, 0.06, "square" if p > 70 else "tri", release=0.9)

peak = max(max(abs(x) for x in left), max(abs(x) for x in right))
gain = 0.89 / peak
with wave.open(str(OUT), "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(RATE)
    frames = bytearray()
    for a, b in zip(left, right):
        frames += struct.pack("<hh", int(math.tanh(a * gain * 1.1) * 32000), int(math.tanh(b * gain * 1.1) * 32000))
    w.writeframes(bytes(frames))
print(f"musique écrite : {OUT} ({LENGTH:.0f} s)")
