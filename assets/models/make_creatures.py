# Les 12 créatures à attraper, modélisées par Blender (sans texture : le jeu donne les couleurs), en style
# « arrondi premium » comme les machines, les arbres et les animaux.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_creatures.py
# Produit, à côté de ce script : creatures.glb (envoyé sur Roblox) et creatures_preview.png.
#
# Ici les coordonnées sont celles de Blender : X à droite, Y vers l'avant (la tête), Z vers le haut,
# 1 m = 1 stud. Les marcheurs ont le sol à z = 0 ; les volants sont centrés sur l'origine (comme
# dans CreatureModels.luau). Chaque pièce s'appelle "<sorte>_<rôle>" ; le rôle dit au jeu sa couleur
# (voir CreatureMeshes.luau). "Wing_R"/"Wing_L" (et leurs "_Spots") battent autour de l'origine.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

from blender_kit import Group, compass, export, fix_normals, flat, here, report, reset, showcase  # noqa: E402


def sph(r, loc, scl=(1, 1, 1), rot=(0, 0, 0), seg=12, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=seg, ring_count=rings, radius=r, location=loc, rotation=rot, scale=scl
    )
    return bpy.context.active_object


def limb(a, b, r1, r2=None, verts=8):
    """Un cylindre (ou un cône si r2) de a vers b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts,
        radius1=r1,
        radius2=r1 if r2 is None else r2,
        depth=d.length,
        location=(a + b) / 2,
        rotation=d.to_track_quat("Z", "Y").to_euler(),
    )
    return bpy.context.active_object


def torus(major, minor, loc, rot=(0, 0, 0), seg=14, mseg=4):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major, minor_radius=minor, major_segments=seg, minor_segments=mseg, location=loc, rotation=rot
    )
    return bpy.context.active_object


def mirrored(make):
    """make(signe) pour la droite (+1) et la gauche (-1)."""
    return [make(1), make(-1)]


def deg(*angles):
    return tuple(math.radians(a) for a in angles)


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


class Kit:
    """Une créature : ses pièces rangées par rôle (une pièce par rôle à la fin)."""

    def __init__(self, kind):
        self.kind = kind
        self.group = Group(kind)
        self.parts = {}

    def put(self, role, color, *objs):
        self.parts.setdefault(role, (color, []))[1].extend(flat(objs))

    def done(self):
        for role, (color, objs) in self.parts.items():
            self.group.add(role, objs, color)


DARK = (0.04, 0.03, 0.05)
WHITE = (1, 1, 1)


def eyes(k, x, y, z, r):
    """Deux yeux ronds regardant vers l'avant : blanc, pupille et reflet."""
    k.put("EyeWhite", WHITE, mirrored(lambda s: sph(r, (s * x, y, z), seg=12, rings=6)))
    k.put("Dark", DARK, mirrored(lambda s: sph(r * 0.58, (s * (x + r * 0.08), y + r * 0.62, z + r * 0.12), seg=10, rings=5)))
    k.put("EyeWhite", WHITE, mirrored(lambda s: sph(r * 0.22, (s * (x + r * 0.24), y + r * 0.93, z + r * 0.4), seg=6, rings=3)))


def band(k, role, color, center, radii, y, thick=0.06):
    """Un anneau sombre autour d'un corps en ellipsoïde (centre en y, rayons rx, ry, rz)."""
    cx, cy, cz = center
    rx, ry, rz = radii
    t = max(0.0, 1 - ((y - cy) / ry) ** 2)
    k.put(role, color, sph(1, (cx, y, cz), scl=(rx * math.sqrt(t) + 0.015, thick, rz * math.sqrt(t) + 0.015), seg=16, rings=6))


# --- Les créatures -----------------------------------------------------------------------------

