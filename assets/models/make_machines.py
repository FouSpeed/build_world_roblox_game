# La machine offerte de chaque style de planète (la seule machine du jeu depuis la v6), modélisées par Blender (sans texture : le jeu donne les
# couleurs, dont celles de la planète : rôles TileLight, TileDark, Glow, Leaf).
# Style « arrondi premium » (décembre 2026) : bords biseautés épais, briques et planches une à une,
# rivets, bandes de fer, accessoires (marteau, pelle, soufflet, bûches...) et lueurs.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_machines.py
# Produit, à côté de ce script : machines.glb (envoyé sur Roblox) et machines_preview.png.
# Coordonnées comme dans Roblox (voir blender_kit.py) ; les gueules des fours sont vers +Z, comme
# dans les machines en blocs (src/client/World/Models.luau).
# Rôles nouveaux (à styler dans client/World/MachineMeshes) : StoneAlt, FireHot, Leather, FrostDark.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from blender_kit import Group, P, flat, ball, box, compass, cut_below, disc, export, fix_normals, here, report, reset, ring, rod, showcase  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


WOOD, DARK_WOOD = c(166, 112, 62), c(110, 72, 42)
METAL, DARK = c(110, 122, 142), c(52, 42, 38)
ORANGE = c(240, 140, 40)
FIRE, FIRE_HOT = c(255, 120, 30), c(255, 214, 70)
DARK_IN = c(26, 18, 22)
TILE_LIGHT, TILE_DARK, LEAF, GLOW = c(225, 200, 150), c(60, 90, 140), c(120, 200, 70), c(170, 120, 255)
IRON = c(150, 156, 172)
LEATHER = c(128, 78, 52)


def sides(make):
    """Appelle make(x, z, along_x) pour les quatre côtés d'un bac."""
    return [make(0, 1, True), make(0, -1, True), make(1, 0, False), make(-1, 0, False)]


def plate(width, height, y, offset, thick, sx, sz, along_x, round_=0.08):
    size = (width, height, thick) if along_x else (thick, height, width)
    return box(size, (sx * offset, y, sz * offset), round_=round_)


def arch(cx, cy, z, r, depth=0.3, thick=0.34, width=0.4):
    """Les claveaux d'une arche (demi-cercle) de rayon r, centrée en (cx, cy), face vers +Z."""
    return [
        box((width, thick, depth), (cx + r * math.cos(a), cy + r * math.sin(a), z), rot=(0, 0, a - math.pi / 2), round_=0.07)
        for a in [i * math.pi / 6 for i in range(7)]
    ]


def flames(z, y0=0.55, k=1.0):
    """Les flammes (rôle Fire) et leur cœur chaud (rôle FireHot) devant une gueule, face vers +Z."""
    big = [
        rod((-0.4 * k, y0, z), (-0.55 * k, y0 + 0.8 * k, z), 0.6 * k, 0.04, verts=8),
        rod((0.4 * k, y0, z), (0.5 * k, y0 + 0.65 * k, z), 0.5 * k, 0.04, verts=8),
        rod((0, y0, z), (0.05 * k, y0 + 1.1 * k, z), 0.7 * k, 0.04, verts=8),
        ball(0.34 * k, (-0.5 * k, y0 + 0.05, z + 0.1), seg=8, rings=4),
        ball(0.3 * k, (0.55 * k, y0 + 0.03, z + 0.1), seg=8, rings=4),
    ]
    hot = [rod((0, y0, z + 0.08), (0, y0 + 0.55 * k, z + 0.08), 0.36 * k, 0.03, verts=8), ball(0.26 * k, (0.1 * k, y0 + 0.05, z + 0.16), seg=8, rings=4)]
    return big, hot


def crate():
    g = Group("crate")
    g.add("Inside", [box((2.9, 0.4, 2.9), (0, 0.2, 0), round_=0.03), ball(2.7, (0, 0.34, 0), scl=(1, 0.1, 1), seg=16, rings=8)], DARK)
    # planches debout, de hauteurs un peu différentes
    planks = []
    for i in range(7):
        u = -1.29 + 0.43 * i
        h = 1.65 if i % 2 == 0 else 1.5
        y = 0.155 + h / 2
        for s in (-1, 1):
            planks.append(box((0.4, h, 0.2), (u, y, s * 1.43), round_=0.06))
            planks.append(box((0.2, h, 0.4), (s * 1.43, y, u), round_=0.06))
    g.add("Wood", planks, WOOD)
    trim = [box((0.42, 1.95, 0.42), (x, 0.975, z), round_=0.08) for x in (-1.48, 1.48) for z in (-1.48, 1.48)]
    slope = math.atan2(1.5, 2.6)
    for z in (1.62, -1.62):
        trim.append(box((3.0, 0.24, 0.12), (0, 0.9, z), rot=(0, 0, slope), round_=0.03))
    trim += [box((3.2, 0.18, 0.3), (0, 1.88, s * 1.46), round_=0.06) for s in (-1, 1)]
    trim += [box((0.3, 0.18, 3.2), (s * 1.46, 1.88, 0), round_=0.06) for s in (-1, 1)]
    trim += [box((0.08, 0.6, 1.0), (s * 1.55, 1.0, 0), round_=0.04) for s in (-1, 1)]
    g.add("WoodDark", trim, DARK_WOOD)
    iron = [box((0.5, 0.14, 0.5), (x, 2.0, z), round_=0.05) for x in (-1.48, 1.48) for z in (-1.48, 1.48)]
    iron += [ball(0.13, (x, y, z * 1.72), seg=8, rings=4) for x in (-1.48, 1.48) for z in (-1, 1) for y in (0.4, 1.7)]
    g.add("Iron", iron, IRON)
    # l'emblème feuille sur les deux flancs
    g.add("Leaf", [ball(0.55, (s * 1.62, 1.0, 0), scl=(0.2, 1.1, 0.8), seg=10, rings=5) for s in (-1, 1)], LEAF)
    # la pelle appuyée devant
    g.add("Wood", [rod((2.05, 0.1, 1.2), (1.72, 2.4, 1.2), 0.14, verts=8, round_=0.02), rod((1.78, 2.4, 1.2), (1.6, 2.5, 1.2), 0.1, verts=6)], DARK_WOOD)
    g.add("Iron", [box((0.5, 0.6, 0.07), (2.12, 0.35, 1.2), round_=0.03)], IRON)


