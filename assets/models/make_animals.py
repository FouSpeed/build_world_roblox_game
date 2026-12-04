# Les 12 animaux (un par rôle et par rareté), modélisés par Blender, sans texture : le jeu donne
# les couleurs (voir src/client/World/AnimalMeshes.luau). Mêmes proportions que les blocs
# (AnimalModels.luau) : pieds au sol, tête vers -Z, environ 3 studs de haut à l'échelle 1.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_animals.py
# Produit, à côté de ce script : animals.glb (envoyé sur Roblox) et animals_preview.png.
#
# Chaque animal porte sur le dos ce qu'il sait faire : un panier de fruits (ramasseurs) ou un
# bloc de terre (poseurs). L'anneau de rareté et les étoiles restent faits par le jeu.
#
# Rôles : Body et Accent (couleurs de l'espèce, AnimalConfig), Shade (Body plus sombre), Glow
# (Accent lumineux), Light (clair), Dark, EyeWhite, Nose (rose), Beak (bec et serres), Flame,
# Claw, Tooth, et l'accessoire : Wood, Fruit, Earth, Grass.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from blender_kit import Group, ball, box, compass, export, fix_normals, flat, here, preview, report, reset, ring, rod  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


# Couleurs fixes (le jeu met les mêmes) ; Body, Accent, Shade et Glow viennent de l'espèce.
FIXED = {
    "Dark": c(25, 20, 30),
    "EyeWhite": c(255, 255, 255),
    "Light": c(240, 235, 225),
    "Nose": c(255, 150, 170),
    "Beak": c(255, 180, 40),
    "Flame": c(255, 150, 40),
    "Claw": c(240, 230, 215),
    "Tooth": c(255, 255, 250),
    "Wood": c(166, 112, 62),
    "Fruit": c(255, 176, 46),
    "Earth": c(140, 94, 56),
    "Grass": c(110, 220, 90),
}


class Kit:
    """Un animal : ses pièces rangées par rôle, réunies en un groupe à la fin."""

    def __init__(self, name, body, accent, light=None):
        self.name = name
        b, a = c(*body), c(*accent)
        self.colors = dict(FIXED)
        self.colors.update(Body=b, Accent=a, Glow=a, Shade=tuple(x * 0.65 for x in b))
        if light:
            self.colors["Light"] = c(*light)
        self.parts = {}

    def put(self, role, *objs):
        self.parts.setdefault(role, []).extend(flat(objs))

    def done(self):
        g = Group(self.name)
        for role, objs in self.parts.items():
            g.add(role, objs, self.colors[role])


def side(make):
    """make(signe) pour la droite (+1) et la gauche (-1)."""
    return [make(1), make(-1)]


def eyes(k, x, y, z, d=0.3):
    k.put("EyeWhite", side(lambda s: ball(d, (s * x, y, z), seg=12, rings=6)))
    k.put("Dark", side(lambda s: ball(d * 0.6, (s * x * 1.02, y + d * 0.06, z - d * 0.3), seg=10, rings=5)))


def leg(k, role, x, z, top, d, foot=None):
    """Une paire de pattes en x et -x, du corps (top) au sol, avec un pied arrondi."""
    k.put(role, side(lambda s: rod((s * x, top, z), (s * x, d * 0.4, z), d, d * 0.9, verts=10)))
    k.put(foot or role, side(lambda s: ball(d * 1.15, (s * x, d * 0.4, z - 0.05), scl=(1, 0.7, 1.25), seg=10, rings=5)))


def chain(k, role, points):
    """Des boules (x, y, z, diamètre) à la suite : queues touffues."""
    k.put(role, [ball(d, (x, y, z), seg=12, rings=6) for x, y, z, d in points])


def wing(k, role, x, y, z, lengths, base, spread, width=0.6, thick=0.12):
    """Deux ailes en éventail : une plume par longueur, de plus en plus levée et reculée."""
    out = []
    for s in (1, -1):
        for i, length in enumerate(lengths):
            a = base + i * spread
            center = (s * (x + math.cos(a) * length / 2), y + math.sin(a) * length / 2, z + i * 0.14)
            out.append(box((length, thick, width), center, rot=(0, 0, s * a), round_=0.05))
    k.put(role, out)