def butterfly():
    k = Kit("butterfly")
    abdomen = [(0.2, 0.11), (0.03, 0.105), (-0.13, 0.095), (-0.29, 0.08), (-0.43, 0.055)]
    dark = [sph(r, (0, y, 0), scl=(1, 1.5, 1), seg=10, rings=5) for y, r in abdomen]
    dark.append(sph(0.15, (0, 0.38, 0.02), scl=(1, 1.15, 1), seg=12, rings=6))
    dark.append(sph(0.12, (0, 0.58, 0.05), seg=12, rings=6))
    for s in (1, -1):
        dark += [
            limb((s * 0.05, 0.64, 0.12), (s * 0.12, 0.78, 0.28), 0.02, 0.016, verts=5),
            limb((s * 0.12, 0.78, 0.28), (s * 0.2, 0.88, 0.42), 0.016, 0.014, verts=5),
            sph(0.05, (s * 0.2, 0.88, 0.42), seg=8, rings=4),
        ]
    dark.append(torus(0.05, 0.012, (0, 0.72, -0.02), rot=deg(90, 0, 0), seg=12, mseg=4))
    k.put("Dark", DARK, dark)
    eyes(k, 0.085, 0.64, 0.09, 0.065)
    for side, s in (("R", 1), ("L", -1)):
        k.put(f"Wing_{side}", c(255, 140, 40), [
            sph(0.5, (s * 0.56, 0.2, 0), scl=(1, 0.72, 0.075), rot=deg(0, 0, s * 22), seg=16, rings=6),
            sph(0.36, (s * 0.44, -0.33, 0), scl=(1, 0.8, 0.075), rot=deg(0, 0, s * -28), seg=16, rings=6),
            sph(0.14, (s * 1.0, 0.42, 0), scl=(1, 1, 0.075), seg=10, rings=5),
            sph(0.1, (s * 0.8, -0.58, 0), scl=(1, 1, 0.075), seg=10, rings=5),
        ])
        k.put(f"Wing_{side}_Spots", c(255, 240, 200), [
            sph(0.14, (s * 0.8, 0.3, 0.02), scl=(1, 1, 0.4), seg=10, rings=5),
            sph(0.07, (s * 0.62, 0.52, 0.02), scl=(1, 1, 0.4), seg=8, rings=4),
            sph(0.05, (s * 1.0, 0.1, 0.02), scl=(1, 1, 0.4), seg=8, rings=4),
            sph(0.1, (s * 0.52, -0.42, 0.02), scl=(1, 1, 0.4), seg=10, rings=5),
            sph(0.045, (s * 0.74, -0.5, 0.02), scl=(1, 1, 0.4), seg=8, rings=4),
        ])
    k.done()


def firefly():
    k = Kit("firefly")
    glow_c, glow_r = (0, -0.32, -0.03), (0.27, 0.3645, 0.2565)
    dark = [
        sph(0.16, (0, 0.4, 0.03), seg=12, rings=6),
        sph(0.19, (0, 0.1, 0.01), scl=(1, 1.2, 0.95), seg=12, rings=6),
    ]
    for s in (1, -1):
        dark += [
            limb((s * 0.06, 0.52, 0.15), (s * 0.12, 0.66, 0.3), 0.02, 0.016, verts=5),
            limb((s * 0.12, 0.66, 0.3), (s * 0.18, 0.76, 0.44), 0.016, 0.014, verts=5),
            sph(0.045, (s * 0.18, 0.76, 0.44), seg=8, rings=4),
        ]
        for y in (0.22, 0.08, -0.06):
            dark += [
                limb((s * 0.1, y, -0.06), (s * 0.24, y + 0.04, -0.2), 0.026, 0.02, verts=6),
                limb((s * 0.24, y + 0.04, -0.2), (s * 0.3, y + 0.02, -0.34), 0.02, 0.014, verts=6),
            ]
    k.put("Dark", DARK, dark)
    for y in (-0.12, -0.32, -0.52):
        band(k, "Dark", DARK, glow_c, glow_r, y, thick=0.035)
    k.put("Glow", c(190, 255, 120), sph(0.27, glow_c, scl=(1, 1.35, 0.95), seg=18, rings=9))
    eyes(k, 0.1, 0.5, 0.09, 0.085)
    for side, s in (("R", 1), ("L", -1)):
        k.put(f"Wing_{side}", c(220, 240, 255), [
            sph(0.3, (s * 0.27, -0.08, 0.2), scl=(1, 0.5, 0.05), rot=deg(0, 0, s * -25), seg=14, rings=6),
            sph(0.22, (s * 0.24, -0.22, 0.17), scl=(1, 0.5, 0.05), rot=deg(0, 0, s * -38), seg=12, rings=5),
        ])
    k.done()


