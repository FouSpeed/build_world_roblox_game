"""Fabrique les bruitages simples du jeu (fichiers .wav), sans rien télécharger.

Lancer :  python assets/sounds/make_sounds.py
Les fichiers sont écrits à côté de ce script. On les envoie ensuite sur Roblox
(Studio : Affichage > Gestionnaire de ressources > Importer) puis on note leur
numéro dans src/client/Audio.luau.
"""

import math
import os
import random
import struct
import wave

RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
random.seed(7)  # mêmes sons à chaque fois


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def tone(freq, seconds, shape="sine", decay=8.0, attack=0.005, sweep_to=None):
    """Un son qui s'éteint doucement ; `sweep_to` fait glisser la hauteur."""
    n = int(RATE * seconds)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = freq if sweep_to is None else freq + (sweep_to - freq) * (i / n)
        phase += 2 * math.pi * f / RATE
        if shape == "sine":
            v = math.sin(phase)
        elif shape == "triangle":
            v = 2 / math.pi * math.asin(math.sin(phase))
        else:  # « square » adouci : moins agressif qu'un vrai carré
            v = math.tanh(3 * math.sin(phase)) * 0.7
        env = min(1.0, t / attack) * math.exp(-decay * t)
        out.append(v * env)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for track in tracks:
        for i, v in enumerate(track):
            out[i] += v
    return out


def then(*parts):
    out = []
    for part in parts:
        out += part
    return out


def offset(track, seconds):
    return silence(seconds) + track


def save(name, samples, peak=0.7):
    top = max(abs(v) for v in samples) or 1.0
    # Fin en fondu (pas de « clic ») puis normalisation.
    fade = int(RATE * 0.01)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    data = b"".join(struct.pack("<h", int(v / top * peak * 32767)) for v in samples)
    with wave.open(os.path.join(HERE, f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)
    print(f"{name}.wav  {len(samples) / RATE:.2f} s")


# Achat : « ka-ching » de pièce, deux notes claires.
save("buy", mix(
    tone(988, 0.12, "square", decay=18),
    offset(tone(1319, 0.35, "square", decay=9), 0.07),
    offset(tone(2638, 0.3, "sine", decay=12), 0.07),
))

# Amélioration : petit arpège qui monte (do mi sol do).
notes = [523, 659, 784, 1047]
save("upgrade", mix(*[
    offset(tone(f, 0.45 if k == 3 else 0.2, "triangle", decay=6 if k == 3 else 14), k * 0.07)
    for k, f in enumerate(notes)
]))

# Animal au travail : « bloup » qui monte.
save("equip", mix(
    tone(380, 0.16, "sine", decay=14, sweep_to=900),
    offset(tone(1200, 0.12, "sine", decay=25), 0.08),
))

# Fusion : scintillement magique qui monte, avec des étincelles.
shimmer = []
n = int(RATE * 1.0)
for i in range(n):
    t = i / RATE
    f = 500 + 900 * t
    v = sum(math.sin(2 * math.pi * f * h * t) / h for h in (1, 2, 3))
    v *= 0.5 + 0.5 * math.sin(2 * math.pi * 14 * t)  # trémolo
    shimmer.append(v * min(1.0, t / 0.15) * math.exp(-2.5 * t) * 0.5)
sparks = [offset(tone(random.choice([1568, 2093, 2349, 2637, 3136]), 0.2, "sine", decay=20), 0.1 + k * 0.08)
          for k in range(10)]
save("fuse", mix(shimmer, *sparks))

# Voyage : souffle (bruit filtré) qui monte puis retombe, et un ton qui grimpe.
whoosh = []
low = 0.0
n = int(RATE * 0.8)
for i in range(n):
    x = i / n
    cut = 0.02 + 0.25 * math.sin(math.pi * x)  # filtre qui s'ouvre puis se ferme
    low += cut * (random.uniform(-1, 1) - low)
    whoosh.append(low * math.sin(math.pi * x) ** 1.5 * 3)
save("teleport", mix(whoosh, tone(300, 0.8, "sine", decay=2, attack=0.2, sweep_to=1200)), peak=0.6)

# Refus : « boup boup » qui descend, doux.
save("error", then(
    tone(330, 0.11, "triangle", decay=10),
    silence(0.03),
    tone(247, 0.2, "triangle", decay=9),
), peak=0.55)

# Feuille ramassée : tout petit « tic ».
save("collect", tone(1500, 0.07, "sine", decay=45, attack=0.002, sweep_to=1900), peak=0.5)

# Graine qui tombe : trois notes scintillantes qui descendent.
save("seedDrop", mix(*[
    offset(tone(f, 0.25, "sine", decay=14), k * 0.06)
    for k, f in enumerate([2093, 1760, 1568])
]))