def basket(k, x, y, z):
    """Le panier des ramasseurs, posé à la hauteur y, avec deux fruits et une anse."""
    k.put("Wood", box((1.1, 0.5, 0.85), (x, y + 0.25, z), round_=0.1), ring(0.9, 0.09, (x, y + 0.5, z), axis="z", seg=20, mseg=5))
    k.put("Fruit", ball(0.46, (x + 0.2, y + 0.58, z + 0.1)), ball(0.4, (x - 0.22, y + 0.54, z - 0.12)))


def dirt(k, x, y, z):
    """Le bloc de terre des poseurs, posé à la hauteur y, son herbe dessus."""
    k.put("Earth", box((0.85, 0.7, 0.85), (x, y + 0.35, z), round_=0.08))
    k.put("Grass", box((0.95, 0.22, 0.95), (x, y + 0.78, z), round_=0.08))


# --- Ramasseurs ------------------------------------------------------------------------------


def hamster():
    k = Kit("collector_common", (235, 180, 110), (255, 240, 220))
    k.put("Body", ball(2.3, (0, 1.12, 0.2), scl=(1, 0.95, 1.1)), ball(1.6, (0, 1.95, -0.6)))
    k.put("Body", side(lambda s: ball(0.6, (s * 0.5, 2.6, -0.6), scl=(1, 1, 0.55))))
    k.put("Accent", ball(1.7, (0, 0.95, -0.5), scl=(1, 0.95, 0.6)), ball(0.55, (0, 1.8, -1.3)), ball(0.35, (0, 0.7, 1.4)))
    k.put("Accent", side(lambda s: ball(0.75, (s * 0.5, 1.68, -1.1))))
    k.put("Nose", ball(0.2, (0, 1.92, -1.55)))
    k.put("Nose", side(lambda s: ball(0.36, (s * 0.5, 2.6, -0.75), scl=(1, 1, 0.4))))
    k.put("Nose", side(lambda s: ball(0.5, (s * 0.55, 0.12, -0.85), scl=(1, 0.5, 1.3))))
    k.put("Nose", side(lambda s: ball(0.5, (s * 0.7, 0.12, 0.85), scl=(1, 0.5, 1.3))))
    k.put("Nose", side(lambda s: ball(0.35, (s * 0.45, 1.1, -1.05))))
    eyes(k, 0.33, 2.12, -1.25, 0.32)
    basket(k, 0, 2.0, 0.7)
    k.done()


def squirrel():
    k = Kit("collector_rare", (205, 100, 45), (245, 205, 150))
    k.put("Body", ball(1.7, (0, 1.1, 0.15), scl=(1, 1.15, 1.15)), ball(1.4, (0, 2.1, -0.55)))
    k.put("Body", side(lambda s: rod((s * 0.35, 2.6, -0.5), (s * 0.5, 3.25, -0.45), 0.42, 0.04, verts=10)))
    k.put("Body", side(lambda s: ball(0.55, (s * 0.5, 0.15, -0.35), scl=(1, 0.55, 1.6))))
    chain(k, "Body", [(0, 0.55, 1.05, 0.8), (0, 1.0, 1.55, 1.0), (0, 1.7, 1.85, 1.15), (0, 2.45, 1.8, 1.15), (0, 3.0, 1.45, 1.0)])
    k.put("Accent", ball(1.15, (0, 1.05, -0.4), scl=(1, 1.25, 0.6)), ball(0.6, (0, 1.92, -1.15)), ball(0.7, (0, 3.25, 1.0)))
    k.put("Accent", side(lambda s: ball(0.32, (s * 0.38, 1.4, -0.95))))
    k.put("Dark", ball(0.18, (0, 2.02, -1.43)))
    eyes(k, 0.3, 2.27, -1.1)
    basket(k, 0, 1.95, 0.45)
    k.done()