def crusher():
    g = Group("crusher")
    g.add("Inside", [box((2.9, 0.4, 2.9), (0, 0.2, 0), round_=0.03)], DARK)
    g.add("Metal", sides(lambda sx, sz, ax: plate(3.2, 1.6, 0.8, 1.45, 0.3, sx, sz, ax, round_=0.1)), METAL)
    dark = sides(lambda sx, sz, ax: plate(3.3, 0.22, 1.62, 1.45, 0.4, sx, sz, ax, round_=0.05))
    dark += [ball(0.16, (x, y, 1.62), seg=8, rings=4) for x in (-1.2, 1.2) for y in (0.35, 1.25)]
    dark += [rod((s * 1.3, 2.0, z), (s * 1.62, 2.0, z), 0.42, verts=10) for s in (-1, 1) for z in (-0.42, 0.42)]
    dark += [box((0.55, 0.3, 0.55), (x, 0.15, z), round_=0.09) for x in (-1.5, 1.5) for z in (-1.5, 1.5)]
    dark += [rod((-1.78, 0.3, -1.2), (-1.78, 1.8, -1.2), 0.3, verts=12), ball(0.38, (-1.78, 1.85, -1.2), seg=10, rings=5), ball(0.38, (-1.78, 0.28, -1.2), seg=10, rings=5)]
    g.add("MetalDark", dark, DARK)
    # pièces mobiles (animées par client/World/MachineAnimator) : un rôle par mouvement
    for name, z in (("A", -0.42), ("B", 0.42)):
        g.add(f"Roller{name}", [rod((-1.3, 2.0, z), (1.3, 2.0, z), 0.82, verts=8)], c(80, 80, 96))
        g.add(f"Teeth{name}", [ring(0.9, 0.14, (x, 2.0, z), axis="x", seg=18, mseg=5) for x in (-0.95, -0.32, 0.32, 0.95)], DARK)
    g.add("Flywheel", [rod((1.62, 2.0, 0), (1.78, 2.0, 0), 1.6, verts=16, round_=0.03)]
          + [box((0.1, 1.4, 0.12), (1.84, 2.0, 0), rot=(a, 0, 0), round_=0.03) for a in (0, math.pi / 4, math.pi / 2, 3 * math.pi / 4)], c(80, 80, 96))
    g.add("FlywheelDark", [ring(1.62, 0.16, (1.78, 2.0, 0), axis="x", seg=26, mseg=6), ball(0.4, (1.9, 2.0, 0), seg=10, rings=5)], DARK)
    g.add("Wood", [rod((1.9, 2.0, 0), (1.9, 2.0, 0.6), 0.14, verts=8), ball(0.3, (1.9, 2.0, 0.62), seg=10, rings=5)], WOOD)
    # cadran et voyant sur la face avant
    g.add("Shell", [rod((-1.0, 1.0, 1.6), (-1.0, 1.0, 1.67), 0.55, verts=18)], c(232, 230, 246))
    g.add("Iron", [ring(0.62, 0.1, (-1.0, 1.0, 1.66), axis="z", seg=20, mseg=5), ring(0.5, 0.09, (1.0, 1.2, 1.64), axis="z", seg=18, mseg=5)], IRON)
    g.add("Fire", [box((0.05, 0.22, 0.03), (-0.95, 1.07, 1.7), rot=(0, 0, -0.6), round_=0.01)], FIRE)
    g.add("Glow", [ball(0.34, (1.0, 1.2, 1.66), scl=(1, 1, 0.6), seg=10, rings=5)], GLOW)


