# Les arbres des planètes, modélisés par Blender (sans texture : le jeu donne les couleurs,
# dont celles de la planète et de la rareté). Mêmes proportions que les arbres en blocs
# (src/client/World/Models.luau) : 9 studs de haut, 4 de rayon, à l'échelle 1.
# Style « arrondi premium » (décembre 2026) : racines, écorce, touffes de feuillage en couches, détails
# au sol. La version légère d'avant (qualité basse) reste envoyée sous « TreesLite » (MeshConfig).
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_trees.py
# Produit, à côté de ce script : trees.glb (envoyé sur Roblox) et trees_preview.png.
#
# Rôles : Trunk (tronc), TrunkDark (écorce, racines, cônes), Hollow (creux), Foliage / FoliageDark /
# FoliageLight (feuillage, teinté par la rareté), Snow, Ember (braises), Rock, Obsidian, Flower, Pollen,
# Spine ; pour l'arbre du vide : Night, Deep, Star, Ring (anneau qui tourne), Planet1 et Planet2 (en
# orbite). Le fruit : Fruit (couleur de la rareté), Stem, FruitLeaf, Shine.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from mathutils import Matrix, Vector  # noqa: E402

from blender_kit import Group, ball, box, compass, disc, export, fix_normals, here, report, reset, ring, rod, showcase  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


TRUNK, TRUNK_DARK = c(120, 80, 50), c(82, 54, 36)
FOLIAGE, FOLIAGE_DARK, FOLIAGE_LIGHT = c(90, 180, 70), c(62, 140, 52), c(170, 230, 150)
SNOW, EMBER = c(250, 253, 255), c(255, 120, 40)
ROCK, OBSIDIAN, HOLLOW = c(142, 142, 154), c(40, 34, 44), c(32, 22, 18)


def roblox_dir(angles, v=(0, 1, 0)):
    """La direction v tournée comme par CFrame.Angles(rx, ry, rz) de Roblox."""
    rx, ry, rz = angles
    m = Matrix.Rotation(rx, 3, "X") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rz, 3, "Z")
    return m @ Vector(v)


def polar(r, a, y):
    return (r * math.cos(a), y, r * math.sin(a))


def roots(count, base_d, reach, phase=0.4, height=0.9, verts=7):
    """Racines qui s'évasent au pied du tronc."""
    return [rod(polar(base_d * 0.3, phase + i * 2 * math.pi / count, height), polar(reach + 0.25 * (i % 2), phase + i * 2 * math.pi / count, 0.05), 0.72, 0.2, verts=verts)
            for i in range(count)]


def tufts(count, radius, height=0.7, phase=0.0):
    """Touffes d'herbe en pointes autour du pied."""
    out = []
    for i in range(count):
        a = phase + i * 2 * math.pi / count + 0.35 * (i % 3)
        r = radius + 0.45 * (i % 3)
        h = height * (0.7 + 0.25 * (i % 3))
        out.append(rod(polar(r, a, 0), polar(r * 1.06, a + 0.08, h), 0.3, 0.02, verts=5))
        out.append(rod(polar(r * 0.96, a + 0.2, 0), polar(r * 0.9, a + 0.12, h * 0.8), 0.24, 0.02, verts=5))
    return out


def cloud(center, diameter, puffs=4, seg=12, rings=6):
    """Une touffe de feuillage : une boule et quelques plus petites autour."""
    cx, cy, cz = center
    parts = [ball(diameter, center, seg=seg, rings=rings)]
    for i in range(puffs):
        a = i * 2 * math.pi / puffs + 0.6
        r = diameter * 0.32
        parts.append(ball(diameter * 0.62, (cx + math.cos(a) * r, cy + 0.12 * diameter * (1 if i % 2 else -0.4), cz + math.sin(a) * r), seg=10, rings=5))
    return parts


