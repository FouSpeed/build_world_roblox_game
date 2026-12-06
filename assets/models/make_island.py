# Le décor de l'île commune, modélisé par Blender (sans texture : le serveur donne les couleurs
# de chaque rôle, voir src/server/IslandBuilder.luau). Mêmes proportions que les blocs.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_island.py
# Produit, à côté de ce script : island.glb (envoyé sur Roblox) et island_preview.png.
#
# Objets et rôles :
#   rock1..3   : Rock, RockLight (cailloux) ; environ 3 x 2 x 3 studs à l'échelle 1.
#   portal     : Stone, StoneDark, Rune (traits lumineux), Crystal ; voile 6,6 x 8 laissé libre.
#   ringPortal : Night (anneau), Glow (bord intérieur et perles), centre à 6,2 de haut, rayon 6.
#   stand      : Main, Accent, Gem ; dessus à 3,4 (l'œuf flotte au-dessus).
#   pot        : Stem, Pot, Rim, Soil ; même repère que stand (la graine pousse à 7,6).
#   pedestal   : Stone, StoneDark, Gold ; dessus à 3,4 (la créature record s'y pose).
# Les arbres du bord reprennent l'arbre feuillu de make_trees.py.

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

from blender_kit import P, Group, ball, box, compass, cut_below, disc, export, fix_normals, here, preview, report, reset, ring, rod  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


ROCK, ROCK_LIGHT = c(128, 120, 128), c(165, 158, 165)
STONE, STONE_DARK, RUNE, CRYSTAL = c(180, 150, 240), c(120, 95, 190), c(210, 190, 255), c(90, 255, 220)
NIGHT, GLOW = c(42, 46, 100), c(150, 120, 245)
MAIN, ACCENT = c(245, 242, 230), c(110, 200, 90)
POT, RIM, SOIL = c(196, 104, 62), c(170, 86, 50), c(96, 64, 40)
GOLD = c(240, 196, 60)


def lump(size, center, seed, bumps=0.1, subdiv=3):
    """Un caillou arrondi : une icosphère légèrement bosselée de taille Roblox `size`, posée au sol."""
    rnd = random.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1, location=(0, 0, 0))
    obj = bpy.context.active_object
    sx, sy, sz = size
    for v in obj.data.vertices:
        k = 1 + rnd.uniform(-bumps, bumps)
        x, y, z = v.co  # Blender : z en haut
        # Un dessous un peu aplati, pour bien s'asseoir.
        squash = 0.75 if z < 0 else 1.0
        v.co = (x * k * sx / 2, y * k * sz / 2, z * k * squash * sy / 2)
    obj.location = P(*center)
    return cut_below(obj, 0)


def around(count, radius, make, start=0.0):
    """`make(x, z, angle)` pour `count` points d'un cercle horizontal ; renvoie la liste des objets."""
    out = []
    for i in range(count):
        a = start + i * 2 * math.pi / count
        out.append(make(math.cos(a) * radius, math.sin(a) * radius, a))
    return out


def rock1():
    g = Group("rock1")
    g.add("Rock", [
        lump((3.2, 2.1, 2.9), (0, 0.75, 0), 1),
        lump((1.7, 1.2, 1.5), (-1.3, 0.35, -0.9), 11, subdiv=2),
    ], ROCK)
    g.add("RockLight", [
        lump((1.1, 0.8, 1.0), (1.7, 0.25, 0.9), 2, subdiv=2),
        lump((0.5, 0.35, 0.5), (2.2, 0.12, -0.5), 12, subdiv=1),
        lump((0.4, 0.3, 0.4), (-0.4, 0.1, 1.9), 13, subdiv=1),
    ], ROCK_LIGHT)


def rock2():
    g = Group("rock2")
    g.add("Rock", [
        lump((2.6, 1.6, 2.4), (-0.5, 0.55, 0.2), 3),
        lump((1.8, 1.3, 1.7), (1.1, 0.45, -0.6), 4),
        lump((1.2, 0.8, 1.1), (-1.9, 0.25, -1.2), 14, subdiv=2),
    ], ROCK)
    g.add("RockLight", [
        lump((0.8, 0.6, 0.7), (-1.6, 0.2, -1.0), 5, subdiv=2),
        lump((0.7, 0.5, 0.8), (0.6, 0.15, 1.4), 6, subdiv=2),
        lump((0.4, 0.3, 0.4), (2.2, 0.1, 0.6), 15, subdiv=1),
    ], ROCK_LIGHT)


