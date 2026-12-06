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

from blender_kit import Group, ball, box, compass, export, fix_normals, flat, here, report, reset, ring, rod, showcase  # noqa: E402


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

    def put(self, role, *objs, part=None):
        """`part` : (genre, pivot) pour une pièce que le jeu fait bouger (voir AnimalAnimator) ; le pivot est
        dans le repère de l'animal. Genres : Tail, WingR, WingL, LegA (avant droit et arrière gauche), LegB."""
        self.parts.setdefault((role, part), []).extend(flat(objs))

    def done(self):
        g = Group(self.name)
        for (role, part), objs in self.parts.items():
            name = role if not part else "%s_%s_%.2f_%.2f_%.2f" % (role, part[0], *part[1])
            g.add(name, objs, self.colors[role])


def side(make):
    """make(signe) pour la droite (+1) et la gauche (-1)."""
    return [make(1), make(-1)]


def eyes(k, x, y, z, d=0.3):
    k.put("EyeWhite", side(lambda s: ball(d, (s * x, y, z), seg=12, rings=6)))
    k.put("Dark", side(lambda s: ball(d * 0.6, (s * x * 1.02, y + d * 0.06, z - d * 0.3), seg=10, rings=5)))
    k.put("EyeWhite", side(lambda s: ball(d * 0.2, (s * x * 0.98, y + d * 0.2, z - d * 0.52), seg=6, rings=3)))


def limb(s, z, top, x):
    """Le genre et le pivot d'une patte : en haut de la patte ; avant = z < 0,25."""
    front = z < 0.25
    return ("LegA" if (s > 0) == front else "LegB", (s * x, top, z))


def leg(k, role, x, z, top, d, foot=None):
    """Une paire de pattes en x et -x, du corps (top) au sol, avec un pied arrondi. Elles se balancent
    quand l'animal marche : avant droit et arrière gauche ensemble."""
    for s in (1, -1):
        p = limb(s, z, top, x)
        k.put(role, rod((s * x, top, z), (s * x, d * 0.4, z), d, d * 0.9, verts=10), part=p)
        k.put(foot or role, ball(d * 1.15, (s * x, d * 0.4, z - 0.05), scl=(1, 0.7, 1.25), seg=10, rings=5), part=p)


def chain(k, role, points):
    """Des boules (x, y, z, diamètre) à la suite : queues touffues."""
    k.put(role, [ball(d, (x, y, z), seg=12, rings=6) for x, y, z, d in points])


def wing(k, role, x, y, z, lengths, base, spread, width=0.6, thick=0.12):
    """Deux ailes en éventail : une plume par longueur, de plus en plus levée et reculée."""
    for s in (1, -1):
        out = []
        for i, length in enumerate(lengths):
            a = base + i * spread
            center = (s * (x + math.cos(a) * length / 2), y + math.sin(a) * length / 2, z + i * 0.14)
            out.append(box((length, thick, width), center, rot=(0, 0, s * a), round_=0.05))
        k.put(role, out, part=("WingR" if s > 0 else "WingL", (s * x, y, z)))


def unit(v):
    n = math.sqrt(sum(a * a for a in v))
    return tuple(a / n for a in v)


def mirror(specs):
    """Les pointes de x > 0 et leur reflet en -x."""
    return list(specs) + [(-x, y, z, -dx, dy, dz) for x, y, z, dx, dy, dz in specs if x != 0]


def tufts(k, role, specs, length=0.4, d=0.2, part=None):
    """Pointes de poil : (x, y, z, dx, dy, dz) = pied de la pointe et direction."""
    out = []
    for x, y, z, dx, dy, dz in specs:
        u = unit((dx, dy, dz))
        out.append(rod((x, y, z), (x + u[0] * length, y + u[1] * length, z + u[2] * length), d, 0.02, verts=5))
    k.put(role, out, part=part)


def whiskers(k, x, y, z, length=0.9, n=2, role="Dark"):
    """Moustaches : n fines pointes de chaque côté."""
    out = []
    for s in (1, -1):
        for i in range(n):
            dy = (i - (n - 1) / 2) * 0.24
            out.append(rod((s * x, y, z), (s * (x + length), y + dy, z + 0.12), 0.05, 0.015, verts=5))
    k.put(role, out)


