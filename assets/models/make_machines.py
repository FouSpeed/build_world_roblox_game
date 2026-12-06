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

from blender_kit import Group, P, ball, box, compass, cut_below, disc, export, fix_normals, here, report, reset, ring, rod, showcase  # noqa: E402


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
    showcase(os.path.join(out, "machines_preview.png"))


if __name__ == "__main__":
    main()