def raccoon():
    k = Kit("collector_epic", (125, 125, 140), (45, 40, 55))
    k.put("Body", ball(2.0, (0, 1.25, 0.25), scl=(1, 0.8, 1.25)), ball(1.5, (0, 1.95, -1.0), scl=(1.1, 0.95, 1)))
    k.put("Body", side(lambda s: ball(0.55, (s * 0.55, 2.6, -0.9), scl=(1, 1, 0.5))))
    leg(k, "Accent", 0.55, -0.45, 0.9, 0.42)
    leg(k, "Accent", 0.55, 0.95, 0.9, 0.42)
    k.put("Light", ball(0.7, (0, 1.72, -1.6), scl=(1, 0.8, 1.2)))
    k.put("Light", side(lambda s: ball(0.32, (s * 0.55, 2.6, -1.03), scl=(1, 1, 0.4))))
    k.put("Accent", side(lambda s: ball(0.75, (s * 0.33, 2.05, -1.62), scl=(1.1, 0.6, 0.5))))
    k.put("Dark", ball(0.22, (0, 1.82, -2.03)))
    eyes(k, 0.33, 2.07, -1.78, 0.28)
    # La queue à anneaux : gris et sombre en alternance.
    for i, d in enumerate((0.8, 0.85, 0.85, 0.8, 0.7)):
        t = i / 4
        k.put("Body" if i % 2 == 0 else "Accent", ball(d, (0, 1.3 + 0.8 * t, 1.45 + 0.9 * t)))
    basket(k, 0, 1.95, 0.45)
    k.done()


def fox():
    k = Kit("collector_legendary", (255, 135, 35), (255, 255, 255))
    k.put("Body", ball(1.8, (0, 1.3, 0.2), scl=(0.9, 0.8, 1.3)), ball(1.35, (0, 2.1, -1.0)))
    k.put("Body", side(lambda s: rod((s * 0.33, 2.55, -0.95), (s * 0.5, 3.35, -0.95), 0.6, 0.04, verts=10)))
    chain(k, "Body", [(0, 1.45, 1.25, 0.85), (0, 1.3, 1.85, 1.05), (0, 1.55, 2.4, 0.95)])
    leg(k, "Dark", 0.42, -0.4, 1.0, 0.32)
    leg(k, "Dark", 0.42, 0.9, 1.0, 0.32)
    k.put("Accent", ball(1.0, (0, 1.35, -0.75), scl=(0.95, 1.05, 0.65)), ball(0.7, (0, 1.95, 2.75)))
    k.put("Accent", side(lambda s: ball(0.6, (s * 0.33, 1.92, -1.4))))
    k.put("Accent", rod((0, 1.95, -1.45), (0, 1.88, -2.15), 0.6, 0.2, verts=12))
    k.put("Dark", ball(0.22, (0, 1.9, -2.17)))
    eyes(k, 0.3, 2.27, -1.52, 0.28)
    basket(k, 0, 1.95, 0.4)
    k.done()


def griffin():
    k = Kit("collector_mythic", (225, 170, 70), (255, 250, 230))
    k.put("Body", ball(1.9, (0, 1.45, 0.3), scl=(0.95, 0.8, 1.3)), rod((0, 1.4, 1.4), (0, 1.0, 2.4), 0.25, 0.18))
    leg(k, "Body", 0.5, 1.0, 1.1, 0.45)
    leg(k, "Beak", 0.45, -0.45, 1.2, 0.3)
    k.put("Shade", ball(0.5, (0, 0.95, 2.5)))
    k.put("Accent", ball(1.25, (0, 1.75, -0.6), scl=(1, 1.1, 0.8)), ball(1.3, (0, 2.45, -0.95)))
    k.put("Accent", side(lambda s: rod((s * 0.3, 2.9, -0.85), (s * 0.45, 3.45, -0.55), 0.32, 0.03)))
    wing(k, "Accent", 0.7, 2.0, 0.1, [1.8, 1.6, 1.4, 1.15, 0.9], 0.4, 0.16)
    k.put("Beak", rod((0, 2.42, -1.45), (0, 2.12, -2.0), 0.5, 0.06, verts=12))
    eyes(k, 0.3, 2.6, -1.45, 0.28)
    basket(k, 0, 2.1, 0.55)
    k.done()