def toes(k, role, x, y, z, d=0.17, n=3, spread=0.17, hip=None):
    """Trois petits orteils à l'avant d'une patte en x et -x (`hip` : la hauteur du haut de la patte, si elle bouge)."""
    for s in (1, -1):
        k.put(role, [ball(d, (s * x + (i - (n - 1) / 2) * spread, y, z), seg=8, rings=4) for i in range(n)], part=limb(s, z, hip, x) if hip else None)


def claws(k, x, y, z, n=3, spread=0.17, length=0.3, role="Claw", hip=None):
    """Griffes pointues vers l'avant, au bout d'une patte en x et -x (`hip` : voir toes)."""
    for s in (1, -1):
        k.put(role, [rod((s * x + (i - (n - 1) / 2) * spread, y, z), (s * x + (i - (n - 1) / 2) * spread * 1.3, y - 0.04, z - length), 0.1, 0.02, verts=5) for i in range(n)], part=limb(s, z, hip, x) if hip else None)


def basket(k, x, y, z):
    """Le panier des ramasseurs, posé à la hauteur y : tressé, avec une anse, des fruits, leurs queues et feuilles."""
    k.put("Wood", box((1.1, 0.5, 0.85), (x, y + 0.25, z), round_=0.1), box((1.2, 0.1, 0.95), (x, y + 0.52, z), round_=0.04), ring(0.9, 0.12, (x, y + 0.5, z), axis="z", seg=24, mseg=6))
    k.put("Earth", [box((1.14, 0.06, 0.89), (x, y + h, z), round_=0.02) for h in (0.12, 0.28, 0.42)])
    k.put("Earth", side(lambda s: box((0.07, 0.5, 0.9), (x + s * 0.55, y + 0.25, z), round_=0.02)))
    k.put("Fruit", ball(0.46, (x + 0.2, y + 0.58, z + 0.1)), ball(0.4, (x - 0.22, y + 0.54, z - 0.12)), ball(0.34, (x + 0.0, y + 0.66, z + 0.26)))
    k.put("Wood", rod((x + 0.2, y + 0.78, z + 0.1), (x + 0.24, y + 0.94, z + 0.1), 0.06, 0.04, verts=5), rod((x - 0.22, y + 0.72, z - 0.12), (x - 0.2, y + 0.86, z - 0.12), 0.05, 0.04, verts=5))
    k.put("Grass", ball(0.22, (x + 0.38, y + 0.9, z + 0.1), scl=(1.5, 0.3, 0.8), seg=8, rings=4), ball(0.2, (x - 0.36, y + 0.82, z - 0.12), scl=(1.5, 0.3, 0.8), seg=8, rings=4))


def dirt(k, x, y, z):
    """Le bloc de terre des poseurs, posé à la hauteur y : herbe, brins, une fleur, des cailloux."""
    k.put("Earth", box((0.85, 0.7, 0.85), (x, y + 0.35, z), round_=0.08))
    k.put("Earth", [ball(0.2, (x + dx, y + 0.1, z + dz), scl=(1, 0.6, 1), seg=8, rings=4) for dx, dz in ((0.43, -0.2), (-0.43, 0.25), (0.15, 0.43), (-0.2, -0.43))])
    k.put("Grass", box((0.95, 0.22, 0.95), (x, y + 0.78, z), round_=0.08))
    k.put("Grass", [rod((x + dx, y + 0.88, z + dz), (x + dx * 1.2, y + 1.18, z + dz * 1.2), 0.1, 0.02, verts=5) for dx, dz in ((-0.32, -0.3), (0.32, -0.28), (0.0, 0.34), (-0.34, 0.26), (0.34, 0.3))])
    k.put("Grass", [ball(0.22, (x + sx * 0.5, y + 0.66, z + dz), scl=(0.6, 1.4, 1), seg=8, rings=4) for sx in (1, -1) for dz in (-0.25, 0.2)])
    k.put("Grass", rod((x + 0.12, y + 0.88, z + 0.02), (x + 0.12, y + 1.3, z + 0.02), 0.05, verts=5))
    k.put("Tooth", [ball(0.15, (x + 0.12 + 0.1 * math.cos(a), y + 1.34, z + 0.02 + 0.1 * math.sin(a)), scl=(1, 0.5, 1), seg=6, rings=3) for a in (0, 1.26, 2.51, 3.77, 5.03)])
    k.put("Fruit", ball(0.11, (x + 0.12, y + 1.37, z + 0.02), seg=6, rings=3))