def leafy():
    g = Group("leafy")
    trunk = [
        disc(2.5, 0, 0.45, verts=16, round_=0.1),
        rod((0, 0.3, 0), (0, 2.2, 0), 1.75, 1.45, verts=12), ball(1.45, (0, 2.2, 0), seg=12, rings=6),
        rod((0, 2.2, 0), (0.25, 4.0, 0.05), 1.45, 1.18, verts=12), ball(1.18, (0.25, 4.0, 0.05), seg=12, rings=6),
        rod((0.25, 4.0, 0.05), (0, 5.6, 0), 1.18, 0.95, verts=12),
        rod((0, 3.8, 0), (1.5, 5.0, 0.5), 0.55, 0.35, verts=8), rod((0, 4.2, 0), (-1.4, 5.3, -0.7), 0.5, 0.3, verts=8),
        rod((1.5, 5.0, 0.5), (2.1, 5.3, 1.0), 0.3, 0.15, verts=6), rod((-1.4, 5.3, -0.7), (-2.1, 5.6, -0.5), 0.28, 0.15, verts=6),
    ] + roots(5, 1.0, 2.0)
    g.add("Trunk", trunk, TRUNK)
    g.add("TrunkDark", [ring(1.8, 0.16, (0, 1.0, 0), seg=16, mseg=5), ring(1.48, 0.15, (0.1, 2.9, 0.02), seg=16, mseg=5), ring(1.2, 0.14, (0.1, 4.6, 0), seg=16, mseg=5),
                        ball(0.5, (0.1, 3.2, 0.68), scl=(1, 1, 0.5), seg=8, rings=4)], TRUNK_DARK)
    g.add("Hollow", [ball(0.8, (0, 1.7, 0.74), scl=(0.9, 1.3, 0.3), seg=10, rings=5)], HOLLOW)
    crown = [ball(4.6, (0, 6.4, 0), seg=14, rings=7), ball(2.5, (0.4, 8.1, -0.2), seg=10, rings=5)]
    crown += [ball(2.7, (2.2 * math.cos(a), 6.1 + 0.5 * (i % 2), 2.2 * math.sin(a)), seg=10, rings=5) for i, a in enumerate([k * math.pi / 3 + 0.3 for k in range(6)])]
    g.add("Foliage", crown, FOLIAGE)
    under = [ball(3.1, (1.8, 5.1, 0.6), seg=10, rings=5), ball(2.8, (-1.7, 5.4, -0.8), seg=10, rings=5), ball(2.4, (0, 4.9, -2.0), seg=10, rings=5),
             ball(2.2, (-1.2, 4.9, 1.9), seg=10, rings=5), ball(2.0, (2.0, 4.9, -1.6), seg=10, rings=5)] + tufts(9, 2.4)
    g.add("FoliageDark", under, FOLIAGE_DARK)
    g.add("FoliageLight", [ball(d, p, seg=8, rings=4) for d, p in ((1.3, (0.8, 8.5, 0.7)), (1.0, (-1.2, 8.0, 0.9)), (1.1, (1.9, 7.4, -0.9)), (0.9, (-1.9, 7.3, -1.0)), (0.8, (0.2, 9.0, -0.5)))], FOLIAGE_LIGHT)
    g.add("Rock", [box((0.8, 0.5, 0.65), (2.7, 0.25, 1.3), rot=(0, 0.5, 0.1), round_=0.18), box((0.6, 0.4, 0.55), (-2.5, 0.2, -1.7), rot=(0, -0.4, 0), round_=0.15),
                   box((0.45, 0.3, 0.4), (-2.1, 0.15, 1.6), rot=(0, 0.9, 0), round_=0.12)], ROCK)