def kiln():
    g = Group("kiln")
    clay, dark = c(198, 104, 62), c(146, 70, 44)
    g.add("Clay", [
        cut_below(ball(3.2, (0, 0.5, 0), scl=(1, 0.95, 1), seg=24, rings=12), 0.45),
        rod((-0.5, 1.5, -0.5), (-0.5, 3.45, -0.5), 0.8, 0.66, verts=14),
    ] + arch(0, 1.13, 1.62, 0.62, depth=0.28, thick=0.3, width=0.36)
        + [box((0.28, 0.7, 0.28), (s * 0.62, 0.8, 1.62), round_=0.07) for s in (-1, 1)], clay)
    g.add("ClayDark", [
        disc(3.5, 0, 0.5, verts=32),
        ring(3.1, 0.22, (0, 0.6, 0), seg=32), ring(3.1, 0.16, (0, 1.0, 0), seg=32), ring(2.5, 0.16, (0, 1.5, 0), seg=32),
        box((1.5, 1.35, 0.55), (0, 1.05, 1.3), round_=0.15),
        disc(1.0, 3.35, 0.3, x=-0.5, z=-0.5, verts=16),
        ring(0.84, 0.12, (-0.5, 2.2, -0.5), seg=18, mseg=5), ring(0.76, 0.12, (-0.5, 2.8, -0.5), seg=18, mseg=5),
    ] + [ball(0.22, (1.76 * math.cos(a), 0.3, 1.76 * math.sin(a)), seg=8, rings=4) for a in [i * math.pi / 7 for i in range(14)]], dark)
    g.add("Inside", [box((0.95, 0.7, 0.12), (0, 0.8, 1.58), round_=0.02), rod((0, 1.13, 1.52), (0, 1.13, 1.6), 0.95, verts=18)], DARK_IN)
    big, hot = flames(1.64, y0=0.52, k=0.75)
    g.add("Fire", big, FIRE)
    g.add("ChimneyFire", [ball(0.6, (-0.5, 3.62, -0.5), scl=(1, 0.45, 1), seg=12, rings=6)], FIRE)
    g.add("FireHot", hot, FIRE_HOT)
    bricks =[box((0.9, 0.22, 0.5), (1.5, 0.11, -0.95), rot=(0, 0.1, 0), round_=0.06), box((0.9, 0.22, 0.5), (1.52, 0.33, -0.92), rot=(0, -0.08, 0), round_=0.06),
              box((0.9, 0.22, 0.5), (1.48, 0.55, -0.96), rot=(0, 0.25, 0), round_=0.06), box((0.85, 0.22, 0.5), (1.45, 0.77, -0.9), rot=(0, -0.2, 0), round_=0.06),
              box((0.9, 0.22, 0.5), (2.05, 0.11, -0.4), rot=(0, 0.5, 0), round_=0.06)]
    g.add("TileLight", bricks, TILE_LIGHT)


def press():
    g = Group("press")
    frost, rim, frost_d = c(118, 178, 222), c(246, 252, 255), c(84, 142, 194)
    g.add("Frost", [disc(3.2, 0.25, 1.45, verts=32, round_=0.08)], frost)
    staves = [rod((1.62 * math.cos(a), 0.25, 1.62 * math.sin(a)), (1.62 * math.cos(a), 1.55, 1.62 * math.sin(a)), 0.3, 0.26, verts=6)
              for a in [i * math.pi / 6 + 0.13 for i in range(12)]]
    g.add("FrostDark", [disc(3.6, 0, 0.3, verts=32, round_=0.08)] + staves, frost_d)
    rim_parts = [ring(3.3, 0.16, (0, y, 0), seg=32) for y in (0.5, 1.15)]
    rim_parts.append(ring(3.1, 0.26, (0, 1.7, 0), seg=32))
    lengths = (0.6, 0.85, 0.5, 0.95, 0.55, 0.75, 0.45, 0.8, 0.6, 0.9)
    for i, length in enumerate(lengths):
        a = i * 2 * math.pi / len(lengths) + 0.3
        rim_parts.append(rod((1.72 * math.cos(a), 1.7, 1.72 * math.sin(a)), (1.72 * math.cos(a), 1.7 - length, 1.72 * math.sin(a)), 0.26, 0.02, verts=6))
    rim_parts += [ball(0.55, (1.55 * math.cos(a), 1.84, 1.55 * math.sin(a)), scl=(1, 0.5, 1), seg=10, rings=5) for a in [i * math.pi / 4 + 0.4 for i in range(8)]]
    rim_parts += [ball(0.9, (2.0 * math.cos(a), 0.18, 2.0 * math.sin(a)), scl=(1, 0.42, 1), seg=10, rings=5) for a in [i * math.pi / 3 + 0.2 for i in range(6)]]
    g.add("Rim", rim_parts, rim)
    g.add("TileDark", [disc(2.9, 1.4, 0.2, verts=32, round_=0.03)], TILE_DARK)
    g.add("IceCube", [box((1.7, 1.7, 1.7), (0.1, 2.55, -0.1), rot=(0.15, 0.6, 0.1), round_=0.2)], c(196, 238, 255))
    g.add("Ice", [rod((2.3, 0.1, -0.7), (2.45, 1.3, -0.8), 0.5, 0.02, verts=5), rod((2.8, 0.1, -0.3), (2.95, 0.8, -0.35), 0.38, 0.02, verts=5),
                  rod((2.0, 0.1, -1.2), (1.9, 0.9, -1.3), 0.34, 0.02, verts=5)], c(196, 238, 255))