# --- Ramasseurs ------------------------------------------------------------------------------


def hamster():
    k = Kit("collector_common", (235, 180, 110), (255, 240, 220))
    whiskers(k, 0.22, 1.78, -1.45, 0.85, 2)
    k.put("Tooth", side(lambda s: box((0.13, 0.2, 0.05), (s * 0.07, 1.57, -1.52), round_=0.02)))
    tufts(k, "Body", mirror([(0, 2.72, -0.75, 0, 1, -0.4), (0.18, 2.7, -0.6, 0.3, 1, 0), (0.3, 2.62, -0.5, 0.7, 1, 0.2)]), 0.4, 0.22)
    tufts(k, "Accent", mirror([(0.72, 1.8, -0.9, 1, -0.3, -0.2), (0.74, 1.6, -0.7, 1, -0.5, 0)]), 0.35, 0.2)
    toes(k, "Accent", 0.55, 0.1, -1.15)
    toes(k, "Accent", 0.7, 0.1, 0.52)
    k.put("Body", ball(2.3, (0, 1.12, 0.2), scl=(1, 0.95, 1.1)), ball(1.6, (0, 1.95, -0.6)))
    k.put("Body", side(lambda s: ball(0.6, (s * 0.5, 2.6, -0.6), scl=(1, 1, 0.55))))
    k.put("Accent", ball(1.7, (0, 0.95, -0.5), scl=(1, 0.95, 0.6)), ball(0.55, (0, 1.8, -1.3)))
    k.put("Accent", ball(0.35, (0, 0.7, 1.4)), part=("Tail", (0, 0.85, 1.2)))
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
    sq_tail = ("Tail", (0, 0.7, 0.9))
    whiskers(k, 0.18, 2.0, -1.3, 0.8, 2)
    k.put("Tooth", box((0.16, 0.2, 0.05), (0, 1.8, -1.35), round_=0.02))
    tufts(k, "Accent", side(lambda s: (s * 0.5, 3.2, -0.45, s * 0.3, 1, 0)), 0.35, 0.16)
    tufts(k, "Body", [(0, 3.4, 1.0, 0, 1, 0.3), (0, 2.9, 1.7, 0, 0.6, 1), (0, 2.1, 2.05, 0, 0.3, 1), (0.35, 3.1, 1.3, 1, 0.6, 0.2), (-0.35, 3.1, 1.3, -1, 0.6, 0.2), (0.4, 2.1, 1.95, 1, 0.2, 0.7), (-0.4, 2.1, 1.95, -1, 0.2, 0.7)], 0.45, 0.28, part=sq_tail)
    k.put("Shade", [ball(0.4, (0, 0.7 + i * 0.7, 1.15 + i * 0.35), scl=(1.2, 0.5, 0.8), seg=8, rings=4) for i in range(4)], part=sq_tail)
    toes(k, "Body", 0.5, 0.1, -0.95)
    k.put("Accent", side(lambda s: ball(0.3, (s * 0.52, 1.5, -0.8), seg=8, rings=4)))
    k.put("Body", ball(1.7, (0, 1.1, 0.15), scl=(1, 1.15, 1.15)), ball(1.4, (0, 2.1, -0.55)))
    k.put("Body", side(lambda s: rod((s * 0.35, 2.6, -0.5), (s * 0.5, 3.25, -0.45), 0.42, 0.04, verts=10)))
    k.put("Body", side(lambda s: ball(0.55, (s * 0.5, 0.15, -0.35), scl=(1, 0.55, 1.6))))
    k.put("Body", [ball(d, (x, y, z), seg=12, rings=6) for x, y, z, d in [(0, 0.55, 1.05, 0.8), (0, 1.0, 1.55, 1.0), (0, 1.7, 1.85, 1.15), (0, 2.45, 1.8, 1.15), (0, 3.0, 1.45, 1.0)]], part=sq_tail)
    k.put("Accent", ball(1.15, (0, 1.05, -0.4), scl=(1, 1.25, 0.6)), ball(0.6, (0, 1.92, -1.15)))
    k.put("Accent", ball(0.7, (0, 3.25, 1.0)), part=sq_tail)
    k.put("Accent", side(lambda s: ball(0.32, (s * 0.38, 1.4, -0.95))))
    k.put("Dark", ball(0.18, (0, 2.02, -1.43)))
    eyes(k, 0.3, 2.27, -1.1)
    basket(k, 0, 1.95, 0.45)
    k.done()