def rock3():
    g = Group("rock3")
    g.add("Rock", [
        lump((2.2, 3.0, 2.0), (0, 1.1, 0), 7, bumps=0.13),
        lump((1.3, 1.8, 1.2), (-1.1, 0.7, 0.5), 16, subdiv=2),
    ], ROCK)
    g.add("RockLight", [
        lump((1.3, 0.9, 1.2), (1.4, 0.3, 0.4), 8, subdiv=2),
        lump((0.9, 0.7, 0.9), (-1.2, 0.25, -0.7), 9, subdiv=2),
        lump((0.45, 0.35, 0.45), (0.5, 0.1, -1.5), 17, subdiv=1),
    ], ROCK_LIGHT)


def portal():
    """Le portail d'une planète : colonnes cannelées sur socle mouluré, linteau à clef, cristal flottant."""
    g = Group("portal")
    stone, dark, runes = [], [], []
    for x in (-4, 4):
        # Socle à deux marches, moulure en tore, fût cannelé, collier, chapiteau.
        dark.append(box((2.2, 0.5, 2.2), (x, 0.25, 0), round_=0.12))
        dark.append(box((1.8, 0.45, 1.8), (x, 0.72, 0), round_=0.1))
        stone.append(ring(1.75, 0.3, (x, 1.05, 0), seg=24, mseg=6))
        stone.append(rod((x, 0.9, 0), (x, 7.8, 0), 1.3, 1.3, verts=24, round_=0.04))
        # Cannelures : fines nervures sombres le long du fût (huit tout autour).
        for k in range(8):
            a = k * math.pi / 4 + math.pi / 8
            dark.append(rod((x + math.cos(a) * 0.62, 1.6, math.sin(a) * 0.62),
                            (x + math.cos(a) * 0.62, 7.3, math.sin(a) * 0.62), 0.11, 0.11, verts=6))
        stone.append(ring(1.55, 0.25, (x, 1.7, 0), seg=24, mseg=6))
        stone.append(ring(1.55, 0.25, (x, 7.4, 0), seg=24, mseg=6))
        dark.append(rod((x, 7.7, 0), (x, 8.45, 0), 1.3, 2.0, verts=24, round_=0.05))
        dark.append(box((2.1, 0.3, 2.1), (x, 8.55, 0), round_=0.08))
        # Runes en losanges sur les deux faces.
        for z in (-0.68, 0.68):
            runes.append(box((0.2, 3.4, 0.08), (x, 4.4, z), round_=0.03))
            for y in (2.5, 4.4, 6.3):
                runes.append(box((0.5, 0.5, 0.08), (x, y, z), rot=(0, 0, math.radians(45)), round_=0.04))
    stone.append(box((10.4, 1.2, 1.6), (0, 9.3, 0), round_=0.18))
    dark.append(box((11.0, 0.4, 1.9), (0, 10.05, 0), round_=0.1))
    dark.append(box((10.0, 0.25, 1.75), (0, 8.62, 0), round_=0.06))
    # Clef de voûte et deux consoles sous le linteau.
    stone.append(box((1.5, 1.5, 1.8), (0, 9.35, 0), rot=(0, 0, 0), round_=0.15))
    for x in (-3.05, 3.05):
        dark.append(box((0.6, 0.6, 1.4), (x, 8.45, 0), rot=(0, 0, math.radians(45)), round_=0.05))
    # Perles de la corniche.
    for i in range(11):
        x = -4.7 + i * 0.94
        dark.append(ball(0.3, (x, 10.3, -0.8), seg=8, rings=4))
        dark.append(ball(0.3, (x, 10.3, 0.8), seg=8, rings=4))
    runes.append(box((3.6, 0.14, 0.08), (-2.9, 9.3, -0.82), round_=0.03))
    runes.append(box((3.6, 0.14, 0.08), (2.9, 9.3, -0.82), round_=0.03))
    runes.append(box((3.6, 0.14, 0.08), (-2.9, 9.3, 0.82), round_=0.03))
    runes.append(box((3.6, 0.14, 0.08), (2.9, 9.3, 0.82), round_=0.03))
    runes.append(box((0.7, 0.7, 0.08), (0, 9.35, -0.92), rot=(0, 0, math.radians(45)), round_=0.04))
    runes.append(box((0.7, 0.7, 0.08), (0, 9.35, 0.92), rot=(0, 0, math.radians(45)), round_=0.04))
    g.add("Stone", stone, STONE)
    g.add("StoneDark", dark, STONE_DARK)
    g.add("Rune", runes, RUNE)
    # Cristal central à facettes, avec deux éclats qui flottent de chaque côté.
    crystal = [
        rod((0, 10.3, 0), (0, 11.0, 0), 0.35, 1.0, verts=6),
        rod((0, 11.0, 0), (0, 11.7, 0), 1.0, 0.05, verts=6),
    ]
    for x, y, s in ((-1.7, 11.0, 0.7), (1.7, 11.3, 0.55)):
        crystal.append(rod((x, y - 0.35 * s, 0), (x, y + 0.2 * s, 0), 0.7 * s, 0.7 * s, verts=6))
        crystal.append(rod((x, y + 0.2 * s, 0), (x, y + 0.8 * s, 0), 0.7 * s, 0.04, verts=6))
        crystal.append(rod((x, y - 0.35 * s, 0), (x, y - 0.8 * s, 0), 0.7 * s, 0.04, verts=6))
    g.add("Crystal", crystal, CRYSTAL, smooth=False)


