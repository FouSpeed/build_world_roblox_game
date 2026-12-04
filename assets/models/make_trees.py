# Les arbres des planètes, modélisés par Blender (sans texture : le jeu donne les couleurs,
# dont celles de la planète et de la rareté). Mêmes proportions que les arbres en blocs
# (src/client/World/Models.luau) : 9 studs de haut, 4 de rayon, à l'échelle 1.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_trees.py
# Produit, à côté de ce script : trees.glb (envoyé sur Roblox) et trees_preview.png.
#
# Rôles : Trunk (tronc), Foliage / FoliageDark / FoliageLight (feuillage, teinté par la rareté),
# Snow, Ember (braises), et pour l'arbre du vide : Night, Deep, Star, Ring (anneau qui tourne),
# Planet1 et Planet2 (en orbite). Le fruit : Fruit (couleur de la rareté), Stem, FruitLeaf.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from mathutils import Matrix, Vector  # noqa: E402

from blender_kit import Group, ball, box, compass, export, fix_normals, here, preview, report, reset, rod  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


TRUNK, FOLIAGE, FOLIAGE_DARK, FOLIAGE_LIGHT = c(120, 80, 50), c(90, 180, 70), c(70, 150, 55), c(170, 230, 150)
SNOW, EMBER = c(250, 253, 255), c(255, 120, 40)


def roblox_dir(angles, v=(0, 1, 0)):
    """La direction v tournée comme par CFrame.Angles(rx, ry, rz) de Roblox."""
    rx, ry, rz = angles
    m = Matrix.Rotation(rx, 3, "X") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rz, 3, "Z")
    return m @ Vector(v)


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
    g.add("Trunk", [
        rod((0, 0, 0), (0, 5.6, 0), 1.5, 1.05, verts=10),
        rod((0, 0, 0), (0, 0.7, 0), 2.1, 1.5, verts=10),
        rod((0, 3.8, 0), (1.5, 5.0, 0.5), 0.55, 0.35, verts=7),
        rod((0, 4.2, 0), (-1.4, 5.3, -0.7), 0.5, 0.3, verts=7),
    ], TRUNK)
    g.add("Foliage", cloud((0, 6.4, 0), 4.6, puffs=4), FOLIAGE)
    g.add("FoliageDark", [
        *cloud((1.8, 5.2, 0.6), 3.1, puffs=2),
        *cloud((-1.7, 5.6, -0.8), 2.8, puffs=2),
    ], FOLIAGE_DARK)


def cactus():
    g = Group("cactus")
    body = [
        rod((0, 0, 0), (0, 7.2, 0), 1.9, verts=8),
        ball(1.9, (0, 7.2, 0), seg=8, rings=6),
    ]
    for side, y, height in ((1, 3.4, 2.6), (-1, 4.6, 2.0)):
        x = side * 2.3
        body += [
            rod((0, y, 0), (x, y, 0), 1.2, verts=8),
            ball(1.2, (x, y, 0), seg=8, rings=6),
            rod((x, y, 0), (x, y + height, 0), 1.2, verts=8),
            ball(1.2, (x, y + height, 0), seg=8, rings=6),
        ]
    g.add("Foliage", body, FOLIAGE)
    # Une butte de sable clair au pied.
    g.add("FoliageLight", [ball(2.8, (0, 0, 0), scl=(1, 0.35, 1), seg=12, rings=6)], FOLIAGE_LIGHT)


def pine():
    g = Group("pine")
    g.add("Trunk", [rod((0, 0, 0), (0, 2.6, 0), 1.2, 0.9, verts=8)], TRUNK)
    foliage, snow = [], []
    for y, width in ((2.2, 5.8), (3.8, 4.6), (5.3, 3.3)):
        foliage.append(rod((0, y, 0), (0, y + 1.95, 0), width, width * 0.3, verts=14))
        snow.append(rod((0, y + 1.0, 0), (0, y + 1.97, 0), width * 0.62 + 0.12, width * 0.28, verts=14))
    snow.append(ball(1.1, (0, 7.45, 0), seg=10, rings=5))
    g.add("Foliage", foliage, FOLIAGE)
    g.add("Snow", snow, SNOW)


CHARRED_BRANCHES = (
    (3.2, 0.0, 0.95, 3.2, 1.25),
    (4.1, 2.4, 0.8, 3.0, 1.1),
    (4.9, 4.4, 0.7, 2.6, 0.95),
)