def raccoon():
    k = Kit("collector_epic", (125, 125, 140), (45, 40, 55))
    whiskers(k, 0.25, 1.78, -1.9, 0.8, 2, role="Light")
    k.put("Dark", side(lambda s: ball(0.3, (s * 0.3, 2.08, -1.7), scl=(1.2, 0.55, 0.5), seg=8, rings=4)))
    tufts(k, "Light", mirror([(0.6, 1.8, -1.25, 1, -0.2, 0.1), (0.62, 1.55, -1.2, 1, -0.5, 0.1), (0.5, 1.4, -1.6, 0.8, -0.4, -0.4)]), 0.4, 0.2)
    toes(k, "Dark", 0.55, 0.1, -0.95, hip=0.9)
    toes(k, "Dark", 0.55, 0.1, 0.45, hip=0.9)
    tufts(k, "Body", [(0, 1.95, 0.7, 0, 1, 0.3), (0.35, 1.85, 0.5, 1, 0.8, 0.2), (-0.35, 1.85, 0.5, -1, 0.8, 0.2), (0, 1.9, 1.0, 0, 1, 0.8)], 0.35, 0.24)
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
        k.put("Body" if i % 2 == 0 else "Accent", ball(d, (0, 1.3 + 0.8 * t, 1.45 + 0.9 * t)), part=("Tail", (0, 1.3, 1.2)))
    basket(k, 0, 1.95, 0.45)
    k.done()


def fox():
    k = Kit("collector_legendary", (255, 135, 35), (255, 255, 255))
    whiskers(k, 0.25, 1.85, -1.75, 0.8, 2, role="Light")
    tufts(k, "Accent", mirror([(0.45, 1.7, -1.1, 0.8, -0.3, 0), (0.5, 1.9, -1.0, 1, 0, 0.1), (0.42, 1.55, -1.2, 0.8, -0.6, -0.2)]), 0.45, 0.22)
    k.put("Accent", [ball(0.5, (0, 1.05, -0.3), scl=(1, 0.9, 0.7), seg=10, rings=5)])
    tufts(k, "Accent", [(0, 1.7, -0.35, 0, -0.4, -1), (0.1, 1.55, -0.3, 0.3, -0.7, -0.8), (-0.1, 1.55, -0.3, -0.3, -0.7, -0.8)], 0.35, 0.24)
    k.put("Light", side(lambda s: ball(0.4, (s * 0.33, 2.7, -0.95), scl=(0.6, 1.4, 0.5), seg=8, rings=4)))
    toes(k, "Dark", 0.42, 0.1, -0.8, hip=1.0)
    toes(k, "Dark", 0.42, 0.1, 0.5, hip=1.0)
    k.put("Body", ball(1.8, (0, 1.3, 0.2), scl=(0.9, 0.8, 1.3)), ball(1.35, (0, 2.1, -1.0)))
    k.put("Body", side(lambda s: rod((s * 0.33, 2.55, -0.95), (s * 0.5, 3.35, -0.95), 0.6, 0.04, verts=10)))
    k.put("Body", [ball(d, (x, y, z), seg=12, rings=6) for x, y, z, d in [(0, 1.45, 1.25, 0.85), (0, 1.3, 1.85, 1.05), (0, 1.55, 2.4, 0.95)]], part=("Tail", (0, 1.4, 1.0)))
    leg(k, "Dark", 0.42, -0.4, 1.0, 0.32)
    leg(k, "Dark", 0.42, 0.9, 1.0, 0.32)
    k.put("Accent", ball(1.0, (0, 1.35, -0.75), scl=(0.95, 1.05, 0.65)))
    k.put("Accent", ball(0.7, (0, 1.95, 2.75)), part=("Tail", (0, 1.4, 1.0)))
    k.put("Accent", side(lambda s: ball(0.6, (s * 0.33, 1.92, -1.4))))
    k.put("Accent", rod((0, 1.95, -1.45), (0, 1.88, -2.15), 0.6, 0.2, verts=12))
    k.put("Dark", ball(0.22, (0, 1.9, -2.17)))
    eyes(k, 0.3, 2.27, -1.52, 0.28)
    basket(k, 0, 1.95, 0.4)
    k.done()