def phoenix():
    k = Kit("collector_celestial", (255, 90, 60), (255, 225, 80))
    k.put("Body", ball(1.7, (0, 1.65, 0.15), scl=(0.9, 1.05, 1.1)), ball(1.2, (0, 2.75, -0.45)))
    k.put("Beak", side(lambda s: rod((s * 0.3, 0.9, 0.1), (s * 0.3, 0.08, 0.0), 0.18, 0.14, verts=8)))
    k.put("Beak", side(lambda s: box((0.35, 0.12, 0.6), (s * 0.3, 0.06, -0.2), round_=0.04)))
    k.put("Beak", rod((0, 2.7, -0.95), (0, 2.55, -1.45), 0.42, 0.05, verts=12))
    k.put("Accent", ball(1.1, (0, 1.5, -0.38), scl=(1, 1.25, 0.7)))
    wing(k, "Accent", 0.65, 2.1, -0.05, [1.7, 1.5, 1.3, 1.05, 0.8], 0.5, 0.18)
    flames = [
        rod((0, 3.2, -0.45), (0, 3.95, -0.15), 0.36, 0.03, verts=8),
        rod((0, 1.4, 0.95), (0, 1.0, 2.6), 0.38, 0.04, verts=8),
    ]
    flames += side(lambda s: rod((s * 0.2, 3.15, -0.35), (s * 0.4, 3.7, 0.05), 0.3, 0.03, verts=8))
    flames += side(lambda s: rod((s * 0.15, 1.4, 0.95), (s * 0.55, 1.15, 2.45), 0.36, 0.04, verts=8))
    k.put("Flame", flames)
    k.put("Accent", side(lambda s: rod((s * 0.1, 1.3, 0.9), (s * 0.28, 0.85, 2.2), 0.3, 0.03, verts=8)))
    eyes(k, 0.27, 2.9, -0.9, 0.26)
    basket(k, 0, 2.35, 0.55)
    k.done()


# --- Poseurs ---------------------------------------------------------------------------------


def ant():
    k = Kit("placer_common", (165, 60, 50), (60, 30, 30))
    k.put("Body", ball(1.6, (0, 1.15, 0.95), scl=(0.9, 0.85, 1.15)), ball(0.95, (0, 1.1, -0.05), scl=(0.8, 0.8, 1.15)))
    k.put("Body", ball(1.3, (0, 1.55, -0.95)))
    legs = side(lambda s: rod((s * 0.25, 1.2, -1.4), (s * 0.08, 1.1, -1.8), 0.18, 0.05, verts=8))
    for zk in (-0.35, 0.0, 0.3):
        knee = lambda s, zk=zk: (s * 0.95, 1.4, zk * 1.6)  # noqa: E731
        legs += side(lambda s, zk=zk: rod((s * 0.25, 1.05, zk), knee(s), 0.14, verts=8))
        legs += side(lambda s, zk=zk: rod(knee(s), (s * 1.3, 0.05, zk * 2.2), 0.13, 0.1, verts=8))
        legs += side(lambda s: ball(0.18, knee(s), seg=8, rings=4))
    legs += side(lambda s: rod((s * 0.2, 2.1, -1.15), (s * 0.4, 2.65, -1.35), 0.1, verts=8))
    legs += side(lambda s: rod((s * 0.4, 2.65, -1.35), (s * 0.65, 2.9, -1.75), 0.1, verts=8))
    legs += side(lambda s: ball(0.22, (s * 0.65, 2.9, -1.75), seg=8, rings=4))
    k.put("Accent", legs)
    eyes(k, 0.35, 1.7, -1.42, 0.36)
    dirt(k, 0, 1.75, 0.85)
    k.done()