def forge():
    g = Group("forge")
    stone, alt, dark = c(112, 100, 120), c(132, 118, 138), c(58, 50, 62)
    bricks = []
    for axis, sign, front in (("z", 1, True), ("z", -1, False), ("x", 1, False), ("x", -1, False)):
        for ri, y in enumerate((0.65, 1.1, 1.55, 2.0)):
            if front:
                cols = [(-1.12, 0.5), (1.12, 0.5)]
            elif ri % 2 == 0:
                cols = [(-0.95, 0.9), (0, 0.9), (0.95, 0.9)]
            else:
                cols = [(-0.475, 0.9), (0.475, 0.9), (-1.2, 0.5), (1.2, 0.5)]
            for u, w in cols:
                if axis == "z":
                    bricks.append(box((w, 0.4, 0.22), (u, y, sign * 1.5), round_=0.07))
                else:
                    bricks.append(box((0.22, 0.4, w), (sign * 1.5, y, u), round_=0.07))
    g.add("Stone", [b for i, b in enumerate(bricks) if i % 3 != 0], stone)
    g.add("StoneAlt", [b for i, b in enumerate(bricks) if i % 3 == 0] + arch(0, 1.2, 1.56, 0.82, depth=0.3, thick=0.34, width=0.4)
          + [box((0.3, 1.0, 0.3), (s * 0.82, 0.78, 1.56), round_=0.07) for s in (-1, 1)], alt)
    g.add("StoneDark", [
        box((3.7, 0.35, 3.7), (0, 0.175, 0), round_=0.12), box((3.2, 0.2, 3.2), (0, 0.45, 0), round_=0.06),
        box((2.9, 1.95, 2.9), (0, 1.38, 0), round_=0.05), box((3.4, 0.3, 3.4), (0, 2.45, 0), round_=0.12),
        box((3.0, 0.18, 3.0), (0, 2.66, 0), round_=0.08),
        disc(1.3, 4.3, 0.22, x=-0.9, z=-0.9, verts=16), ring(1.2, 0.2, (-0.9, 4.54, -0.9)),
    ], dark)
    g.add("Inside", [box((1.3, 1.2, 0.14), (0, 0.8, 1.5), round_=0.02), rod((0, 1.2, 1.45), (0, 1.2, 1.55), 1.3, verts=20)], DARK_IN)
    big, hot = flames(1.62)
    g.add("Fire", big, FIRE)
    g.add("ChimneyFire", [ball(0.8, (-0.9, 4.5, -0.9), scl=(1, 0.5, 1), seg=12, rings=6), ball(0.28, (-0.65, 4.72, -0.8), seg=8, rings=4)], FIRE)
    g.add("FireHot", hot, FIRE_HOT)
    g.add("Stone", [rod((-0.9, 2.7, -0.9), (-0.9, 4.3, -0.9), 1.0, 0.84, verts=14)] + [ring(0.96 - i * 0.04, 0.16, (-0.9, 3.05 + i * 0.55, -0.9)) for i in range(3)], stone)
    iron = [box((0.24, 2.0, 0.24), (sx * 1.6, 1.4, sz * 1.6), round_=0.07) for sx in (-1, 1) for sz in (-1, 1)]
    iron += [ball(0.15, (sx * 1.6, y, 1.74), seg=8, rings=4) for sx in (-1, 1) for y in (0.8, 1.2, 1.6, 2.0)]
    ax, az = 0.55, 0.4
    iron += [
        box((1.0, 0.26, 0.7), (ax, 2.88, az), round_=0.06), box((0.62, 0.22, 0.46), (ax, 3.12, az), round_=0.05),
        box((0.46, 0.34, 0.36), (ax, 3.4, az), round_=0.05), box((1.5, 0.34, 0.74), (ax, 3.74, az), round_=0.08),
        rod((ax + 0.7, 3.74, az), (ax + 1.45, 3.7, az), 0.5, 0.05, verts=12), box((0.34, 0.28, 0.6), (ax - 0.85, 3.72, az), round_=0.06),
        box((0.34, 0.34, 0.34), (-0.7, 2.86, 1.02), rot=(0, 0.2, 0), round_=0.06),
        rod((-1.95, 0.7, 0.95), (-1.5, 0.78, 1.15), 0.2, 0.12, verts=8),
    ]
    g.add("Iron", iron, IRON)
    g.add("Wood", [rod((-0.55, 2.84, 1.05), (0.25, 2.84, 1.2), 0.16, verts=8, round_=0.02)], WOOD)
    g.add("WoodDark", [box((1.0, 0.12, 1.3), (-2.4, 0.5, 0.9), round_=0.04)], DARK_WOOD)
    g.add("BellowsTop", [box((1.0, 0.12, 1.3), (-2.4, 1.0, 0.9), round_=0.04), rod((-2.9, 1.0, 0.9), (-3.4, 1.55, 0.9), 0.12, verts=8)], DARK_WOOD)
    g.add("Leather", [ball(1.15, (-2.4, 0.76, 0.9), scl=(0.9, 0.5, 1.1), seg=14, rings=7)], LEATHER)
    g.add("Wood", [rod((x, y, 0.4), (x, y, 2.1), 0.55, verts=12, round_=0.02) for x, y in ((2.2, 0.28), (2.78, 0.28), (2.5, 0.8))], WOOD)