def griffin():
    k = Kit("collector_mythic", (225, 170, 70), (255, 250, 230))
    tufts(k, "Accent", [(0, 2.9, -0.75, 0, 1, 0.1), (0.2, 2.85, -0.75, 0.6, 1, 0.1), (-0.2, 2.85, -0.75, -0.6, 1, 0.1), (0, 2.5, -0.2, 0, 1, 0.5), (0.25, 2.5, -0.3, 0.7, 1, 0.3), (-0.25, 2.5, -0.3, -0.7, 1, 0.3)], 0.45, 0.28)
    tufts(k, "Accent", [(0, 1.45, -1.1, 0, -0.3, -1), (0.25, 1.55, -1.0, 0.5, -0.4, -1), (-0.25, 1.55, -1.0, -0.5, -0.4, -1)], 0.4, 0.3)
    claws(k, 0.45, 0.2, -0.72, 3, 0.14, 0.3, role="Claw", hip=1.2)
    claws(k, 0.5, 0.25, 1.28, 3, 0.15, 0.3, role="Claw", hip=1.1)
    tufts(k, "Body", [(0.5, 1.3, 1.25, 1, 0.3, 0.3), (-0.5, 1.3, 1.25, -1, 0.3, 0.3), (0.45, 1.5, 0.9, 1, 0.5, 0.2), (-0.45, 1.5, 0.9, -1, 0.5, 0.2)], 0.4, 0.24)
    k.put("Beak", rod((0, 2.55, -1.4), (0, 2.38, -1.75), 0.18, 0.05, verts=6))
    k.put("Body", ball(1.9, (0, 1.45, 0.3), scl=(0.95, 0.8, 1.3)))
    k.put("Body", rod((0, 1.4, 1.4), (0, 1.0, 2.4), 0.25, 0.18), part=("Tail", (0, 1.4, 1.2)))
    leg(k, "Body", 0.5, 1.0, 1.1, 0.45)
    leg(k, "Beak", 0.45, -0.45, 1.2, 0.3)
    k.put("Shade", ball(0.5, (0, 0.95, 2.5)), part=("Tail", (0, 1.4, 1.2)))
    k.put("Accent", ball(1.25, (0, 1.75, -0.6), scl=(1, 1.1, 0.8)), ball(1.3, (0, 2.45, -0.95)))
    k.put("Accent", side(lambda s: rod((s * 0.3, 2.9, -0.85), (s * 0.45, 3.45, -0.55), 0.32, 0.03)))
    wing(k, "Accent", 0.7, 2.0, 0.1, [1.8, 1.6, 1.4, 1.15, 0.9], 0.4, 0.16)
    k.put("Beak", rod((0, 2.42, -1.45), (0, 2.12, -2.0), 0.5, 0.06, verts=12))
    eyes(k, 0.3, 2.6, -1.45, 0.28)
    basket(k, 0, 2.1, 0.55)
    k.done()