def beetle():
    k = Kit("beetle")
    k.put("Body", c(60, 170, 90), [
        sph(0.6, (0, -0.08, 0.4), scl=(0.95, 1.2, 0.62), seg=18, rings=9),
        sph(0.34, (0, 0.66, 0.3), scl=(1.15, 0.8, 0.62), seg=12, rings=6),
        *mirrored(lambda s: sph(0.1, (s * 0.38, 0.5, 0.12), scl=(1, 1, 0.8), seg=8, rings=4)),
    ])
    dark = [
        sph(0.5, (0, -0.08, 0.24), scl=(0.88, 1.22, 0.42), seg=14, rings=7),
        sph(0.6, (0, -0.08, 0.41), scl=(0.035, 1.21, 0.63), seg=12, rings=8),
        sph(0.28, (0, 0.92, 0.28), scl=(1, 0.8, 0.8), seg=12, rings=6),
        limb((0, 1.0, 0.4), (0, 1.22, 0.62), 0.07, 0.02, verts=8),
    ]
    for s in (1, -1):
        dark += [
            limb((s * 0.12, 1.08, 0.26), (s * 0.26, 1.28, 0.3), 0.055, 0.04, verts=6),
            limb((s * 0.26, 1.28, 0.3), (s * 0.1, 1.4, 0.32), 0.04, 0.012, verts=6),
            limb((s * 0.12, 1.06, 0.45), (s * 0.3, 1.2, 0.68), 0.022, 0.018, verts=5),
            sph(0.055, (s * 0.3, 1.2, 0.68), seg=8, rings=4),
        ]
        for y in (0.4, -0.02, -0.45):
            dark += [
                limb((s * 0.4, y, 0.2), (s * 0.66, y + 0.08, 0.1), 0.05, 0.04, verts=6),
                limb((s * 0.66, y + 0.08, 0.1), (s * 0.74, y + 0.1, 0.0), 0.04, 0.03, verts=6),
                sph(0.045, (s * 0.74, y + 0.1, 0.03), seg=6, rings=3),
            ]
    k.put("Dark", DARK, dark)
    eyes(k, 0.14, 0.98, 0.4, 0.09)
    k.done()


def fish():
    k = Kit("fish")
    k.put("Body", c(70, 170, 240), [
        sph(0.5, (0, 0, 0), scl=(0.6, 1.4, 0.85), seg=18, rings=9),
        limb((0, -0.55, 0.0), (0, -0.95, 0.04), 0.22, 0.1, verts=10),
        *[sph(0.06, (s * 0.255, 0.08 - 0.15 * i, 0.12 - 0.03 * i), scl=(0.5, 1.3, 1), seg=6, rings=3)
          for s in (1, -1) for i in range(3)],
    ])
    k.put("Belly", c(235, 245, 255), sph(0.5, (0, 0.04, -0.17), scl=(0.52, 1.28, 0.62), seg=14, rings=7))
    k.put("Fins", c(255, 120, 90), [
        sph(0.35, (0, -1.08, 0.24), scl=(0.1, 1, 0.6), rot=deg(35, 0, 0), seg=12, rings=6),
        sph(0.35, (0, -1.08, -0.24), scl=(0.1, 1, 0.6), rot=deg(-35, 0, 0), seg=12, rings=6),
        sph(0.3, (0, -0.05, 0.4), scl=(0.1, 1.1, 0.6), seg=12, rings=6),
        sph(0.18, (0, 0.5, 0.35), scl=(0.1, 0.9, 0.6), rot=deg(-20, 0, 0), seg=10, rings=5),
        *mirrored(lambda s: sph(0.14, (s * 0.1, -0.35, -0.38), scl=(0.2, 1, 0.5), rot=deg(-30, 0, s * 15), seg=8, rings=4)),
    ])
    k.put("Dark", DARK, [
        sph(0.05, (0, 0.7, -0.06), scl=(1.5, 0.6, 0.7), seg=8, rings=4),
        *mirrored(lambda s: torus(0.14, 0.012, (s * 0.265, 0.2, 0.0), rot=deg(0, 90, 20 * s), seg=12, mseg=3)),
    ])
    eyes(k, 0.215, 0.38, 0.14, 0.12)
    for side, s in (("R", 1), ("L", -1)):
        k.put(f"Wing_{side}", c(190, 230, 255), [
            sph(0.24, (s * 0.4, 0.05, -0.12), scl=(1, 0.6, 0.09), rot=deg(0, s * 20, 0), seg=12, rings=6),
        ])
    k.done()