def cactus():
    g = Group("cactus")
    body = [rod((0, 0.2, 0), (0, 7.2, 0), 1.9, verts=12), ball(1.9, (0, 7.2, 0), seg=12, rings=6)]
    ribs = [rod(polar(0.95, i * math.pi / 4, 0.4), polar(0.95, i * math.pi / 4, 7.0), 0.34, 0.3, verts=6) for i in range(8)]
    spines = []
    for row, y in enumerate((1.3, 2.2, 3.1, 4.0, 4.9, 5.8, 6.6)):
        for i in range(8):
            a = i * math.pi / 4 + (math.pi / 8 if row % 2 else 0)
            spines.append(rod(polar(1.0, a, y), polar(1.32, a, y + 0.06), 0.09, 0.0, verts=4))
    for side, y, height in ((1, 3.4, 2.6), (-1, 4.6, 2.0)):
        x = side * 2.3
        body += [
            rod((0, y, 0), (x, y, 0), 1.2, verts=10), ball(1.2, (x, y, 0), seg=10, rings=6),
            rod((x, y, 0), (x, y + height, 0), 1.2, verts=10), ball(1.2, (x, y + height, 0), seg=10, rings=6),
        ]
        ribs += [rod((x + 0.6 * math.cos(i * math.pi / 2), y + 0.2, 0.6 * math.sin(i * math.pi / 2)), (x + 0.6 * math.cos(i * math.pi / 2), y + height, 0.6 * math.sin(i * math.pi / 2)), 0.22, 0.2, verts=5) for i in range(4)]
        spines += [rod((x + 0.62 * math.cos(a), y + h, 0.62 * math.sin(a)), (x + 0.85 * math.cos(a), y + h + 0.05, 0.85 * math.sin(a)), 0.07, 0.0, verts=4)
                   for h in (0.5, 1.2, 1.9) if h < height for a in (0.3, 1.9, 3.5, 5.0)]
    body += [ball(1.2, (2.4, 0.55, -1.5), scl=(1, 1.1, 1), seg=10, rings=5), ball(0.8, (-2.2, 0.4, 1.7), scl=(1, 1.1, 1), seg=10, rings=5)]
    g.add("Foliage", body, FOLIAGE)
    g.add("FoliageDark", ribs, FOLIAGE_DARK)
    g.add("Spine", spines, c(246, 240, 205))
    # Une fleur sur le côté du sommet, et une sur le petit cactus.
    petals = []
    for cx, cy, cz, s in ((0.45, 7.95, 0.45, 1.0), (2.4, 1.2, -1.5, 0.7)):
        petals += [ball(0.5 * s, (cx + 0.3 * s * math.cos(i * 2 * math.pi / 5), cy, cz + 0.3 * s * math.sin(i * 2 * math.pi / 5)), scl=(1, 0.5, 1), seg=8, rings=4) for i in range(5)]
    g.add("Flower", petals, c(255, 110, 150))
    g.add("Pollen", [ball(0.3, (0.45, 8.02, 0.45), seg=8, rings=4), ball(0.21, (2.4, 1.25, -1.5), seg=8, rings=4)], c(255, 220, 90))
    g.add("FoliageLight", [ball(3.0, (0, 0, 0), scl=(1, 0.3, 1), seg=14, rings=6), ball(1.3, (-2.4, 0, -1.4), scl=(1, 0.3, 1), seg=10, rings=5), ball(1.1, (2.2, 0, 1.9), scl=(1, 0.3, 1), seg=10, rings=5)], FOLIAGE_LIGHT)
    g.add("Rock", [box((0.8, 0.55, 0.65), (2.7, 0.27, 1.3), rot=(0, 0.5, 0.1), round_=0.18), box((0.55, 0.4, 0.5), (-2.6, 0.2, -1.4), rot=(0, -0.4, 0), round_=0.15),
                   box((0.4, 0.3, 0.35), (1.5, 0.15, -2.3), rot=(0, 0.9, 0), round_=0.12)], ROCK)


def pine():
    g = Group("pine")
    g.add("Trunk", [rod((0, 0.3, 0), (0, 3.0, 0), 1.25, 0.9, verts=10), disc(2.0, 0, 0.4, verts=12, round_=0.08)] + roots(4, 0.8, 1.5, height=0.8), TRUNK)
    g.add("TrunkDark", [ball(0.52, (-1.5, 2.6, -1.6), scl=(1, 1.5, 1), seg=8, rings=4), ball(0.5, (1.7, 3.7, -1.2), scl=(1, 1.5, 1), seg=8, rings=4), ball(0.46, (-0.4, 4.6, 1.7), scl=(1, 1.5, 1), seg=8, rings=4)], TRUNK_DARK)
    foliage, snow, tips = [], [], []
    for tier, (y, width) in enumerate(((1.9, 6.0), (2.9, 5.2), (3.9, 4.4), (4.9, 3.6), (5.8, 2.8), (6.5, 1.8))):
        foliage.append(rod((0, y, 0), (0, y + 1.8, 0), width, width * 0.2, verts=16))
        snow.append(rod((0, y + 0.95, 0), (0, y + 1.82, 0), width * 0.6 + 0.1, width * 0.18, verts=16))
        for i in range(9):
            a = i * 2 * math.pi / 9 + tier * 0.5
            tips.append(ball(0.72, (math.cos(a) * width * 0.47, y + 0.15, math.sin(a) * width * 0.47), scl=(1, 0.6, 1), seg=8, rings=4))
            if i % 3 == 0:
                snow.append(ball(0.5, (math.cos(a) * width * 0.44, y + 0.38, math.sin(a) * width * 0.44), scl=(1, 0.55, 1), seg=8, rings=4))
    snow += [ball(1.1, (0, 8.15, 0), seg=10, rings=5), ball(3.6, (0, 0, 0), scl=(1, 0.13, 1), seg=14, rings=6), ball(1.3, (2.2, 0, 1.6), scl=(1, 0.4, 1), seg=10, rings=5), ball(1.0, (-2.3, 0, -1.2), scl=(1, 0.4, 1), seg=10, rings=5)]
    g.add("Foliage", foliage, FOLIAGE)
    g.add("FoliageDark", tips, FOLIAGE_DARK)
    g.add("Snow", snow, SNOW)
    g.add("Rock", [box((0.7, 0.5, 0.6), (-2.6, 0.25, 1.4), rot=(0, 0.4, 0.1), round_=0.16), box((0.5, 0.35, 0.45), (2.8, 0.17, -1.0), rot=(0, -0.5, 0), round_=0.12)], ROCK)