def reactor():
    g = Group("reactor")
    metal_parts = [disc(3.4, 0, 0.5, verts=32), disc(2.5, 1.9, 0.3, verts=32), disc(1.2, 2.2, 0.16, verts=20)]
    for i in range(3):
        a = i * 2 * math.pi / 3 + math.pi / 6
        metal_parts.append(rod((math.cos(a) * 1.05, 2.15, math.sin(a) * 1.05), (math.cos(a) * 1.42, 2.8, math.sin(a) * 1.42), 0.16, verts=6))
    metal_parts += [ball(0.2, (1.7 * math.cos(a), 0.46, 1.7 * math.sin(a)), seg=8, rings=4) for a in [i * math.pi / 6 for i in range(12)]]
    metal_parts += [box((0.14, 1.3, 0.14), (1.1 * math.cos(a), 1.2, 1.1 * math.sin(a)), round_=0.05) for a in [i * math.pi / 4 + 0.39 for i in range(8)]]
    g.add("Metal", metal_parts, METAL)
    g.add("Shell", [disc(2.2, 0.5, 1.4, verts=32, round_=0.06)], c(232, 230, 246))
    # pièces mobiles (animées par client/World/MachineAnimator)
    g.add("Orb", [ball(1.5, (0, 2.8, 0), seg=20, rings=10)], GLOW)
    g.add("Spinner", [box((0.42, 0.22, 0.22), (1.475 * math.cos(a), 2.8, 1.475 * math.sin(a)), rot=(0, -(a + math.pi / 2), 0), round_=0.07)
                      for a in [i * math.pi / 8 for i in range(16)]], GLOW)
    g.add("GyroX", [ring(2.5, 0.12, (0, 2.8, 0), axis="x", seg=32, mseg=5)], METAL)
    g.add("GyroZ", [ring(2.1, 0.12, (0, 2.8, 0), axis="z", seg=32, mseg=5)], METAL)
    g.add("NodeX", [ball(0.3, (0, 2.8, 1.25), seg=8, rings=4)], GLOW)
    g.add("NodeZ", [ball(0.3, (0, 3.85, 0), seg=8, rings=4)], GLOW)
    glow = [
        ring(2.24, 0.09, (0, 0.95, 0), seg=32, mseg=4),
        ring(2.24, 0.09, (0, 1.45, 0), seg=32, mseg=4),
        ring(3.42, 0.1, (0, 0.25, 0), seg=36, mseg=4),
    ]
    glow += [box((0.16, 0.7, 0.1), (1.12 * math.cos(a), 1.2, 1.12 * math.sin(a)), rot=(0, math.pi / 2 - a, 0), round_=0.04) for a in [i * math.pi / 2 + 0.2 for i in range(4)]]
    g.add("Glow", glow, GLOW)


# --- Machines à thème (planètes 6 à 10), décembre 2026 -------------------------------------------------
# Rôles fixes nouveaux (à styler dans client/World/MachineMeshes) : AccentRed, AccentYellow, AccentBlue, AccentMint,
# AccentPink, Cream, CapSpots, Gill, Cloud, StirRed, StirWhite, Key, Gear, GearB, Crank, CrankKnob, Wheel ; rôles de la planète :
# Foliage (chapeau du champignon), TileLight, TileDark, Glow, Leaf.
CREAM, GILL = c(255, 244, 228), c(222, 200, 170)
RED, YELLOW, BLUE, MINT, PINK = c(230, 70, 90), c(255, 210, 80), c(90, 170, 240), c(150, 225, 185), c(255, 150, 190)
CLOUD = c(240, 246, 255)
GOLD = c(240, 200, 70)


class Acc:
    """Comme Group, mais fusionne les pièces d'un même rôle (sinon Blender nomme la 2e « Rôle.001 », qui perd sa couleur)."""

    def __init__(self, name):
        self.group = Group(name)
        self.parts = {}
        self.colors = {}

    def add(self, role, objs, color):
        self.parts.setdefault(role, []).extend(flat(objs))
        self.colors[role] = color

    def done(self):
        for role, objs in self.parts.items():
            self.group.add(role, objs, self.colors[role])


def around(count, radius, y, phase=0.0):
    """Des points régulièrement répartis sur un cercle (angle, x, y, z)."""
    return [(a, radius * math.cos(a), y, radius * math.sin(a)) for a in [phase + i * 2 * math.pi / count for i in range(count)]]