def beaver():
    k = Kit("placer_rare", (150, 100, 65), (80, 55, 40), light=(215, 175, 135))
    k.put("Body", ball(2.1, (0, 1.15, 0.25), scl=(0.95, 0.9, 1.2)), ball(1.45, (0, 1.85, -0.8)))
    k.put("Light", ball(1.4, (0, 1.0, -0.45), scl=(1, 1.05, 0.6)))
    k.put("Light", side(lambda s: ball(0.55, (s * 0.2, 1.62, -1.42))))
    k.put("Dark", ball(0.28, (0, 1.85, -1.6), scl=(1.2, 0.8, 1)))
    k.put("Tooth", box((0.32, 0.32, 0.1), (0, 1.25, -1.6), round_=0.03))
    k.put("Accent", side(lambda s: ball(0.38, (s * 0.55, 2.42, -0.62), scl=(1, 1, 0.6))))
    k.put("Accent", box((1.0, 0.18, 1.55), (0, 0.4, 1.95), rot=(0.25, 0, 0), round_=0.08))
    k.put("Accent", side(lambda s: ball(0.55, (s * 0.55, 0.13, -0.6), scl=(1, 0.5, 1.4))))
    k.put("Accent", side(lambda s: ball(0.55, (s * 0.62, 0.13, 0.95), scl=(1, 0.5, 1.4))))
    k.put("Accent", side(lambda s: ball(0.32, (s * 0.42, 1.05, -1.05))))
    eyes(k, 0.33, 2.1, -1.34, 0.28)
    dirt(k, 0, 2.02, 0.45)
    k.done()


def mole():
    k = Kit("placer_epic", (95, 75, 95), (255, 160, 175))
    k.put("Body", ball(2.2, (0, 1.1, 0.25), scl=(0.95, 0.92, 1.2)), rod((0, 1.15, -0.85), (0, 0.95, -1.65), 1.0, 0.4, verts=16))
    nose = [ball(0.42, (0, 0.94, -1.72))]
    for i in range(6):
        a = i * math.pi / 3
        nose.append(ball(0.13, (math.cos(a) * 0.23, 0.94 + math.sin(a) * 0.23, -1.82), seg=8, rings=4))
    k.put("Accent", nose)
    k.put("Dark", side(lambda s: ball(0.16, (s * 0.38, 1.5, -0.88), seg=8, rings=4)))
    k.put("Accent", side(lambda s: ball(0.85, (s * 0.95, 0.45, -0.75), scl=(1, 0.35, 1.1))))
    k.put("Accent", side(lambda s: ball(0.5, (s * 0.65, 0.12, 1.0), scl=(1, 0.5, 1.4))))
    k.put("Accent", rod((0, 0.9, 1.5), (0, 0.95, 1.95), 0.2, 0.08, verts=8))
    claws = []
    for i in range(3):
        claws += side(lambda s, i=i: rod((s * (0.8 + i * 0.14), 0.42, -1.15), (s * (0.8 + i * 0.14), 0.38, -1.4), 0.12, 0.02, verts=6))
    k.put("Claw", claws)
    dirt(k, 0, 2.05, 0.4)
    k.done()


def bear():
    k = Kit("placer_legendary", (120, 80, 50), (230, 200, 160))
    k.put("Body", ball(2.1, (0, 1.4, 0.25), scl=(1, 0.88, 1.15)), ball(1.5, (0, 2.2, -0.85)), ball(0.4, (0, 1.6, 1.45)))
    k.put("Body", side(lambda s: ball(0.6, (s * 0.55, 2.9, -0.75), scl=(1, 1, 0.55))))
    leg(k, "Body", 0.55, -0.4, 1.1, 0.55)
    leg(k, "Body", 0.55, 0.9, 1.1, 0.55)
    k.put("Accent", ball(1.3, (0, 1.3, -0.5), scl=(1, 1.05, 0.6)), ball(0.8, (0, 2.0, -1.45), scl=(1, 0.8, 1)))
    k.put("Accent", side(lambda s: ball(0.35, (s * 0.55, 2.9, -0.9), scl=(1, 1, 0.4))))
    k.put("Dark", ball(0.32, (0, 2.15, -1.82), scl=(1.1, 0.7, 0.8)))
    eyes(k, 0.3, 2.42, -1.45, 0.24)
    dirt(k, 0, 2.25, 0.45)
    k.done()