CHARRED_BRANCHES = (
    (3.2, 0.0, 0.95, 3.2, 1.25),
    (4.1, 2.4, 0.8, 3.0, 1.1),
    (4.9, 4.4, 0.7, 2.6, 0.95),
)


def charred():
    g = Group("charred")
    trunk = [rod((0, 0.3, 0), (0, 6.3, 0), 1.8, 0.9, verts=10), disc(2.5, 0, 0.5, verts=10, round_=0.08)] + roots(5, 1.0, 2.1, height=1.0, verts=6)
    embers = [ball(1.4, (0, 6.4, 0), seg=14, rings=7)]
    for y, turn, lean, length, size in CHARRED_BRANCHES:
        d = roblox_dir((0, turn, 0), roblox_dir((0, 0, -lean)))
        start = Vector((0, y, 0))
        end = start + d * length
        trunk.append(rod(tuple(start), tuple(end), 0.8, 0.45, verts=8))
        trunk.append(rod(tuple(start + d * length * 0.55), tuple(start + d * length * 0.55 + Vector((0, 0.9, 0)) + d * 0.5), 0.34, 0.14, verts=6))
        embers.append(ball(size, tuple(end), seg=12, rings=6))
    for i, y in enumerate((1.1, 2.0, 2.9, 3.8, 4.7)):
        a = i * 2.4 + 0.5
        r = 0.88 - 0.075 * y
        embers.append(box((0.16, 0.85, 0.12), (r * math.cos(a), y, r * math.sin(a)), rot=(0, math.pi / 2 - a, 0.12), round_=0.04))
    embers += [ball(s, p, seg=6, rings=3) for s, p in ((0.28, (0.8, 8.2, 0.3)), (0.22, (-0.9, 8.8, -0.5)), (0.3, (0.3, 9.4, 0.8)), (0.2, (1.4, 7.6, -1.0)))]
    g.add("Trunk", trunk, TRUNK)
    g.add("TrunkDark", [rod(polar(0.85, i * math.pi / 3, 0.5), polar(0.4, i * math.pi / 3 + 0.2, 5.9), 0.3, 0.18, verts=5) for i in range(6)], TRUNK_DARK)
    g.add("Ember", embers, EMBER)
    g.add("Obsidian", [rod(polar(2.0 + 0.3 * (i % 2), 0.5 + i * 1.05, 0), polar(2.15 + 0.3 * (i % 2), 0.6 + i * 1.05, 0.7 + 0.35 * (i % 3)), 0.5, 0.0, verts=4) for i in range(6)], OBSIDIAN)


CRYSTAL_SHARDS = (
    ((0, 3.4, 0), (0, 0, 0), 1.7, 4.0),
    ((0.5, 3.2, 0.2), (0, 0, -0.65), 1.15, 3.0),
    ((-0.5, 3.4, -0.2), (0.2, 0, 0.7), 1.0, 2.6),
    ((0, 3.2, -0.5), (-0.7, 0, 0), 0.9, 2.2),
)