def sweetpot():
    """Planète 6 (Bonbons) : un chaudron de confiseur rempli de bonbons, avec sa cuillère en sucre d'orge."""
    g = Acc("sweetpot")
    g.add("TileDark", [disc(3.8, 0, 0.35, verts=32, round_=0.08), ring(3.4, 0.28, (0, 0.5, 0), seg=32)], TILE_DARK)
    g.add("TileLight", [rod((0, 0.35, 0), (0, 2.1, 0), 3.0, 3.5, verts=32, round_=0.05), ring(3.5, 0.34, (0, 2.1, 0), seg=32)], TILE_LIGHT)
    g.add("Cream", [ring(3.28, 0.14, (0, y, 0), seg=32, mseg=5) for y in (0.8, 1.4)] + [ring(3.56, 0.12, (0, 2.12, 0), seg=32, mseg=5)], CREAM)
    g.add("Inside", [disc(3.0, 2.08, 0.05, verts=32, round_=0.0)], DARK_IN)
    # le tas de bonbons (gommes rondes, une par couleur à tour de rôle)
    drops = {"AccentRed": [], "AccentYellow": [], "AccentBlue": [], "AccentMint": []}
    names = list(drops)
    spots = around(10, 1.15, 2.35) + around(6, 0.5, 2.5, 0.4)
    for i, (_, x, y, z) in enumerate(spots):
        drops[names[i % 4]].append(ball(0.7 + 0.1 * (i % 3), (x, y, z), scl=(1, 0.8, 1), seg=10, rings=5))
    for name, color in (("AccentRed", RED), ("AccentYellow", YELLOW), ("AccentBlue", BLUE), ("AccentMint", MINT)):
        g.add(name, drops[name], color)
    # vermicelles sur le flanc
    sprinkles = {"AccentYellow": [], "AccentBlue": [], "AccentMint": [], "AccentPink": []}
    keys = list(sprinkles)
    for i, (a, x, y, z) in enumerate(around(20, 1.64, 1.1)):
        h = 0.6 + 0.8 * ((i * 7) % 5) / 5
        sprinkles[keys[i % 4]].append(box((0.3, 0.08, 0.08), (x * 1.04, h + 0.2, z * 1.04), rot=(0, -(a + math.pi / 2), 0.3 * (i % 3 - 1)), round_=0.03))
    for name, color in (("AccentYellow", YELLOW), ("AccentBlue", BLUE), ("AccentMint", MINT), ("AccentPink", PINK)):
        g.add(name, sprinkles[name], color)
    # la cuillère en sucre d'orge : bandes rouges et blanches (pièces mobiles : elle tourne dans le chaudron)
    red, white = [], []
    for i in range(9):
        t0, t1 = i / 9, (i + 1) / 9
        a = (0.7 + 0.35 * t0, 2.3 + 2.0 * t0, 0.0)
        b = (0.7 + 0.35 * t1, 2.3 + 2.0 * t1, 0.0)
        (red if i % 2 == 0 else white).append(rod(a, b, 0.26, verts=10, round_=0.02))
    red += [rod((1.05, 4.3, 0.0), (0.7, 4.65, 0.0), 0.26, verts=10, round_=0.02)]
    white += [rod((0.7, 4.65, 0.0), (0.3, 4.4, 0.0), 0.26, verts=10, round_=0.02), ball(0.3, (0.3, 4.4, 0.0), seg=8, rings=4)]
    g.add("StirRed", red, RED)
    g.add("StirWhite", white, CREAM)
    # le robinet et son levier à sucette, sur la face avant
    g.add("Metal", [box((0.7, 0.5, 0.7), (0, 0.95, 1.75), round_=0.12), rod((0, 0.75, 1.9), (0, 0.45, 2.15), 0.34, 0.22, verts=10)], METAL)
    g.add("AccentPink", [rod((0.3, 1.2, 1.8), (0.95, 1.7, 1.95), 0.12, verts=8), ball(0.5, (1.0, 1.75, 1.97), scl=(1, 1, 0.5), seg=12, rings=6)], PINK)
    g.add("Glow", [ball(0.34, (-0.8, 1.2, 1.62), scl=(1, 1, 0.5), seg=10, rings=5)], GLOW)
    g.done()


def shroombin():
    """Planète 7 (Champignons) : un bac de mousse sous un grand chapeau, entouré de petits champignons."""
    g = Acc("shroombin")
    g.add("WoodDark", [disc(3.9, 0, 0.3, verts=28, round_=0.08)], DARK_WOOD)
    g.add("Cream", [rod((0, 0.3, 0), (0, 1.75, 0), 3.0, 3.4, verts=28, round_=0.06)]
          + [rod((-1.15, 0.3, -1.05), (-0.85, 3.7, -0.7), 0.8, 0.55, verts=12, round_=0.04)]
          + [ring(0.95, 0.12, (-1.0 + 0.1 * i, 1.4 + 0.9 * i, -0.9 + 0.1 * i), seg=14, mseg=4) for i in range(2)], CREAM)
    g.add("Cream", [ring(3.42, 0.3, (0, 1.78, 0), seg=28)], CREAM)
    g.add("Gill", [disc(3.3, 3.75, 0.1, x=-0.85, z=-0.7, verts=28, round_=0.02)], GILL)
    g.add("Inside", [disc(2.9, 1.74, 0.05, verts=28, round_=0.0)], DARK_IN)
    # mousse dans le bac
    g.add("Leaf", [ball(0.95, (x, 1.88, z), scl=(1, 0.5, 1), seg=10, rings=5) for _, x, _, z in around(9, 1.1, 0, 0.2)]
          + [ball(1.2, (0, 1.9, 0), scl=(1, 0.45, 1), seg=12, rings=6)], LEAF)
    # le grand chapeau (monte et descend doucement) et ses taches
    g.add("Foliage", [ball(4.0, (-0.85, 3.85, -0.7), scl=(1, 0.46, 1), seg=26, rings=12)], c(220, 90, 110))
    spots = [ball(0.55, (-0.85 + dx, 3.85 + dy, -0.7 + dz), scl=(1, 0.35, 1), seg=10, rings=5)
             for dx, dy, dz in ((0.9, 0.78, 0.6), (-0.7, 0.85, 0.5), (0.1, 0.92, -0.8), (-1.2, 0.5, -0.5), (1.45, 0.35, -0.3), (0.4, 0.98, 0.3))]
    g.add("CapSpots", spots, CREAM)
    # petits champignons au pied du bac
    caps, stems, dots = [], [], []
    for i, (a, x, _, z) in enumerate(around(6, 2.2, 0, 0.5)):
        if z < -1.0:
            continue
        h = 0.5 + 0.35 * (i % 3)
        stems.append(rod((x, 0.2, z), (x, 0.2 + h, z), 0.34, 0.26, verts=8))
        caps.append(ball(0.95 - 0.1 * (i % 3), (x, 0.25 + h, z), scl=(1, 0.55, 1), seg=12, rings=6))
        dots.append(ball(0.2, (x + 0.1, 0.25 + h + 0.2, z), scl=(1, 0.4, 1), seg=6, rings=3))
    g.add("Cream", stems + dots, CREAM)
    g.add("TileLight", caps, TILE_LIGHT)
    g.add("Glow", [ball(0.3, (-1.0, 1.0, 1.62), scl=(1, 1, 0.5), seg=10, rings=5), ball(0.22, (-0.4, 1.35, 1.64), scl=(1, 1, 0.5), seg=8, rings=4)], GLOW)
    g.done()