def charred():
    g = Group("charred")
    trunk = [rod((0, 0, 0), (0, 6.3, 0), 1.7, 0.9, verts=8), rod((0, 0, 0), (0, 0.6, 0), 2.3, 1.7, verts=8)]
    embers = [ball(1.4, (0, 6.4, 0), seg=12, rings=6)]
    for y, turn, lean, length, size in CHARRED_BRANCHES:
        d = roblox_dir((0, turn, 0), roblox_dir((0, 0, -lean)))
        start = Vector((0, y, 0))
        end = start + d * length
        trunk.append(rod(tuple(start), tuple(end), 0.8, 0.45, verts=7))
        embers.append(ball(size, tuple(end), seg=12, rings=6))
    # Deux fentes rougeoyantes dans l'écorce.
    embers += [box((0.25, 1.1, 0.2), (0.2, 2.0, 0.78), rot=(0, 0, 0.15), round_=0.05),
               box((0.2, 0.8, 0.2), (-0.62, 3.6, 0.4), rot=(0, 1.0, -0.2), round_=0.05)]
    g.add("Trunk", trunk, TRUNK)
    g.add("Ember", embers, EMBER)


CRYSTAL_SHARDS = (
    ((0, 3.4, 0), (0, 0, 0), 1.7, 4.0),
    ((0.5, 3.2, 0.2), (0, 0, -0.65), 1.15, 3.0),
    ((-0.5, 3.4, -0.2), (0.2, 0, 0.7), 1.0, 2.6),
    ((0, 3.2, -0.5), (-0.7, 0, 0), 0.9, 2.2),
)


def crystal():
    g = Group("crystal")
    g.add("Trunk", [rod((0, 0, 0), (0, 3.9, 0), 1.3, 1.0, verts=8)], TRUNK)
    bodies, tips = [], []
    for foot, angles, width, height in CRYSTAL_SHARDS:
        d = roblox_dir(angles)
        a = Vector(foot)
        b = a + d * height
        bodies.append(rod(tuple(a), tuple(b), width * 1.1, width * 1.15, verts=6))
        tips.append(rod(tuple(b), tuple(b + d * width * 0.9), width * 1.15, 0.03, verts=6))
    g.add("Foliage", bodies, FOLIAGE, smooth=False)
    g.add("FoliageLight", tips, FOLIAGE_LIGHT, smooth=False)


def void():
    g = Group("void")
    g.add("Trunk", [rod((0, 0, 0), (0, 5.4, 0), 1.5, 1.05, verts=10), rod((0, 0, 0), (0, 0.7, 0), 2.1, 1.5, verts=10)], c(58, 34, 98))
    g.add("Night", cloud((0, 6.3, 0), 4.6, puffs=4), c(32, 22, 66))
    g.add("Deep", [*cloud((1.7, 5.2, 0.6), 3.1, puffs=2), *cloud((-1.6, 5.6, -0.8), 2.8, puffs=2)], c(58, 38, 112))
    stars = [(1.1, 8.3, 1.1), (-2.1, 6.8, 0.8), (0.3, 6.4, -2.55), (2.7, 6.1, 1.4), (-0.4, 5.8, 2.5), (-0.9, 8.4, -0.9)]
    g.add("Star", [ball(0.55, s, seg=8, rings=4) for s in stars], c(255, 244, 190))
    # L'anneau, à plat à la hauteur de la cime : le jeu le penche et le fait tourner.
    pieces, radius, count = [], 3.9, 14
    for i in range(count):
        a = i * 2 * math.pi / count
        pieces.append(box((2 * math.pi * radius / count * 0.78, 0.2, 0.34), (math.sin(a) * radius, 6.2, -math.cos(a) * radius), rot=(0, -a, 0), round_=0))
    g.add("Ring", pieces, c(205, 125, 255))
    # Les deux petites planètes, à plat à la hauteur de l'orbite.
    g.add("Planet1", [ball(1.15, (3.7, 7.6, 0), seg=14, rings=7)], c(255, 160, 80))
    g.add("Planet2", [ball(0.85, (-3.7, 7.6, 0), seg=12, rings=6)], c(90, 230, 235))


def fruit():
    """Le fruit accroché aux arbres (repère : son centre)."""
    g = Group("fruit")
    g.add("Fruit", [ball(0.9, (0, 0, 0), scl=(1, 0.92, 1), seg=12, rings=6)], c(255, 90, 80))
    g.add("Stem", [rod((0, 0.36, 0), (0.05, 0.62, 0), 0.08, 0.06, verts=5)], c(110, 72, 42))
    g.add("FruitLeaf", [ball(0.34, (0.17, 0.58, 0), scl=(1, 0.25, 0.55), seg=8, rings=4)], c(90, 170, 60))


def main():
    reset()
    for build in (leafy, cactus, pine, charred, crystal, void, fruit):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "trees.glb"))
    preview(os.path.join(out, "trees_preview.png"), columns=4, spacing=10.0, ortho=34.0)


if __name__ == "__main__":
    main()