def crystal():
    g = Group("crystal")
    g.add("Trunk", [rod((0, 0.3, 0), (0, 3.9, 0), 1.3, 1.0, verts=8), disc(2.3, 0, 0.45, verts=8, round_=0.06)] + roots(4, 0.8, 1.7, height=0.8, verts=6), TRUNK)
    bodies, tips = [], []
    shards = list(CRYSTAL_SHARDS)
    # Petits éclats au pied et autour, qui s'écartent du tronc.
    for i in range(7):
        a = i * 2 * math.pi / 7 + 0.3
        shards.append((polar(1.1, a, 0.5), (0.5 * math.sin(a), 0, -0.5 * math.cos(a)) if False else (math.sin(a) * 0.55, 0, -math.cos(a) * 0.55), 0.55 + 0.1 * (i % 3), 1.3 + 0.3 * (i % 3)))
    for foot, angles, width, height in shards:
        d = roblox_dir(angles)
        a = Vector(foot)
        b = a + d * height
        bodies.append(rod(tuple(a), tuple(b), width * 1.1, width * 1.15, verts=6))
        tips.append(rod(tuple(b), tuple(b + d * width * 0.9), width * 1.15, 0.03, verts=6))
    # Trois éclats qui flottent.
    for p, s in (((2.2, 7.3, -1.3), 0.5), ((-2.4, 7.9, 0.8), 0.42), ((0.9, 9.3, 1.2), 0.36)):
        bodies.append(rod(p, (p[0], p[1] + s * 1.6, p[2]), s, s * 1.1, verts=6))
        tips.append(rod((p[0], p[1] + s * 1.6, p[2]), (p[0], p[1] + s * 2.4, p[2]), s * 1.1, 0.03, verts=6))
    g.add("Foliage", bodies, FOLIAGE, smooth=False)
    g.add("FoliageLight", tips, FOLIAGE_LIGHT, smooth=False)


def void():
    g = Group("void")
    purple, dark = c(58, 34, 98), c(40, 22, 72)
    g.add("Trunk", [rod((0, 0.3, 0), (0, 2.4, 0), 1.7, 1.45, verts=12), ball(1.45, (0, 2.4, 0), seg=12, rings=6), rod((0, 2.4, 0), (0.2, 4.0, 0), 1.45, 1.2, verts=12),
                    rod((0.2, 4.0, 0), (0, 5.4, 0), 1.2, 1.05, verts=12), disc(2.5, 0, 0.45, verts=16, round_=0.1)] + roots(5, 1.0, 2.1), purple)
    g.add("TrunkDark", [ring(1.8, 0.16, (0, 1.2, 0), seg=16, mseg=5), ring(1.4, 0.15, (0.1, 3.2, 0), seg=16, mseg=5)], dark)
    g.add("Night", [*cloud((0, 6.3, 0), 4.6, puffs=4), ball(2.4, (0.3, 8.1, -0.2), seg=10, rings=5)], c(32, 22, 66))
    g.add("Deep", [*cloud((1.7, 5.2, 0.6), 3.1, puffs=2), *cloud((-1.6, 5.6, -0.8), 2.8, puffs=2), ball(2.3, (0, 4.9, -2.0), seg=10, rings=5), ball(2.1, (-1.2, 4.9, 1.9), seg=10, rings=5)], c(58, 38, 112))
    stars = [(1.1, 8.3, 1.1), (-2.1, 6.8, 0.8), (0.3, 6.4, -2.55), (2.7, 6.1, 1.4), (-0.4, 5.8, 2.5), (-0.9, 8.4, -0.9)]
    runes = [(0.0, 1.5, 0.82), (0.3, 3.0, 0.7), (-0.2, 4.4, 0.58)]
    g.add("Star", [ball(0.55, s, seg=8, rings=4) for s in stars] + [ball(0.22, r, seg=6, rings=3) for r in runes], c(255, 244, 190))
    # L'anneau, à plat à la hauteur de la cime : le jeu le penche et le fait tourner.
    pieces, radius, count = [], 3.9, 14
    for i in range(count):
        a = i * 2 * math.pi / count
        pieces.append(box((2 * math.pi * radius / count * 0.78, 0.2, 0.34), (math.sin(a) * radius, 6.2, -math.cos(a) * radius), rot=(0, -a, 0), round_=0))
    g.add("Ring", pieces, c(205, 125, 255))
    # Les deux petites planètes, à plat à la hauteur de l'orbite.
    g.add("Planet1", [ball(1.15, (3.7, 7.6, 0), seg=14, rings=7)], c(255, 160, 80))
    g.add("Planet2", [ball(0.85, (-3.7, 7.6, 0), seg=12, rings=6)], c(90, 230, 235))


# ---------------------------------------------------------------------------------------------
# Les arbres à thème (planètes 6 à 10). Rôles propres : Detail et DetailAlt (couleurs de la planète),
# Cream (blanc cassé), TileDark (couleur sombre du sol), Glow (feuillage éclairé), Star (étincelles).
CREAM = c(255, 250, 238)