def geode():
    """Planète 8 (Cristal) : une géode ouverte, ses cristaux qui brillent et des amas dehors."""
    g = Acc("geode")
    stone, alt = c(112, 100, 120), c(132, 118, 138)
    g.add("StoneDark", [disc(3.9, 0, 0.35, verts=14, round_=0.1)], c(58, 50, 62))
    g.add("Stone", [rod((0, 0.35, 0), (0, 1.9, 0), 3.2, 3.7, verts=14, round_=0.08)]
          + [ball(1.0, (1.75 * math.cos(a), 0.55, 1.75 * math.sin(a)), scl=(1, 0.7, 1), seg=8, rings=4) for a in [i * math.pi / 4 + 0.2 for i in range(8)]], stone)
    g.add("StoneAlt", [ring(3.65, 0.4, (0, 1.9, 0), seg=14, mseg=5)] + [box((0.5, 0.35, 0.5), (1.7 * math.cos(a), 1.5, 1.7 * math.sin(a)), rot=(0.2, -a, 0.1), round_=0.1) for a in [i * math.pi / 3 + 0.5 for i in range(6)]], alt)
    g.add("TileDark", [disc(2.9, 1.88, 0.06, verts=14, round_=0.0)], TILE_DARK)
    ice, glow, light = [], [], []
    for i, (x, z, h, dx, dz, d) in enumerate((
        (0, 0, 1.7, 0.1, 0.1, 0.62), (-0.5, 0.35, 1.2, -0.3, 0.2, 0.46), (0.5, 0.3, 1.35, 0.35, 0.15, 0.5),
        (0.1, -0.5, 1.15, 0.1, -0.35, 0.44), (-0.7, -0.3, 0.9, -0.45, -0.2, 0.38), (0.75, -0.35, 0.85, 0.45, -0.3, 0.38),
    )):
        crystal = rod((x, 1.9, z), (x + dx, 1.9 + h, z + dz), d, 0.04, verts=6)
        (ice if i % 3 == 0 else glow if i % 3 == 1 else light).append(crystal)
    g.add("Ice", ice, c(196, 238, 255))
    g.add("Glow", glow, GLOW)
    g.add("TileLight", light, TILE_LIGHT)
    # des amas qui sortent du sol, derrière et sur les côtés
    out_glow, out_light = [], []
    for i, (x, z, h, dx, dz) in enumerate(((-2.0, -0.9, 2.6, -0.5, -0.2), (-1.5, -1.8, 3.4, -0.2, -0.6), (1.9, -1.2, 2.4, 0.5, -0.3), (2.3, 0.0, 1.5, 0.5, 0.1), (-2.3, 0.9, 1.6, -0.5, 0.1))):
        (out_glow if i % 2 == 0 else out_light).append(rod((x, 0.2, z), (x + dx, 0.2 + h, z + dz), 0.7 - 0.05 * i, 0.06, verts=6))
    g.add("Glow", out_glow, GLOW)
    g.add("TileLight", out_light, TILE_LIGHT)
    g.add("Ice", [rod((x, 0.25, z), (x + 0.2, 0.25 + h, z + 0.1), 0.34, 0.03, verts=6) for x, z, h in ((-1.3, 1.9, 1.0), (1.2, 1.95, 0.8), (0.1, 2.15, 0.6))], c(196, 238, 255))
    g.done()


def cloudtub():
    """Planète 9 (Nuages) : une cuve moelleuse en nuages, un arc-en-ciel derrière et trois petits nuages qui tournent."""
    g = Acc("cloudtub")
    g.add("Cloud", [ball(3.4, (0, 0.85, 0), scl=(1, 0.5, 1), seg=18, rings=8)]
          + [ball(1.9, (x, 1.0, z), scl=(1, 0.8, 1), seg=12, rings=6) for _, x, _, z in around(10, 1.5, 0)]
          + [ball(1.55, (x, 1.75, z), scl=(1, 0.8, 1), seg=12, rings=6) for _, x, _, z in around(8, 1.4, 0, 0.3)]
          + [ball(0.9, (x, 0.3, z), scl=(1, 0.7, 1), seg=8, rings=4) for _, x, _, z in around(6, 2.0, 0, 0.1)], CLOUD)
    g.add("TileLight", [disc(2.5, 1.75, 0.18, verts=24, round_=0.05)], TILE_LIGHT)
    g.add("TileDark", [ring(2.6, 0.18, (0, 1.95, 0), seg=26, mseg=5)], TILE_DARK)
    # arc-en-ciel derrière : trois bandes, du bleu (dedans) au rouge (dehors)
    for role, r, color in (("AccentBlue", 1.95, BLUE), ("AccentYellow", 2.3, YELLOW), ("AccentRed", 2.65, RED)):
        pieces = []
        steps = 14
        for i in range(steps + 1):
            a = i * math.pi / steps
            pieces.append(box((r * math.pi / steps * 1.15, 0.36, 0.34), (r * math.cos(a), 0.9 + r * math.sin(a), -1.75), rot=(0, 0, a - math.pi / 2), round_=0.07))
        g.add(role, pieces, color)
    # trois petits nuages qui tournent au-dessus (pièces mobiles)
    g.add("Wisp", [ball(0.9, (1.2 * math.cos(a), 3.0 + 0.15 * i, 1.2 * math.sin(a)), scl=(1, 0.65, 1), seg=10, rings=5) for i, a in enumerate((0.5, 2.6, 4.7))], CLOUD)
    g.add("Glow", [ball(0.34, (1.0, 1.2, 1.9), scl=(1, 1, 0.5), seg=10, rings=5)], GLOW)
    g.done()


