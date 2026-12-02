# La machine offerte de chaque style de planète (la seule machine du jeu depuis la v6), modélisées par Blender (sans texture : le jeu donne les
# couleurs, dont celles de la planète : rôles TileLight, TileDark, Glow, Leaf).
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_machines.py
# Produit, à côté de ce script : machines.glb (envoyé sur Roblox) et machines_preview.png.
# Coordonnées comme dans Roblox (voir blender_kit.py) ; les gueules des fours sont vers +Z, comme
# dans les machines en blocs (src/client/World/Models.luau).

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from blender_kit import Group, P, ball, box, compass, cut_below, disc, export, fix_normals, here, preview, report, reset, ring, rod  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


WOOD, DARK_WOOD = c(166, 112, 62), c(110, 72, 42)
METAL, DARK = c(110, 122, 142), c(52, 42, 38)
ORANGE = c(240, 140, 40)
TILE_LIGHT, TILE_DARK, LEAF, GLOW = c(225, 200, 150), c(60, 90, 140), c(120, 200, 70), c(170, 120, 255)


def sides(make):
    """Appelle make(x, z, along_x) pour les quatre côtés d'un bac."""
    return [make(0, 1, True), make(0, -1, True), make(1, 0, False), make(-1, 0, False)]


def plate(width, height, y, offset, thick, sx, sz, along_x, round_=0.08):
    size = (width, height, thick) if along_x else (thick, height, width)
    return box(size, (sx * offset, y, sz * offset), round_=round_)


def crate():
    g = Group("crate")
    g.add("Inside", [box((2.9, 0.4, 2.9), (0, 0.2, 0), round_=0.03)], DARK)
    planks = []
    for y in (0.46, 1.32):
        planks += sides(lambda sx, sz, ax, y=y: plate(3.0, 0.8, y, 1.45, 0.3, sx, sz, ax))
    g.add("Wood", planks, WOOD)
    trim = [box((0.42, 1.95, 0.42), (x, 0.975, z), round_=0.08) for x in (-1.48, 1.48) for z in (-1.48, 1.48)]
    slope = math.atan2(1.5, 2.6)
    for z in (1.62, -1.62):
        trim.append(box((3.0, 0.24, 0.12), (0, 0.9, z), rot=(0, 0, slope), round_=0.03))
    g.add("WoodDark", trim, DARK_WOOD)


def crusher():
    g = Group("crusher")
    g.add("Inside", [box((2.9, 0.4, 2.9), (0, 0.2, 0), round_=0.03)], DARK)
    g.add("Metal", sides(lambda sx, sz, ax: plate(3.2, 1.6, 0.8, 1.45, 0.3, sx, sz, ax, round_=0.1)), METAL)
    dark = sides(lambda sx, sz, ax: plate(3.3, 0.22, 1.62, 1.45, 0.4, sx, sz, ax, round_=0.05))
    dark += [ball(0.16, (x, y, 1.62), seg=8, rings=4) for x in (-1.2, 1.2) for y in (0.35, 1.25)]
    dark += [rod((s * 1.3, 2.0, z), (s * 1.62, 2.0, z), 0.42, verts=10) for s in (-1, 1) for z in (-0.42, 0.42)]
    g.add("MetalDark", dark, DARK)
    g.add("Roller", [
        rod((-1.3, 2.0, z), (1.3, 2.0, z), 0.82, verts=8) for z in (-0.42, 0.42)
    ] + [rod((1.62, 2.0, 0), (1.78, 2.0, 0), 1.6, verts=12, round_=0.03)], c(80, 80, 96))


def kiln():
    g = Group("kiln")
    clay, dark = c(198, 104, 62), c(146, 70, 44)
    g.add("Clay", [
        cut_below(ball(3.2, (0, 0.5, 0), scl=(1, 0.95, 1), seg=20, rings=10), 0.45),
        rod((-0.5, 1.5, -0.5), (-0.5, 3.45, -0.5), 0.8, 0.66, verts=14),
    ], clay)
    g.add("ClayDark", [
        disc(3.5, 0, 0.5, verts=28),
        ring(3.1, 0.22, (0, 0.6, 0), seg=28),
        box((1.5, 1.35, 0.55), (0, 1.05, 1.3), round_=0.15),
        disc(1.0, 3.35, 0.3, x=-0.5, z=-0.5, verts=14),
    ], dark)
    g.add("Fire", [box((0.95, 0.9, 0.2), (0, 0.98, 1.56), round_=0.05)], ORANGE)
    g.add("TileLight", [
        box((0.9, 0.55, 0.6), (1.5, 0.28, -0.95), round_=0.07),
        box((0.7, 0.45, 0.55), (1.45, 0.78, -0.9), rot=(0, 0.3, 0), round_=0.07),
    ], TILE_LIGHT)