def salamander():
    k = Kit("salamander")
    k.put("Body", c(255, 110, 30), [
        sph(0.5, (0, 0, 0.27), scl=(0.55, 1.35, 0.46), seg=16, rings=8),
        sph(0.34, (0, 0.8, 0.32), scl=(1.05, 1.15, 0.74), seg=14, rings=7),
        limb((0, -0.55, 0.22), (0, -1.0, 0.18), 0.17, 0.12, verts=10),
        limb((0, -1.0, 0.18), (0.1, -1.35, 0.12), 0.12, 0.07, verts=10),
        limb((0.1, -1.35, 0.12), (0.0, -1.7, 0.1), 0.07, 0.015, verts=10),
    ])
    k.put("Belly", c(255, 225, 160), sph(0.5, (0, 0.02, 0.12), scl=(0.45, 1.25, 0.42), seg=12, rings=6))
    legs = []
    for s in (1, -1):
        for y in (0.4, -0.38):
            legs += [
                limb((s * 0.22, y, 0.22), (s * 0.4, y, 0.1), 0.085, 0.07, verts=8),
                sph(0.1, (s * 0.42, y + 0.03, 0.05), scl=(1.3, 1.2, 0.5), seg=10, rings=5),
            ]
            for i in (-1, 0, 1):
                legs.append(sph(0.034, (s * 0.5, y + 0.06 + i * 0.07, 0.04), seg=6, rings=3))
        for i in range(3):
            a = 0.18 + i * 0.28
            legs.append(limb((s * 0.18, 0.62, 0.42), (s * (0.18 + 0.28 * math.cos(a)), 0.6 - 0.14 * i, 0.5 + 0.2 * math.sin(a)), 0.03, 0.018, verts=6))
            legs.append(sph(0.045, (s * (0.18 + 0.28 * math.cos(a)), 0.6 - 0.14 * i, 0.5 + 0.2 * math.sin(a)), seg=6, rings=3))
    k.put("Legs", c(230, 90, 20), legs)
    dark = [sph(0.075, (x, y, 0.5 - 0.005 * i), scl=(1, 1, 0.5), seg=8, rings=4)
            for i, (x, y) in enumerate(((0.12, 0.2), (-0.1, -0.15), (0.08, -0.45), (-0.12, 0.45), (0, -0.75), (-0.08, -1.1), (0.05, -1.4)))]
    k.put("Dark", DARK, dark, sph(0.03, (0, 1.05, 0.28), scl=(2.2, 0.6, 0.6), seg=8, rings=4))
    eyes(k, 0.17, 0.95, 0.5, 0.11)
    k.done()


def ladybug():
    k = Kit("ladybug")
    center, radii = Vector((0, -0.05, 0.34)), Vector((0.52, 0.58, 0.36))
    k.put("Body", c(225, 40, 40), [
        sph(1, center, scl=radii, seg=18, rings=9),
        sph(0.07, (0, -0.64, 0.22), seg=8, rings=4),
    ])

    def on_shell(x, y):
        z = math.sqrt(max(0.0, 1 - (x / radii.x) ** 2 - ((y - center.y) / radii.y) ** 2))
        return (x, y, center.z + z * radii.z - 0.03)

    dark = [
        sph(0.27, (0, 0.58, 0.25), scl=(1, 0.8, 0.8), seg=12, rings=6),
        sph(1, center + Vector((0, 0, 0.01)), scl=(0.03, radii.y + 0.01, radii.z + 0.01), seg=12, rings=8),
        sph(0.19, (0, 0.46, 0.38), scl=(1.9, 0.5, 1.0), seg=10, rings=5),
    ]
    for x, y, r in ((0.22, 0.2, 0.1), (-0.22, 0.2, 0.1), (0.25, -0.2, 0.11), (-0.25, -0.2, 0.11), (0.12, -0.45, 0.08), (-0.12, -0.45, 0.08), (0.4, 0.0, 0.06), (-0.4, 0.0, 0.06)):
        dark.append(sph(r, on_shell(x, y), scl=(1, 1, 0.55), seg=10, rings=5))
    for s in (1, -1):
        for y in (0.25, 0, -0.25):
            dark += [
                limb((s * 0.35, y, 0.12), (s * 0.55, y + 0.05, 0.06), 0.04, 0.034, verts=5),
                limb((s * 0.55, y + 0.05, 0.06), (s * 0.6, y + 0.07, 0.0), 0.034, 0.026, verts=5),
            ]
        dark += [
            limb((s * 0.08, 0.76, 0.34), (s * 0.18, 0.92, 0.5), 0.02, 0.016, verts=5),
            sph(0.035, (s * 0.18, 0.92, 0.5), seg=6, rings=3),
        ]
    k.put("Dark", DARK, dark)
    k.put("EyeWhite", WHITE, mirrored(lambda s: sph(0.075, (s * 0.15, 0.72, 0.4), scl=(1, 0.6, 1), seg=8, rings=4)))
    eyes(k, 0.11, 0.72, 0.28, 0.075)
    k.done()