def lollipop():
    """Bonbons : une grande sucette à spirale, et deux petites autour."""
    g = Group("lollipop")
    trunk, foliage, cream, detail, detail_alt, sugar = [], [], [], [], [], []
    # Pied : un petit socle rond, puis les bâtons.
    trunk.append(disc(2.2, 0, 0.4, verts=16, round_=0.1))
    for x, top, role in ((0, 6.0, "big"), (2.2, 2.6, "alt"), (-2.2, 3.4, "detail")):
        trunk.append(rod((x, 0.3, 0), (x, top, 0), 0.5, 0.42, verts=10))
        # Le disque de bonbon, debout dans le plan XY.
        d = 4.6 if role == "big" else 2.0
        bucket = {"big": foliage, "alt": detail, "detail": detail_alt}[role]
        bucket.append(rod((x, top, -0.38), (x, top, 0.38), d, d, verts=24, round_=0.05))
        cream.append(rod((x, top, -0.46), (x, top, 0.46), d * 0.68, d * 0.68, verts=24, round_=0.05))
        bucket.append(rod((x, top, -0.52), (x, top, 0.52), d * 0.36, d * 0.36, verts=20, round_=0.05))
        cream.append(rod((x, top, -0.58), (x, top, 0.58), d * 0.1, d * 0.1, verts=12, round_=0.04))
        # Le bord du bonbon, en boudin.
        cream.append(ring(d * 0.99, 0.2 if role == "big" else 0.14, (x, top, 0), axis="z", seg=28, mseg=6))
    # Un nœud de ruban sur le grand bâton.
    detail.append(ball(0.9, (0.6, 2.3, 0.0), scl=(1, 0.7, 0.5), seg=10, rings=5))
    detail.append(ball(0.9, (-0.6, 2.3, 0.0), scl=(1, 0.7, 0.5), seg=10, rings=5))
    detail_alt.append(ball(0.5, (0, 2.3, 0.1), seg=8, rings=4))
    # Du sucre au pied.
    for i in range(9):
        a = i * 0.9 + 0.3
        sugar.append(ball(0.34 + 0.08 * (i % 3), polar(1.9 + 0.5 * (i % 3), a, 0.12), seg=6, rings=3))
    g.add("Trunk", trunk, TRUNK)
    g.add("Foliage", foliage, FOLIAGE)
    g.add("Cream", cream + sugar, CREAM)
    g.add("Detail", detail, c(255, 140, 190))
    g.add("DetailAlt", detail_alt, c(120, 200, 255))


def toadstool():
    """Champignons : un grand champignon à pois et deux petits à son pied."""
    g = Group("toadstool")
    trunk, dark, foliage, dots, light = [], [], [], [], []
    trunk.append(disc(2.4, 0, 0.4, verts=16, round_=0.1))
    dot_dirs = ((0.45, 0.85, 0.3), (-0.6, 0.75, 0.25), (-0.15, 0.65, -0.75), (0.8, 0.35, -0.5), (-0.35, 0.35, 0.87), (0.1, 0.95, 0.1))
    for x, z, stem, width, height in ((0, 0, 6.2, 6.4, 3.4), (2.4, 0.8, 1.8, 2.3, 1.3), (-2.3, -0.9, 2.6, 2.0, 1.15)):
        w = width * 0.23
        trunk.append(rod((x, 0.2, z), (x, stem, z), w * 1.35, w * 0.95, verts=12))
        # Le chapeau (un dôme aplati) et ses lamelles dessous.
        foliage.append(ball(width, (x, stem, z), scl=(1, height / width, 1), seg=18, rings=9))
        dark.append(rod((x, stem - 0.12, z), (x, stem + 0.05, z), width * 0.9, width * 0.92, verts=20))
        dark.append(ring(w * 2.1, w * 0.45, (x, stem * 0.7, z), seg=14, mseg=5))
        for dx, dy, dz in dot_dirs:
            n = math.sqrt(dx * dx + dy * dy + dz * dz)
            ux, uy, uz = dx / n, dy / n, dz / n
            dots.append(ball(width * 0.15, (x + ux * width * 0.5 * 0.96, stem + uy * height * 0.5 * 0.96, z + uz * width * 0.5 * 0.96), seg=8, rings=4))
        light.append(ball(width * 0.45, (x - width * 0.2, stem + height * 0.42, z + width * 0.1), scl=(1, 0.3, 1), seg=8, rings=4))
    g.add("Trunk", trunk, TRUNK)
    g.add("TrunkDark", dark, TRUNK_DARK)
    g.add("Foliage", foliage, FOLIAGE)
    g.add("Cream", dots, CREAM)
    g.add("FoliageLight", light, FOLIAGE_LIGHT)
    # Brins d'herbe et petites mousses au pied.
    g.add("FoliageDark", tufts(10, 2.7, height=0.6, phase=0.2), FOLIAGE_DARK)