def phoenix():
    k = Kit("collector_celestial", (255, 90, 60), (255, 225, 80))
    tufts(k, "Flame", [(0, 3.1, -0.3, 0, 1, 0.2), (0.15, 3.1, -0.35, 0.6, 1, 0.1), (-0.15, 3.1, -0.35, -0.6, 1, 0.1), (0.05, 3.0, -0.2, 0.2, 1, 0.5)], 0.55, 0.26)
    tufts(k, "Flame", [(0, 1.5, 1.0, 0, -0.1, 1), (0.2, 1.55, 0.95, 0.4, 0, 1), (-0.2, 1.55, 0.95, -0.4, 0, 1)], 0.8, 0.3, part=("Tail", (0, 1.4, 0.8)))
    k.put("Flame", ball(0.9, (0, 1.4, -0.7), scl=(0.9, 1, 0.3), seg=10, rings=5))
    k.put("Accent", side(lambda s: ball(0.5, (s * 0.75, 1.6, -0.2), scl=(0.6, 1.1, 0.9), seg=8, rings=4)))
    toes(k, "Beak", 0.3, 0.08, -0.55, d=0.14)
    k.put("Beak", rod((0, 2.55, -1.2), (0, 2.38, -1.4), 0.12, 0.03, verts=5))
    k.put("Body", ball(1.7, (0, 1.65, 0.15), scl=(0.9, 1.05, 1.1)), ball(1.2, (0, 2.75, -0.45)))
    k.put("Beak", side(lambda s: rod((s * 0.3, 0.9, 0.1), (s * 0.3, 0.08, 0.0), 0.18, 0.14, verts=8)))
    k.put("Beak", side(lambda s: box((0.35, 0.12, 0.6), (s * 0.3, 0.06, -0.2), round_=0.04)))
    k.put("Beak", rod((0, 2.7, -0.95), (0, 2.55, -1.45), 0.42, 0.05, verts=12))
    k.put("Accent", ball(1.1, (0, 1.5, -0.38), scl=(1, 1.25, 0.7)))
    wing(k, "Accent", 0.65, 2.1, -0.05, [1.7, 1.5, 1.3, 1.05, 0.8], 0.5, 0.18)
    ph_tail = ("Tail", (0, 1.4, 0.8))
    flames = [rod((0, 3.2, -0.45), (0, 3.95, -0.15), 0.36, 0.03, verts=8)]
    flames += side(lambda s: rod((s * 0.2, 3.15, -0.35), (s * 0.4, 3.7, 0.05), 0.3, 0.03, verts=8))
    k.put("Flame", flames)
    tail = [rod((0, 1.4, 0.95), (0, 1.0, 2.6), 0.38, 0.04, verts=8)]
    tail += side(lambda s: rod((s * 0.15, 1.4, 0.95), (s * 0.55, 1.15, 2.45), 0.36, 0.04, verts=8))
    k.put("Flame", tail, part=ph_tail)
    k.put("Accent", side(lambda s: rod((s * 0.1, 1.3, 0.9), (s * 0.28, 0.85, 2.2), 0.3, 0.03, verts=8)), part=ph_tail)
    eyes(k, 0.27, 2.9, -0.9, 0.26)
    basket(k, 0, 2.35, 0.55)
    k.done()


# --- Poseurs ---------------------------------------------------------------------------------


def ant():
    k = Kit("placer_common", (165, 60, 50), (60, 30, 30))
    k.put("Claw", side(lambda s: [rod((s * 0.2, 1.52, -1.8), (s * 0.55, 1.3, -2.1), 0.16, 0.03, verts=6)]))
    k.put("Shade", [ring(1.0 - 0.1 * i, 0.12, (0, 1.14 + 0.01 * i, 0.95 + 0.38 * (i - 1)), axis="z", seg=16, mseg=5) for i in range(3)])
    k.put("Dark", [ball(0.14, (dx, 1.5 + dy, 0.95 + dz), seg=6, rings=3) for dx, dy, dz in ((0.3, 0.2, 0.2), (-0.3, 0.2, 0.2), (0.0, 0.3, 0.6), (0.4, 0.1, 0.8), (-0.4, 0.1, 0.8))])
    tufts(k, "Accent", [(0, 0.45, 1.6, 0, -0.2, 1), (0.15, 0.55, 1.55, 0.4, -0.2, 1), (-0.15, 0.55, 1.55, -0.4, -0.2, 1)], 0.4, 0.2)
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
    whiskers(k, 0.18, 1.65, -1.5, 0.75, 2)
    k.put("Shade", [box((0.18, 0.04, 0.18), (0.4 * i - 0.4, 0.46 + 0.04 * j, 1.35 + 0.5 * j), rot=(0.25, 0.4, 0), round_=0.01) for i in range(3) for j in range(3)], part=("Tail", (0, 0.5, 1.2)))
    toes(k, "Accent", 0.55, 0.1, -0.95)
    toes(k, "Accent", 0.62, 0.1, 0.65)
    k.put("Tooth", box((0.32, 0.04, 0.1), (0, 1.1, -1.62), round_=0.01))
    tufts(k, "Accent", mirror([(0.2, 2.6, -0.75, 0.3, 1, 0), (0.45, 2.45, -0.7, 1, 1, 0)]), 0.3, 0.2)
    k.put("Body", ball(2.1, (0, 1.15, 0.25), scl=(0.95, 0.9, 1.2)), ball(1.45, (0, 1.85, -0.8)))
    k.put("Light", ball(1.4, (0, 1.0, -0.45), scl=(1, 1.05, 0.6)))
    k.put("Light", side(lambda s: ball(0.55, (s * 0.2, 1.62, -1.42))))
    k.put("Dark", ball(0.28, (0, 1.85, -1.6), scl=(1.2, 0.8, 1)))
    k.put("Tooth", box((0.32, 0.32, 0.1), (0, 1.25, -1.6), round_=0.03))
    k.put("Accent", side(lambda s: ball(0.38, (s * 0.55, 2.42, -0.62), scl=(1, 1, 0.6))))
    k.put("Accent", box((1.0, 0.18, 1.55), (0, 0.4, 1.95), rot=(0.25, 0, 0), round_=0.08), part=("Tail", (0, 0.5, 1.2)))
    k.put("Accent", side(lambda s: ball(0.55, (s * 0.55, 0.13, -0.6), scl=(1, 0.5, 1.4))))
    k.put("Accent", side(lambda s: ball(0.55, (s * 0.62, 0.13, 0.95), scl=(1, 0.5, 1.4))))
    k.put("Accent", side(lambda s: ball(0.32, (s * 0.42, 1.05, -1.05))))
    eyes(k, 0.33, 2.1, -1.34, 0.28)
    dirt(k, 0, 2.02, 0.45)
    k.done()