def toybox():
    """Planète 10 (Jouets) : un coffre à jouets à roulettes, sa manivelle, sa clé à ressort et des cubes."""
    g = Acc("toybox")
    g.add("TileDark", [box((3.0, 1.5, 3.0), (0, 1.25, 0), round_=0.16)], TILE_DARK)
    g.add("TileLight", [box((3.3, 0.28, 0.42), (0, 2.02, s * 1.45), round_=0.08) for s in (-1, 1)]
          + [box((0.42, 0.28, 3.3), (s * 1.45, 2.02, 0), round_=0.08) for s in (-1, 1)]
          + [box((3.1, 0.22, 3.1), (0, 0.75, 0), round_=0.08)], TILE_LIGHT)
    g.add("Inside", [box((2.5, 0.06, 2.5), (0, 1.98, 0), round_=0.0)], DARK_IN)
    g.add("AccentYellow", [ball(0.5, (sx * 1.5, 2.2, sz * 1.5), seg=10, rings=5) for sx in (-1, 1) for sz in (-1, 1)], YELLOW)
    # roulettes
    g.add("Wheel", [rod((sx * 1.55, 0.45, sz * 1.1), (sx * 1.9, 0.45, sz * 1.1), 0.9, verts=14, round_=0.04) for sx in (-1, 1) for sz in (-1, 1)], DARK)
    g.add("AccentYellow", [ball(0.3, (sx * 1.95, 0.45, sz * 1.1), scl=(0.4, 1, 1), seg=8, rings=4) for sx in (-1, 1) for sz in (-1, 1)], YELLOW)
    # la manivelle sur le flanc droit (tourne)
    g.add("Crank", [rod((1.5, 1.25, 0), (2.15, 1.25, 0), 0.22, verts=10), rod((2.15, 1.25, 0), (2.15, 1.95, 0), 0.2, verts=10, round_=0.02)], IRON)
    g.add("CrankKnob", [ball(0.46, (2.15, 2.0, 0), seg=10, rings=5)], RED)
    # la clé à ressort au dos (tourne)
    g.add("Key", [rod((0, 2.0, -1.3), (0, 2.75, -1.3), 0.2, verts=8), ring(0.8, 0.14, (-0.5, 2.95, -1.3), axis="z", seg=14, mseg=5), ring(0.8, 0.14, (0.5, 2.95, -1.3), axis="z", seg=14, mseg=5)], GOLD)
    # deux engrenages sur la face avant (tournent en sens contraire)
    def gear(cx, cy, r, teeth, role, color):
        pieces = [rod((cx, cy, 1.5), (cx, cy, 1.64), r * 1.5, verts=16, round_=0.02)]
        pieces += [box((0.2, 0.22, 0.14), (cx + r * 0.85 * math.cos(a), cy + r * 0.85 * math.sin(a), 1.62), rot=(0, 0, a + math.pi / 2), round_=0.04)
                   for a in [i * 2 * math.pi / teeth for i in range(teeth)]]
        g.add(role, pieces, color)
    gear(-0.8, 1.25, 0.55, 10, "Gear", IRON)
    gear(0.3, 0.95, 0.38, 8, "GearB", GOLD)
    # trois cubes empilés devant à gauche
    g.add("AccentRed", [box((0.9, 0.9, 0.9), (-2.1, 0.45, 1.5), rot=(0, 0.3, 0), round_=0.1)], RED)
    g.add("AccentBlue", [box((0.8, 0.8, 0.8), (-2.05, 1.3, 1.45), rot=(0, -0.25, 0), round_=0.1)], BLUE)
    g.add("AccentMint", [box((0.7, 0.7, 0.7), (-1.5, 0.35, 2.4), rot=(0, 0.6, 0), round_=0.1)], MINT)
    g.add("Cream", [ball(0.28, (-2.1, 1.3, 1.9), scl=(1, 1, 0.3), seg=8, rings=4)], CREAM)
    g.done()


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
    for build in (crate, crusher, kiln, press, forge, reactor, sweetpot, shroombin, geode, cloudtub, toybox, leaf):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "machines.glb"))
    showcase(os.path.join(out, "machines_preview.png"))


if __name__ == "__main__":
    main()