SHEAF_SPIKES = (
    (0.0, 0.0, 1.7, 5.8),
    (0.0, 0.6, 1.2, 4.6),
    (2.1, 0.65, 1.1, 4.4),
    (4.2, 0.6, 1.1, 4.2),
    (1.05, 1.05, 0.8, 2.9),
    (3.15, 1.05, 0.8, 3.0),
    (5.25, 1.05, 0.8, 2.7),
)


def sheaf():
    """Cristal : une gerbe de grandes pointes sur un tronc court."""
    g = Group("sheaf")
    g.add("Trunk", [rod((0, 0.3, 0), (0, 1.8, 0), 2.2, 1.8, verts=8), disc(2.8, 0, 0.45, verts=8, round_=0.06)] + roots(4, 1.0, 1.9, height=0.7, verts=6), TRUNK)
    blue_b, blue_t, pink_b, pink_t = [], [], [], []
    for index, (turn, lean, width, height) in enumerate(SHEAF_SPIKES):
        d = roblox_dir((0, turn, 0), roblox_dir((0, 0, -lean)))
        a = Vector((0, 1.4, 0))
        b = a + d * height
        body = rod(tuple(a), tuple(b), width * 1.1, width * 1.15, verts=6)
        tip = rod(tuple(b), tuple(b + d * width * 1.0), width * 1.15, 0.03, verts=6)
        (pink_b if index % 2 == 0 else blue_b).append(body)
        (pink_t if index % 2 == 0 else blue_t).append(tip)
    # Petits éclats au pied et trois qui flottent.
    for i in range(6):
        ang = i * 2 * math.pi / 6 + 0.4
        a = Vector(polar(1.7, ang, 0.2))
        d = roblox_dir((math.sin(ang) * 0.5, 0, -math.cos(ang) * 0.5))
        h = 1.2 + 0.3 * (i % 3)
        b = a + d * h
        blue_b.append(rod(tuple(a), tuple(b), 0.5, 0.55, verts=6))
        blue_t.append(rod(tuple(b), tuple(b + d * 0.5), 0.55, 0.03, verts=6))
    for p, s in (((2.6, 7.4, -1.0), 0.5), ((-2.5, 7.7, 0.9), 0.42), ((0.8, 9.2, 1.3), 0.36)):
        pink_b.append(rod(p, (p[0], p[1] + s * 1.6, p[2]), s, s * 1.1, verts=6))
        pink_t.append(rod((p[0], p[1] + s * 1.6, p[2]), (p[0], p[1] + s * 2.4, p[2]), s * 1.1, 0.03, verts=6))
    g.add("Foliage", blue_b, FOLIAGE, smooth=False)
    g.add("FoliageLight", blue_t, FOLIAGE_LIGHT, smooth=False)
    g.add("Detail", pink_b, c(255, 140, 210), smooth=False)
    g.add("DetailAlt", pink_t, c(255, 210, 235), smooth=False)