def mole():
    k = Kit("placer_epic", (95, 75, 95), (255, 160, 175))
    whiskers(k, 0.12, 0.96, -1.75, 0.55, 2, role="Accent")
    k.put("Dark", side(lambda s: rod((s * 0.3, 1.3, -0.95), (s * 0.34, 1.34, -1.0), 0.18, 0.1, verts=6)))
    k.put("Claw", side(lambda s: [rod((s * (0.7 + i * 0.16), 0.47, -1.4), (s * (0.65 + i * 0.2), 0.4, -1.8), 0.14, 0.02, verts=6) for i in range(4)]))
    tufts(k, "Body", [(0, 2.1, 0.5, 0, 1, 0.4), (0.4, 2.0, 0.2, 1, 0.8, 0), (-0.4, 2.0, 0.2, -1, 0.8, 0), (0.3, 2.05, 0.9, 0.6, 0.8, 0.8), (-0.3, 2.05, 0.9, -0.6, 0.8, 0.8)], 0.35, 0.22)
    toes(k, "Accent", 0.65, 0.1, 0.55)
    k.put("Body", ball(2.2, (0, 1.1, 0.25), scl=(0.95, 0.92, 1.2)), rod((0, 1.15, -0.85), (0, 0.95, -1.65), 1.0, 0.4, verts=16))
    nose = [ball(0.42, (0, 0.94, -1.72))]
    for i in range(6):
        a = i * math.pi / 3
        nose.append(ball(0.13, (math.cos(a) * 0.23, 0.94 + math.sin(a) * 0.23, -1.82), seg=8, rings=4))
    k.put("Accent", nose)
    k.put("Dark", side(lambda s: ball(0.16, (s * 0.38, 1.5, -0.88), seg=8, rings=4)))
    k.put("Accent", side(lambda s: ball(0.85, (s * 0.95, 0.45, -0.75), scl=(1, 0.35, 1.1))))
    k.put("Accent", side(lambda s: ball(0.5, (s * 0.65, 0.12, 1.0), scl=(1, 0.5, 1.4))))
    k.put("Accent", rod((0, 0.9, 1.5), (0, 0.95, 1.95), 0.2, 0.08, verts=8), part=("Tail", (0, 0.9, 1.4)))
    claws = []
    for i in range(3):
        claws += side(lambda s, i=i: rod((s * (0.8 + i * 0.14), 0.42, -1.15), (s * (0.8 + i * 0.14), 0.38, -1.4), 0.12, 0.02, verts=6))
    k.put("Claw", claws)
    dirt(k, 0, 2.05, 0.4)
    k.done()