def snail():
    k = Kit("snail")
    k.put("Body", c(200, 190, 150), [
        sph(0.5, (0, 0.05, 0.15), scl=(0.45, 1.6, 0.32), seg=16, rings=8),
        sph(0.26, (0, 0.64, 0.34), scl=(1, 1.15, 1.1), seg=12, rings=6),
        sph(0.3, (0, -0.8, 0.07), scl=(0.55, 1.4, 0.3), seg=10, rings=5),
        sph(0.34, (0, -0.07, 0.44), scl=(0.9, 1.2, 0.55), seg=12, rings=6),
        *mirrored(lambda s: limb((s * 0.07, 0.68, 0.5), (s * 0.12, 0.72, 0.68), 0.04, 0.032, verts=6)),
        *mirrored(lambda s: limb((s * 0.12, 0.72, 0.68), (s * 0.17, 0.76, 0.84), 0.032, 0.026, verts=6)),
        *mirrored(lambda s: sph(0.04, (s * 0.17, 0.76, 0.86), seg=8, rings=4)),
    ])
    k.put("Shell", c(190, 120, 60), sph(0.48, (0, -0.15, 0.68), scl=(0.72, 1, 1), seg=18, rings=9))
    spiral = []
    for s in (1, -1):
        for i in range(34):
            t = i / 33
            ang = t * 3.4 * math.pi
            rad = 0.4 - 0.34 * t
            y = -0.15 + math.sin(ang) * rad
            z = 0.68 + math.cos(ang) * rad * 1.0
            spiral.append(sph(0.045 - 0.012 * t, (s * (0.345 - 0.01 * t), y, z), seg=6, rings=3))
    spiral.append(sph(0.07, (0, -0.15, 1.12), seg=8, rings=4))
    k.put("Spiral", c(150, 85, 40), spiral)
    eyes(k, 0.17, 0.78, 0.9, 0.065)
    k.put("Dark", DARK, sph(0.04, (0, 0.88, 0.3), scl=(2, 0.6, 0.7), seg=8, rings=4))
    k.done()


def bee():
    k = Kit("bee")
    cy, rx, ry = -0.05, 0.36, 0.48
    k.put("Body", c(255, 205, 40), [
        sph(1, (0, cy, 0), scl=(rx, ry, rx), seg=18, rings=9),
    ])
    for y in (0.08, -0.14, -0.34):
        band(k, "Dark", DARK, (0, cy, 0), (rx, ry, rx), y, thick=0.075)
    k.put("Fuzz", c(255, 240, 190), [
        sph(0.1 + 0.02 * (i % 3), (math.cos(i * 2.4) * 0.2, 0.36 + 0.07 * (i % 3) - 0.05, math.sin(i * 2.4) * 0.2 + 0.03), seg=8, rings=4)
        for i in range(10)
    ])
    dark = [
        sph(0.25, (0, 0.62, 0.03), seg=12, rings=6),
        limb((0, -0.5, 0), (0, -0.72, 0), 0.08, 0.005, verts=8),
    ]
    for s in (1, -1):
        dark += [
            limb((s * 0.08, 0.76, 0.18), (s * 0.14, 0.9, 0.3), 0.02, 0.016, verts=5),
            limb((s * 0.14, 0.9, 0.3), (s * 0.2, 0.98, 0.46), 0.016, 0.014, verts=5),
            sph(0.04, (s * 0.2, 0.98, 0.46), seg=8, rings=4),
        ]
        for y in (0.35, 0.2, 0.05):
            dark += [
                limb((s * 0.12, y, -0.12), (s * 0.24, y + 0.03, -0.25), 0.03, 0.022, verts=6),
                limb((s * 0.24, y + 0.03, -0.25), (s * 0.26, y + 0.04, -0.38), 0.022, 0.016, verts=6),
            ]
    k.put("Dark", DARK, dark)
    eyes(k, 0.11, 0.76, 0.1, 0.095)
    for side, s in (("R", 1), ("L", -1)):
        k.put(f"Wing_{side}", c(230, 245, 255), [
            sph(0.34, (s * 0.3, 0.0, 0.36), scl=(1, 0.5, 0.06), rot=deg(0, s * -15, s * -12), seg=14, rings=6),
            sph(0.22, (s * 0.26, -0.18, 0.33), scl=(1, 0.5, 0.06), rot=deg(0, s * -15, s * -25), seg=12, rings=5),
        ])
    k.done()