def ring_portal():
    """L'anneau de l'observatoire : debout, face à -Z, centre à 6,2 de haut, nervuré, sur un socle à pieds."""
    g = Group("ringPortal")
    middle = (0, 6.2, 0)
    night = [
        ring(12.0, 1.5, middle, axis="z", seg=64, mseg=12),
        box((4.6, 0.7, 2.6), (0, 0.15, 0), round_=0.2),
        box((3.2, 0.5, 2.2), (0, 0.65, 0), round_=0.15),
        box((1.6, 1.0, 1.6), (0, 1.1, 0), round_=0.12),
    ]
    # Nervures : vingt-quatre petits blocs sur le tour de l'anneau, de chaque côté.
    for i in range(24):
        a = i * math.pi / 12
        x, y = math.cos(a) * 6.0, 6.2 + math.sin(a) * 6.0
        for z in (-0.62, 0.62):
            night.append(box((0.45, 1.3, 0.4), (x, y, z), rot=(0, 0, a + math.pi / 2), round_=0.08))
    g.add("Night", night, NIGHT)
    glow = [ring(10.3, 0.45, middle, axis="z", seg=64, mseg=8)]
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        x, y = math.cos(a) * 6.0, 6.2 + math.sin(a) * 6.0
        for z in (-0.78, 0.78):
            glow.append(ball(0.5, (x, y, z), seg=10, rings=5))
        # Un fin liseré lumineux entre les perles.
        for z in (-0.78, 0.78):
            glow.append(ball(0.2, (math.cos(a + math.pi / 8) * 6.0, 6.2 + math.sin(a + math.pi / 8) * 6.0, z),
                             seg=6, rings=3))
    glow.append(box((2.0, 0.12, 2.3), (0, 0.78, 0), round_=0.03))
    g.add("Glow", glow, GLOW)


def stand():
    """Le socle des œufs et des graines : sa colonne porte la couleur du tirage."""
    g = Group("stand")
    accent = [
        disc(5.5, 0, 0.6, verts=28, round_=0.14),
        disc(4.6, 0.6, 0.4, verts=28, round_=0.12),
        disc(4.4, 3.0, 0.4, verts=28, round_=0.12),
        ring(3.75, 0.3, (0, 1.95, 0), seg=28, mseg=8),
        ring(4.2, 0.22, (0, 3.2, 0), seg=28, mseg=6),
    ]
    # Perles sur le bord de la marche du bas et de la table du haut.
    accent += around(14, 2.5, lambda x, z, a: ball(0.34, (x, 0.5, z), seg=8, rings=4))
    accent += around(16, 2.12, lambda x, z, a: ball(0.26, (x, 3.4, z), seg=8, rings=4))
    g.add("Accent", accent, ACCENT)
    main = [rod((0, 0.95, 0), (0, 3.05, 0), 3.6, 3.2, verts=28)]
    # Cannelures en relief sur la colonne.
    main += around(12, 1.75, lambda x, z, a: rod((x, 1.2, z), (x, 2.85, z), 0.2, 0.2, verts=5))
    g.add("Main", main, MAIN)
    gems = []
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        gx, gz = math.cos(a) * 1.9, math.sin(a) * 1.9
        gems.append(ball(0.7, (gx, 1.95, gz), scl=(1, 1.3, 1), seg=8, rings=5))
    g.add("Gem", gems, ACCENT, smooth=False)