def bear():
    k = Kit("placer_legendary", (120, 80, 50), (230, 200, 160))
    claws(k, 0.55, 0.15, -0.72, 3, 0.2, 0.32, hip=1.1)
    claws(k, 0.55, 0.15, 0.55, 3, 0.2, 0.32, hip=1.1)
    tufts(k, "Body", mirror([(0.75, 2.3, -0.7, 1, 0.1, 0), (0.7, 2.0, -0.8, 1, -0.4, 0), (0.55, 1.6, 0.2, 1, -0.2, 0.2), (0.5, 1.5, 0.8, 1, -0.1, 0.3)]), 0.4, 0.24)
    tufts(k, "Body", [(0, 2.95, -0.5, 0, 1, 0.1), (0.2, 2.9, -0.55, 0.6, 1, 0), (-0.2, 2.9, -0.55, -0.6, 1, 0)], 0.35, 0.22)
    k.put("Nose", side(lambda s: ball(0.3, (s * 0.3, 1.9, -1.9), scl=(1, 0.3, 0.5), seg=8, rings=4)))
    k.put("Dark", box((0.45, 0.04, 0.05), (0, 1.8, -1.75), round_=0.01))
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
    k.put("Shade", [rod((x, 3.35, z), (x, 3.55, z), 0.18, 0.1, verts=6) for x, z in ((-0.45, -0.7), (0.45, -0.7), (-0.45, -0.2), (0.45, -0.2))])
    k.put("Shade", [box((0.3, 0.18, 0.3), (s * 1.35, 0.36 + 0.2 * i, -0.1), rot=(0, 0.3 * i, 0), round_=0.05) for s in (1, -1) for i in (0, 1)])
    k.put("Glow", [box((0.14, 0.9, 0.06), (0.5 * s, 1.55, -0.86), rot=(0, 0, 0.3 * s), round_=0.02) for s in (1, -1)])
    k.put("Glow", [box((0.7, 0.08, 0.06), (0, 1.2, -0.56), round_=0.02), box((0.08, 0.5, 0.06), (0.45, 1.0, 0.86), round_=0.02)])
    k.put("Shade", side(lambda s: box((0.9, 0.18, 0.9), (s * 1.3, 2.4, 0.0), round_=0.08)))
    k.put("Body", side(lambda s: [box((0.28, 0.3, 0.28), (s * (0.6 + i * 0.25), 3.0 - 0.1 * i, 0.3 * i), rot=(0.2, 0.4 * i, 0.2), round_=0.05) for i in range(2)]))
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
    glow = [rod((x, 2.45, z), (x * 1.4, 3.2 + 0.2 * (i % 2), z * 1.2), 0.35, 0.03, verts=6) for i, (x, z) in enumerate(((0.0, 0.2), (0.45, 0.6), (-0.45, 0.6), (0.35, 1.2), (-0.35, 1.2)))]
    k.put("Glow", glow)
    k.put("Glow", rod((0, 1.95, 1.9), (0, 2.6, 2.45), 0.3, 0.03, verts=6), part=("Tail", (0, 1.7, 1.4)))
    k.put("Shade", side(lambda s: [ball(0.3, (s * 0.6 + (i - 1) * s * 0.17, 0.08, -1.0), scl=(1, 0.5, 1.3), seg=8, rings=4) for i in range(3)]))
    k.put("Claw", side(lambda s: [rod((s * 0.6 + (i - 1) * s * 0.18, 0.1, -1.3), (s * 0.6 + (i - 1) * s * 0.22, 0.08, -1.6), 0.12, 0.02, verts=5) for i in range(3)]))
    k.put("Dark", box((0.5, 0.04, 0.05), (0, 2.0, -2.0), round_=0.01))
    k.put("Body", ball(2.3, (0, 1.6, 0.3), scl=(1, 0.82, 1.2)), ball(1.4, (0, 1.95, -1.15), scl=(1, 0.9, 1.15)))
    k.put("Body", rod((0, 1.7, 1.6), (0, 1.2, 2.2), 0.3, 0.1, verts=8), part=("Tail", (0, 1.7, 1.4)))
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
    # L'aperçu voit de l'avant du repère (+Z) : on retourne les animaux, qui regardent vers -Z.
    for g in Group.created:
        if g.name != "compass":
            g.root.rotation_euler = (0, 0, math.pi)
    showcase(os.path.join(out, "animals_preview.png"), columns=4, spacing=9.0)


if __name__ == "__main__":
    main()