def frog():
    k = Kit("frog")
    k.put("Body", c(90, 200, 70), [
        sph(0.5, (0, 0, 0.35), scl=(0.92, 1, 0.68), seg=18, rings=9),
        sph(0.3, (0, 0.36, 0.42), scl=(1.3, 0.9, 0.8), seg=12, rings=6),
        *mirrored(lambda s: sph(0.19, (s * 0.26, 0.24, 0.68), seg=12, rings=6)),
        *mirrored(lambda s: sph(0.07, (s * 0.1, 0.62, 0.52), seg=6, rings=3)),
    ])
    k.put("Belly", c(235, 245, 190), [
        sph(0.5, (0, 0.04, 0.2), scl=(0.78, 0.92, 0.5), seg=12, rings=6),
        sph(0.2, (0, 0.5, 0.26), scl=(1.1, 0.9, 0.7), seg=10, rings=5),
    ])
    legs = []
    for s in (1, -1):
        legs += [
            sph(0.26, (s * 0.44, -0.22, 0.22), scl=(0.8, 1.3, 0.75), seg=12, rings=6),
            limb((s * 0.5, -0.4, 0.2), (s * 0.58, 0.05, 0.08), 0.1, 0.075, verts=8),
            sph(0.16, (s * 0.58, 0.05, 0.04), scl=(1.2, 1.5, 0.4), seg=10, rings=5),
            limb((s * 0.3, 0.38, 0.22), (s * 0.36, 0.5, 0.08), 0.07, 0.06, verts=8),
            sph(0.1, (s * 0.36, 0.52, 0.04), scl=(1.2, 1.3, 0.45), seg=10, rings=5),
        ]
        for i in range(3):
            legs.append(sph(0.04, (s * (0.5 + 0.08 * i), 0.19 + 0.01 * i, 0.03), seg=6, rings=3))
            legs.append(sph(0.032, (s * (0.32 + 0.045 * (i - 1)), 0.62, 0.03), seg=6, rings=3))
    k.put("Legs", c(70, 170, 55), legs)
    dark = [
        torus(0.17, 0.02, (0, 0.62, 0.3), rot=deg(-70, 0, 0), seg=16, mseg=4),
        *[sph(0.045, (x, y, 0.35 + math.sqrt(max(0, 0.25 - x * x * 0.8 - y * y * 0.6)) * 0.62), scl=(1, 1, 0.5), seg=6, rings=3)
          for x, y in ((0.2, -0.05), (-0.18, 0.1), (0.05, -0.28), (-0.12, -0.3))],
        *mirrored(lambda s: sph(0.025, (s * 0.1, 0.68, 0.54), seg=6, rings=3)),
    ]
    k.put("Dark", DARK, dark)
    eyes(k, 0.26, 0.32, 0.76, 0.13)
    k.done()