def cloudtree():
    """Nuages : un tronc fin qui zigzague, coiffé de touffes de nuage dorées par en dessous."""
    g = Group("cloudtree")
    trunk = [disc(2.0, 0, 0.35, verts=16, round_=0.1)]
    x = y = 0.0
    theta = 0.0
    for bend in (0.25, -0.35, 0.2):
        theta += bend
        nx, ny = x - math.sin(theta) * 2.2, y + math.cos(theta) * 2.2
        trunk.append(rod((x, y, 0), (nx, ny, 0), 0.78, 0.66, verts=10))
        trunk.append(ball(0.72, (nx, ny, 0), seg=10, rings=5))
        x, y = nx, ny
    puffs = ((0, 1.2, 0, 4.2), (2, 0.6, 0.6, 3.0), (-2, 0.7, -0.4, 3.2), (0.4, 0.5, 1.9, 2.8), (-0.3, 0.6, -1.9, 2.8), (0.6, 2.4, -0.3, 2.4))
    foliage = []
    for dx, dy, dz, size in puffs:
        foliage += cloud((x + dx, y + dy, dz), size, puffs=4, seg=12, rings=6)
    glow = [ball(2.0, (x + 1.2, y - 0.4, -0.6), seg=10, rings=5), ball(2.0, (x - 1.0, y - 0.3, 0.9), seg=10, rings=5), ball(1.6, (x + 0.1, y - 0.5, 1.1), seg=10, rings=5)]
    light = [ball(1.1, (x + 0.2, y + 3.0, -0.2), seg=8, rings=4), ball(0.9, (x - 1.4, y + 1.9, 1.0), seg=8, rings=4), ball(0.8, (x + 1.8, y + 1.9, -1.0), seg=8, rings=4)]
    stars = [ball(0.22, p, seg=6, rings=3) for p in ((x + 2.4, y + 2.6, 1.3), (x - 2.7, y + 2.2, -0.8), (x - 0.6, y + 4.0, 1.0), (x + 1.2, y - 1.6, 1.4))]
    g.add("Trunk", trunk, TRUNK)
    g.add("Foliage", foliage, FOLIAGE)
    g.add("Detail", glow, c(255, 200, 140))
    g.add("FoliageLight", light, FOLIAGE_LIGHT)
    g.add("Star", stars, c(255, 244, 190))
    print("cloudtree top", x, y)


def cubestack():
    """Jouets : une tour de cubes à jouer un peu de travers, une boule au sommet."""
    g = Group("cubestack")
    shapes = {"Trunk": [], "Foliage": [], "TileDark": [], "Cream": []}
    order = ("Trunk", "Foliage", "TileDark", "Foliage")
    y = 0.0
    top_x = 0.0
    for index, (w, x, turn) in enumerate(((2.4, 0.0, 0.1), (2.1, 0.5, -0.2), (1.8, -0.4, 0.25), (1.5, 0.2, -0.1))):
        center = (x, y + w / 2, 0)
        shapes[order[index]].append(box((w, w, w), center, rot=(0, turn, 0), round_=0.14))
        for side in (1, -1):
            off = side * (w / 2 + 0.02)
            shapes["Cream"].append(box((w * 0.6, w * 0.6, 0.1), (x + off * math.sin(turn), y + w / 2, off * math.cos(turn)), rot=(0, turn, 0), round_=0.05))
        y += w
        top_x = x
    g.add("Trunk", shapes["Trunk"], TRUNK)
    g.add("Foliage", shapes["Foliage"] + [rod((top_x - 0.35, y, 0), (top_x - 0.35, y + 0.18, 0), 0.5, 0.5, verts=10), rod((top_x + 0.35, y, 0), (top_x + 0.35, y + 0.18, 0), 0.5, 0.5, verts=10)], FOLIAGE)
    g.add("TileDark", shapes["TileDark"], c(110, 90, 200))
    g.add("Cream", shapes["Cream"], CREAM)
    g.add("DetailAlt", [ball(1.4, (top_x, y + 0.6, 0), seg=12, rings=6)], c(255, 160, 90))


def fruit():
    """Le fruit accroché aux arbres (repère : son centre)."""
    g = Group("fruit")
    g.add("Fruit", [ball(0.9, (0, 0, 0), scl=(1, 0.92, 1), seg=16, rings=8), ball(0.5, (0.22, -0.28, 0.2), scl=(1, 0.8, 1), seg=10, rings=5)], c(255, 90, 80))
    g.add("Stem", [rod((0, 0.36, 0), (0.05, 0.66, 0), 0.1, 0.07, verts=6)], c(110, 72, 42))
    g.add("FruitLeaf", [ball(0.34, (0.2, 0.6, 0), scl=(1, 0.25, 0.55), seg=8, rings=4)], c(90, 170, 60))
    g.add("Shine", [ball(0.2, (-0.3, 0.22, 0.28), scl=(1, 1.4, 0.6), seg=8, rings=4)], c(255, 255, 255))


def main():
    reset()
    for build in (leafy, cactus, pine, charred, crystal, void, lollipop, toadstool, sheaf, cloudtree, cubestack, fruit):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "trees.glb"))
    showcase(os.path.join(out, "trees_preview.png"), columns=4, spacing=11.0, width=2200, height=1250)


if __name__ == "__main__":
    main()