def golem():
    k = Kit("placer_mythic", (150, 155, 170), (255, 90, 110))
    k.put("Shade", side(lambda s: box((0.65, 0.95, 0.7), (s * 0.5, 0.48, 0.2), round_=0.12)))
    k.put("Shade", box((2.0, 0.3, 1.5), (0, 1.0, 0.15), round_=0.1), box((1.2, 0.2, 0.3), (0, 3.0, -0.9), round_=0.05))
    k.put("Shade", side(lambda s: box((0.75, 0.7, 0.75), (s * 1.35, 0.75, -0.1), round_=0.15)))
    k.put("Shade", side(lambda s: ball(0.8, (s * 1.15, 2.2, 0.0))))
    k.put("Body", box((1.9, 1.4, 1.4), (0, 1.6, 0.15), round_=0.18), box((1.1, 0.85, 1.0), (0, 2.7, -0.45), round_=0.15))
    k.put("Body", side(lambda s: box((0.55, 1.2, 0.6), (s * 1.25, 1.55, -0.05), rot=(0, 0, s * 0.12), round_=0.12)))
    glow = side(lambda s: box((0.26, 0.14, 0.08), (s * 0.25, 2.8, -0.97), round_=0.03))
    glow.append(ball(0.4, (0, 1.75, -0.57), scl=(1, 1, 0.5), seg=6, rings=4))
    glow += side(lambda s: rod((s * 1.15, 2.4, 0.05), (s * 1.35, 3.05, 0.2), 0.35, 0.03, verts=6))
    k.put("Glow", glow)
    dirt(k, 0, 2.3, 0.5)
    k.done()


def titan():
    k = Kit("placer_celestial", (60, 80, 150), (110, 245, 235))
    k.put("Body", ball(2.3, (0, 1.6, 0.3), scl=(1, 0.82, 1.2)), ball(1.4, (0, 1.95, -1.15), scl=(1, 0.9, 1.15)))
    k.put("Body", rod((0, 1.7, 1.6), (0, 1.2, 2.2), 0.3, 0.1, verts=8))
    k.put("Body", side(lambda s: rod((s * 0.5, 2.35, -0.9), (s * 0.85, 2.7, -0.8), 0.3, 0.04, verts=8)))
    leg(k, "Body", 0.6, -0.5, 1.2, 0.6, foot="Shade")
    leg(k, "Body", 0.6, 1.05, 1.2, 0.6, foot="Shade")
    glow = [
        rod((0, 2.15, -1.75), (0, 3.05, -2.15), 0.5, 0.04, verts=12),
        rod((0, 2.45, -1.35), (0, 2.85, -1.45), 0.3, 0.03, verts=8),
    ]
    for x, y, z in ((1.1, 1.7, 0.0), (1.02, 1.3, 0.7), (0.9, 2.0, 0.9)):
        glow += side(lambda s, x=x, y=y, z=z: ball(0.22, (s * x, y, z), seg=8, rings=4))
    k.put("Glow", glow)
    eyes(k, 0.4, 2.1, -1.72, 0.26)
    dirt(k, 0, 2.45, 0.5)
    k.done()


def main():
    reset()
    for build in (hamster, squirrel, raccoon, fox, griffin, phoenix, ant, beaver, mole, bear, golem, titan):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "animals.glb"))
    preview(os.path.join(out, "animals_preview.png"), columns=4, spacing=6.0, ortho=30.0)


if __name__ == "__main__":
    main()