def pot():
    """Le pot géant posé sur le socle (même repère), avec sa terre, sa lèvre perlée et deux jeunes feuilles."""
    g = Group("pot")
    stem = [rod((0, 3.35, 0), (0, 4.35, 0), 1.3, 1.0, verts=24)]
    # Deux petites feuilles qui sortent de la terre.
    for sx in (-1, 1):
        stem.append(ball(1.1, (sx * 0.95, 6.9, 0.15), scl=(1, 0.28, 0.6), seg=12, rings=6))
        stem.append(rod((0, 6.6, 0), (sx * 0.6, 6.85, 0.1), 0.18, 0.12, verts=6))
    g.add("Stem", stem, ACCENT)
    pot_parts = [
        rod((0, 4.2, 0), (0, 6.55, 0), 2.5, 3.3, verts=40, round_=0.05),
        disc(2.1, 4.1, 0.25, verts=32, round_=0.06),
        ring(2.9, 0.22, (0, 4.9, 0), seg=40, mseg=6),
        ring(3.1, 0.22, (0, 5.6, 0), seg=40, mseg=6),
    ]
    # Côtes verticales du pot.
    for k in range(20):
        a = k * math.pi / 10
        r1, r2 = 1.3, 1.65
        pot_parts.append(rod((math.cos(a) * r1, 4.4, math.sin(a) * r1), (math.cos(a) * r2, 6.3, math.sin(a) * r2),
                             0.14, 0.14, verts=6))
    g.add("Pot", pot_parts, POT)
    rim = [ring(3.35, 0.45, (0, 6.6, 0), seg=48, mseg=10)]
    rim += around(24, 1.675, lambda x, z, a: ball(0.2, (x, 6.88, z), seg=6, rings=3))
    g.add("Rim", rim, RIM)
    soil = [ball(3.0, (0, 6.55, 0), scl=(1, 0.18, 1), seg=28, rings=10)]
    rnd = random.Random(21)
    for _ in range(8):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0.5, 1.2)
        soil.append(ball(0.35, (math.cos(a) * r, 6.58, math.sin(a) * r), scl=(1, 0.6, 1), seg=6, rings=3))
    g.add("Soil", soil, SOIL)


def pedestal():
    """Le socle d'une statue du jardin des records : fût cannelé, frise dorée, perles."""
    g = Group("pedestal")
    dark = [
        disc(4.6, 0, 0.5, verts=28, round_=0.12),
        disc(4.0, 2.55, 0.45, verts=28, round_=0.12),
        disc(5.0, 0, 0.18, verts=28, round_=0.05),
    ]
    g.add("StoneDark", dark, STONE_DARK)
    stone = [rod((0, 0.45, 0), (0, 2.6, 0), 3.4, 3.1, verts=28)]
    stone += around(12, 1.62, lambda x, z, a: rod((x, 0.9, z), (x, 2.4, z), 0.2, 0.2, verts=5))
    g.add("Stone", stone, STONE)
    gold = [
        disc(4.6, 3.0, 0.4, verts=28, round_=0.12),
        ring(3.45, 0.22, (0, 1.0, 0), seg=28, mseg=6),
        ring(3.2, 0.2, (0, 2.45, 0), seg=28, mseg=6),
    ]
    gold += around(14, 2.1, lambda x, z, a: ball(0.3, (x, 3.45, z), seg=8, rings=4))
    g.add("Gold", gold, GOLD)


def main():
    reset()
    for build in (rock1, rock2, rock3, portal, ring_portal, stand, pot, pedestal):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "island.glb"))
    preview(os.path.join(out, "island_preview.png"), columns=4, spacing=14.0, ortho=46.0)


main()