def jelly():
    k = Kit("jelly")
    k.put("Bell", c(120, 220, 255), sph(0.6, (0, 0, 0.12), scl=(1, 1, 0.74), seg=20, rings=10))
    k.put("Core", c(255, 150, 210), [
        sph(0.12, (math.cos(i * 1.256) * 0.2, math.sin(i * 1.256) * 0.2, 0.2), scl=(1, 1, 0.8), seg=8, rings=4) for i in range(5)
    ])
    rim = [torus(0.5, 0.07, (0, 0, -0.1), seg=18, mseg=5)]
    rim += [sph(0.075, (math.cos(i * math.pi / 8) * 0.57, math.sin(i * math.pi / 8) * 0.57, -0.1), seg=8, rings=4) for i in range(16)]
    k.put("Rim", c(150, 230, 255), rim)
    strands = []
    for i in range(5):
        a = i * 2 * math.pi / 5 + math.pi / 5
        x, y = math.cos(a) * 0.34, math.sin(a) * 0.34
        pts = [(x, y, -0.1), (x * 1.15 + 0.06, y * 1.15, -0.42), (x * 0.95 - 0.06, y * 0.95, -0.72), (x * 1.05, y * 1.05, -1.0), (x * 0.92, y * 0.92, -1.24)]
        for j, (p, q) in enumerate(zip(pts, pts[1:])):
            strands.append(limb(p, q, 0.05 - 0.008 * j, 0.042 - 0.008 * j, verts=6))
    for i in range(4):
        a = i * math.pi / 2
        x, y = math.cos(a) * 0.14, math.sin(a) * 0.14
        pts = [(x, y, -0.1), (x * 1.3, y * 1.3, -0.4), (x * 0.8, y * 0.8, -0.65)]
        for j, (p, q) in enumerate(zip(pts, pts[1:])):
            strands.append(limb(p, q, 0.08 - 0.02 * j, 0.06 - 0.02 * j, verts=6))
            strands.append(sph(0.08 - 0.02 * j, q, scl=(1, 1, 0.9), seg=8, rings=4))
    k.put("Strands", c(190, 160, 255), strands)
    k.put("Dark", DARK, [
        *mirrored(lambda s: sph(0.075, (s * 0.18, 0.56, 0.18), seg=10, rings=5)),
        torus(0.08, 0.018, (0, 0.55, 0.02), rot=deg(-60, 0, 0), seg=12, mseg=4),
    ])
    k.put("EyeWhite", WHITE, mirrored(lambda s: sph(0.025, (s * 0.2, 0.62, 0.22), seg=6, rings=3)))
    k.done()


def comet():
    k = Kit("comet")
    k.put("Head", c(170, 235, 255), [
        sph(0.42, (0, 0, 0), seg=18, rings=9),
        *[sph(0.09 + 0.02 * (i % 2), (math.cos(i * 1.7) * 0.34, -0.1 - 0.16 * math.sin(i * 0.9), math.sin(i * 1.7) * 0.34), scl=(1, 1, 0.8), seg=8, rings=4)
          for i in range(9)],
    ])
    k.put("Tail", c(120, 200, 255), [
        limb((0, -0.15, 0), (0, -1.9, 0.12), 0.4, 0.02, verts=16),
        *[sph(0.1 - 0.012 * i, (math.sin(i * 1.3) * 0.12, -2.0 - 0.28 * i, 0.12 + math.cos(i * 1.3) * 0.1), seg=8, rings=4) for i in range(6)],
    ])
    k.put("TailOuter", c(120, 200, 255), limb((0, -0.05, 0), (0, -1.35, 0.25), 0.5, 0.06, verts=16))
    eyes(k, 0.16, 0.34, 0.1, 0.09)
    k.put("Dark", DARK, sph(0.05, (0, 0.4, -0.12), scl=(1.8, 0.6, 0.7), seg=8, rings=4))
    k.done()


def cosmic():
    k = Kit("cosmic")
    star = [sph(0.33, (0, 0, 0), scl=(1, 0.75, 1), seg=18, rings=9)]
    for i in range(5):
        a = math.pi / 2 + i * 2 * math.pi / 5
        tip = (math.cos(a) * 0.82, 0, math.sin(a) * 0.82)
        star.append(limb((0, 0, 0), tip, 0.3, 0.07, verts=12))
        star.append(sph(0.07, tip, scl=(1, 0.8, 1), seg=8, rings=4))
        mid = (math.cos(a + math.pi / 5) * 0.34, 0, math.sin(a + math.pi / 5) * 0.34)
        star.append(sph(0.07, mid, seg=6, rings=3))
    k.put("Star", c(190, 120, 255), star)
    eyes(k, 0.13, 0.2, 0.08, 0.095)
    k.put("Dark", DARK, sph(0.05, (0, 0.25, -0.1), scl=(1.8, 0.6, 0.7), seg=8, rings=4))
    k.done()


BUILDERS = [butterfly, firefly, beetle, fish, salamander, ladybug, snail, bee, frog, jelly, comet, cosmic]


def main():
    reset()
    for build in BUILDERS:
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "creatures.glb"))
    # L'aperçu voit de l'avant du repère (+Z) : on retourne les créatures, qui regardent vers -Z.
    for g in Group.created:
        if g.name != "compass":
            g.root.rotation_euler = (0, 0, math.pi)
    showcase(os.path.join(out, "creatures_preview.png"), columns=4, spacing=3.4, label_dist=1.9, size=0.4, zoom=0.85)


if __name__ == "__main__":
    main()