def press():
    g = Group("press")
    frost, rim = c(118, 178, 222), c(246, 252, 255)
    g.add("Frost", [disc(3.2, 0, 1.7, verts=28, round_=0.08)], frost)
    rim_parts = [ring(3.26, 0.16, (0, y, 0), seg=28) for y in (0.45, 1.2)]
    rim_parts.append(ring(3.1, 0.26, (0, 1.7, 0), seg=28))
    for x, length in ((-0.9, 0.6), (-0.2, 0.85), (0.7, 0.5)):
        rim_parts.append(rod((x, 1.7, 1.62), (x, 1.7 - length, 1.62), 0.26, 0.02, verts=6))
    g.add("Rim", rim_parts, rim)
    g.add("TileDark", [disc(2.9, 1.4, 0.2, verts=28, round_=0.03)], TILE_DARK)
    g.add("Ice", [box((1.7, 1.7, 1.7), (0.1, 2.55, -0.1), rot=(0.15, 0.6, 0.1), round_=0.2)], c(196, 238, 255))


def forge():
    g = Group("forge")
    stone, iron = c(62, 54, 62), c(150, 156, 172)
    g.add("Stone", [
        box((2.7, 1.8, 2.7), (0, 1.3, 0), round_=0.15),
        box((0.9, 1.7, 0.9), (-0.8, 3.2, -0.8), round_=0.1),
    ], stone)
    g.add("StoneDark", [
        box((3.1, 0.4, 3.1), (0, 0.2, 0), round_=0.06),
        box((2.95, 0.25, 2.95), (0, 2.3, 0), round_=0.06),
        box((1.95, 1.45, 0.2), (0, 1.08, 1.32), round_=0.08),
    ], DARK)
    g.add("Fire", [
        box((1.55, 1.1, 0.2), (0, 1.0, 1.4), round_=0.06),
        box((0.7, 0.3, 0.7), (-0.8, 4.12, -0.8), round_=0.05),
    ], ORANGE)
    g.add("Iron", [
        box((0.9, 0.25, 0.6), (0.5, 2.55, 0.4), round_=0.05),
        box((0.45, 0.35, 0.36), (0.5, 2.85, 0.4), round_=0.04),
        box((1.4, 0.35, 0.7), (0.4, 3.18, 0.4), round_=0.06),
        rod((1.1, 3.22, 0.4), (1.75, 3.26, 0.4), 0.42, 0.04, verts=10),
    ], iron)


def reactor():
    g = Group("reactor")
    metal_parts = [disc(3.4, 0, 0.5, verts=28), disc(2.5, 1.9, 0.3, verts=28)]
    for i in range(3):
        a = i * 2 * math.pi / 3 + math.pi / 6
        metal_parts.append(rod((math.cos(a) * 1.05, 2.15, math.sin(a) * 1.05), (math.cos(a) * 1.42, 2.8, math.sin(a) * 1.42), 0.16, verts=6))
    g.add("Metal", metal_parts, METAL)
    g.add("Shell", [disc(2.2, 0.5, 1.4, verts=28, round_=0.06)], c(232, 230, 246))
    g.add("Glow", [
        ball(1.5, (0, 2.8, 0), seg=18, rings=9),
        ring(2.95, 0.22, (0, 2.8, 0), seg=32),
        ring(2.24, 0.09, (0, 0.95, 0), seg=28, mseg=4),
        ring(2.24, 0.09, (0, 1.45, 0), seg=28, mseg=4),
    ], GLOW)


def leaf():
    """La feuille posée sur les machines (remplace la boule verte)."""
    g = Group("leaf")
    g.add("Leaf", [
        ball(0.9, (0, 0.12, 0), scl=(0.62, 0.22, 1), seg=12, rings=6),
        rod((0, 0.1, 0.42), (0, 0.1, 0.62), 0.07, 0.04, verts=5),
    ], LEAF)
    g.add("Vein", [rod((0, 0.19, 0.4), (0, 0.19, -0.38), 0.05, 0.02, verts=5)], c(80, 150, 50))


def main():
    reset()
    for build in (crate, crusher, kiln, press, forge, reactor, leaf):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "machines.glb"))
    preview(os.path.join(out, "machines_preview.png"), columns=4, spacing=5.0, ortho=20.0, facing=1)


main()
