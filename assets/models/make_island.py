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


def lump(size, center, seed, bumps=0.16, subdiv=2):
    """Un caillou facetté : une icosphère bosselée de taille Roblox `size`, posée au sol."""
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


def rock1():
    g = Group("rock1")
    g.add("Rock", [lump((3.2, 2.1, 2.9), (0, 0.75, 0), 1)], ROCK, smooth=False)
    g.add("RockLight", [lump((1.1, 0.8, 1.0), (1.7, 0.25, 0.9), 2, subdiv=1)], ROCK_LIGHT, smooth=False)


def rock2():
    g = Group("rock2")
    g.add("Rock", [
        lump((2.6, 1.6, 2.4), (-0.5, 0.55, 0.2), 3),
        lump((1.8, 1.3, 1.7), (1.1, 0.45, -0.6), 4),
    ], ROCK, smooth=False)
    g.add("RockLight", [
        lump((0.8, 0.6, 0.7), (-1.6, 0.2, -1.0), 5, subdiv=1),
        lump((0.7, 0.5, 0.8), (0.6, 0.15, 1.4), 6, subdiv=1),
    ], ROCK_LIGHT, smooth=False)


def rock3():
    g = Group("rock3")
    g.add("Rock", [lump((2.2, 3.0, 2.0), (0, 1.1, 0), 7, bumps=0.2)], ROCK, smooth=False)
    g.add("RockLight", [
        lump((1.3, 0.9, 1.2), (1.4, 0.3, 0.4), 8, subdiv=1),
        lump((0.9, 0.7, 0.9), (-1.2, 0.25, -0.7), 9, subdiv=1),
    ], ROCK_LIGHT, smooth=False)


def portal():
    """Le portail d'une planète : deux colonnes de pierre et un linteau, un cristal au sommet."""
    g = Group("portal")
    stone, dark, runes = [], [], []
    for x in (-4, 4):
        dark.append(box((2.0, 0.8, 2.0), (x, 0.4, 0), round_=0.12))
        stone.append(box((1.3, 7.3, 1.3), (x, 4.45, 0), round_=0.1))
        dark.append(box((1.8, 0.6, 1.8), (x, 8.4, 0), round_=0.1))
        for z in (-0.66, 0.66):
            runes.append(box((0.18, 4.6, 0.08), (x, 4.6, z), round_=0.03))
            runes.append(box((0.6, 0.18, 0.08), (x, 6.0, z), round_=0.03))
            runes.append(box((0.6, 0.18, 0.08), (x, 3.2, z), round_=0.03))
    stone.append(box((10.4, 1.2, 1.6), (0, 9.3, 0), round_=0.15))
    dark.append(box((11.0, 0.4, 1.9), (0, 10.05, 0), round_=0.1))
    # Deux consoles sous le linteau, contre les colonnes.
    for x in (-3.05, 3.05):
        dark.append(box((0.6, 0.6, 1.4), (x, 8.45, 0), rot=(0, 0, math.radians(45)), round_=0.05))
    runes.append(box((7.4, 0.14, 0.08), (0, 9.3, -0.82), round_=0.03))
    runes.append(box((7.4, 0.14, 0.08), (0, 9.3, 0.82), round_=0.03))
    g.add("Stone", stone, STONE)
    g.add("StoneDark", dark, STONE_DARK)
    g.add("Rune", runes, RUNE)
    crystal = [
        rod((0, 10.25, 0), (0, 10.75, 0), 0.25, 0.8, verts=6),
        rod((0, 10.75, 0), (0, 11.35, 0), 0.8, 0.03, verts=6),
    ]
    g.add("Crystal", crystal, CRYSTAL, smooth=False)


def ring_portal():
    """L'anneau de l'observatoire : debout, face à -Z, centre à 6,2 de haut."""
    g = Group("ringPortal")
    middle = (0, 6.2, 0)
    g.add("Night", [
        ring(12.0, 1.5, middle, axis="z", seg=48, mseg=10),
        box((4.2, 0.7, 2.4), (0, 0.15, 0), round_=0.15),
        box((3.0, 0.5, 2.0), (0, 0.6, 0), round_=0.12),
    ], NIGHT)
    glow = [ring(10.3, 0.45, middle, axis="z", seg=48, mseg=6)]
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        x, y = math.cos(a) * 6.0, 6.2 + math.sin(a) * 6.0
        for z in (-0.72, 0.72):
            glow.append(ball(0.42, (x, y, z), seg=8, rings=4))
    g.add("Glow", glow, GLOW)


def stand():
    """Le socle des œufs et des graines : sa colonne porte la couleur du tirage."""
    g = Group("stand")
    g.add("Accent", [
        disc(5.5, 0, 0.6, verts=32, round_=0.12),
        disc(4.6, 0.6, 0.4, verts=32, round_=0.1),
        disc(4.4, 3.0, 0.4, verts=32, round_=0.1),
        ring(3.75, 0.3, (0, 1.95, 0), seg=32, mseg=6),
    ], ACCENT)
    g.add("Main", [rod((0, 0.95, 0), (0, 3.05, 0), 3.6, 3.2, verts=32)], MAIN)
    gems = []
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        gems.append(ball(0.55, (math.cos(a) * 1.85, 1.95, math.sin(a) * 1.85), seg=8, rings=4))
    g.add("Gem", gems, ACCENT, smooth=False)


def pot():
    """Le pot géant posé sur le socle (même repère), avec sa terre."""
    g = Group("pot")
    g.add("Stem", [rod((0, 3.35, 0), (0, 4.35, 0), 1.3, 1.0, verts=16)], ACCENT)
    g.add("Pot", [
        rod((0, 4.2, 0), (0, 6.55, 0), 2.5, 3.3, verts=24),
        disc(2.1, 4.1, 0.25, verts=24, round_=0.05),
    ], POT)
    g.add("Rim", [ring(3.35, 0.45, (0, 6.6, 0), seg=32, mseg=8)], RIM)
    g.add("Soil", [ball(3.0, (0, 6.55, 0), scl=(1, 0.18, 1), seg=20, rings=8)], SOIL)


def pedestal():
    """Le socle d'une statue du jardin des records."""
    g = Group("pedestal")
    g.add("StoneDark", [
        disc(4.6, 0, 0.5, verts=24, round_=0.1),
        disc(4.0, 2.55, 0.45, verts=24, round_=0.1),
    ], STONE_DARK)
    g.add("Stone", [rod((0, 0.45, 0), (0, 2.6, 0), 3.4, 3.1, verts=24)], STONE)
    g.add("Gold", [
        disc(4.6, 3.0, 0.4, verts=24, round_=0.1),
        ring(3.45, 0.22, (0, 1.0, 0), seg=32, mseg=6),
    ], GOLD)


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
