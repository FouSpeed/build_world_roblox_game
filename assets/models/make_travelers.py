# Les voyageurs du ciel (on appuie dessus pour un bonus), style film de science-fiction, sans
# texture : le jeu donne les couleurs et les matières (voir src/client/World/TravelerView.luau).
# Cinq engins : ship, rocket, saucer, satellite, asteroid.
# Repère Roblox : X à droite, Y en haut, le nez vers -Z.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_travelers.py
# Produit, à côté de ce script : travelers.glb (envoyé sur Roblox) et travelers_preview.png.

import math
import os
import random
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from blender_kit import P, Group, ball, box, compass, export, fix_normals, flat, here, report, reset, ring, rod  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


COLORS = dict(
    Hull=c(142, 150, 162),  # métal principal
    Plate=c(184, 190, 200),  # plaques plus claires
    Dark=c(54, 60, 74),  # creux, tuyères, dessous
    Accent=c(188, 66, 52),  # bandes de peinture
    Glass=c(56, 120, 170),  # verrière
    Glow=c(120, 225, 255),  # réacteurs et hublots
    RedLight=c(255, 70, 60),
    GreenLight=c(80, 255, 130),
    Gold=c(204, 160, 66),  # la feuille dorée du satellite
    Panel=c(34, 66, 130),  # les panneaux solaires
    Rock=c(128, 112, 100),
    RockDark=c(84, 72, 68),
)


def mesh(verts, faces):
    """Un objet fait de points Roblox et de faces."""
    data = bpy.data.meshes.new("m")
    data.from_pydata([P(*v) for v in verts], [], faces)
    obj = bpy.data.objects.new("m", data)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(data)
    bm.free()
    return obj


def edges(obj, width):
    """Arêtes cassées, pour accrocher la lumière."""
    if width <= 0:
        return obj
    mod = obj.modifiers.new("bevel", "BEVEL")
    mod.width, mod.segments, mod.limit_method = width, 1, "ANGLE"
    return obj


def loft(sections, width=0.08):
    """Une coque : des tranches (z, demi-largeur, haut, bas) à huit côtés, reliées entre elles."""
    verts, faces = [], []
    for z, w, top, bottom in sections:
        mid = (top + bottom) / 2
        verts += [
            (w * 0.45, top, z), (w * 0.85, mid + (top - mid) * 0.55, z), (w, mid, z),
            (w * 0.7, bottom, z), (-w * 0.7, bottom, z), (-w, mid, z),
            (-w * 0.85, mid + (top - mid) * 0.55, z), (-w * 0.45, top, z),
        ]
    for s in range(len(sections) - 1):
        a, b = s * 8, (s + 1) * 8
        faces += [(a + i, a + (i + 1) % 8, b + (i + 1) % 8, b + i) for i in range(8)]
    faces.append(tuple(range(8)))
    last = (len(sections) - 1) * 8
    faces.append(tuple(last + i for i in reversed(range(8))))
    return edges(mesh(verts, faces), width)


def plate(outline, y, thickness, droop=0.0, width=0.05):
    """Une plaque à plat : `outline` en (x, z), épaisse de `thickness` ; `droop` : de combien
    elle descend par stud en s'écartant du milieu."""
    n = len(outline)
    verts = [(x, y - abs(x) * droop + side * thickness / 2, z) for side in (1, -1) for x, z in outline]
    faces = [tuple(range(n)), tuple(n + i for i in reversed(range(n)))]
    faces += [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    return edges(mesh(verts, faces), width)


def fin(outline, x, thickness, lean=0.0, width=0.04):
    """Une dérive debout : `outline` en (y, z) ; `lean` : de combien elle penche par stud."""
    n = len(outline)
    verts = [(x + y * lean + side * thickness / 2, y, z) for side in (1, -1) for y, z in outline]
    faces = [tuple(range(n)), tuple(n + i for i in reversed(range(n)))]
    faces += [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    return edges(mesh(verts, faces), width)


class Kit:
    """Un engin : ses pièces rangées par rôle, réunies en un groupe à la fin."""

    def __init__(self, name):
        self.name, self.parts = name, {}

    def put(self, role, *objs):
        self.parts.setdefault(role, []).extend(flat(objs))

    def done(self, smooth=True):
        group = Group(self.name)
        for role, objs in self.parts.items():
            group.add(role, objs, COLORS[role], smooth=smooth)


def ship():
    """Le vaisseau : environ 20 studs de long, 17 d'envergure."""
    kit = Kit("ship")
    # Le fuselage, nez effilé, ventre sombre.
    kit.put("Hull", loft([
        (-10.2, 0.12, 0.05, -0.2), (-7.5, 0.85, 0.55, -0.55), (-4.0, 1.5, 1.15, -0.85),
        (0.0, 2.05, 1.35, -1.0), (4.5, 2.2, 1.25, -1.0), (7.0, 1.75, 0.95, -0.75),
    ]))
    kit.put("Dark", loft([(-5.0, 0.7, -0.6, -1.15), (0.0, 1.3, -0.7, -1.4), (6.0, 1.2, -0.6, -1.15)]))
    # La verrière et son montant.
    kit.put("Glass", loft([(-6.4, 0.18, 0.75, 0.5), (-4.8, 0.72, 1.55, 0.8), (-3.0, 0.8, 1.78, 1.0), (-1.9, 0.5, 1.5, 1.1)], 0.04))
    kit.put("Dark", loft([(-3.25, 0.86, 1.82, 1.05), (-3.0, 0.86, 1.84, 1.05)], 0.02))
    # L'épine dorsale et ses petits volumes.
    kit.put("Plate", loft([(-1.9, 0.55, 1.55, 1.0), (1.0, 0.85, 1.85, 1.1), (5.0, 0.8, 1.7, 1.0), (6.6, 0.45, 1.3, 0.8)]))
    for x, y, z, sx, sy, sz in [
        (0.35, 1.9, 0.6, 0.5, 0.22, 0.9), (-0.4, 1.9, 1.7, 0.45, 0.18, 0.7), (0.0, 1.92, 3.0, 0.9, 0.2, 0.5),
        (-0.3, 1.86, 4.1, 0.35, 0.25, 0.8), (0.42, 1.82, 4.6, 0.3, 0.2, 0.5),
    ]:
        kit.put("Dark", box((sx, sy, sz), (x, y, z), round_=0.05))
    kit.put("Dark", rod((0, 1.8, 2.2), (0, 3.2, 3.1), 0.09, 0.05, verts=6))

    for side in (1, -1):
        def mirrored(outline):
            return [(x * side, z) for x, z in outline]

        # L'aile en flèche, sa plaque claire et sa bande de peinture.
        kit.put("Hull", plate(mirrored([(1.6, -1.8), (8.4, 3.2), (8.5, 5.2), (5.2, 5.0), (1.8, 5.8)]), -0.15, 0.36, 0.07))
        kit.put("Plate", plate(mirrored([(2.6, 0.4), (6.2, 3.0), (6.3, 4.3), (2.7, 4.7)]), 0.07, 0.1, 0.07, 0.02))
        kit.put("Accent", plate(mirrored([(6.8, 2.5), (7.5, 3.0), (7.6, 4.9), (6.9, 4.9)]), 0.07, 0.1, 0.07, 0.02))
        kit.put("Dark", plate(mirrored([(2.2, 5.0), (5.0, 4.75), (5.0, 5.35), (2.2, 5.95)]), -0.15, 0.2, 0.07, 0.02))
        # Le canon et le feu de position en bout d'aile (rouge à gauche, vert à droite).
        kit.put("Dark", rod((8.5 * side, -0.7, 0.4), (8.5 * side, -0.7, 5.2), 0.34, 0.46, verts=10, round_=0.05))
        kit.put("Plate", rod((8.5 * side, -0.7, -0.9), (8.5 * side, -0.7, 0.4), 0.14, verts=8))
        kit.put("GreenLight" if side == 1 else "RedLight", ball(0.46, (8.5 * side, -0.7, 5.35), seg=10, rings=6))
        # Le petit plan avant.
        kit.put("Plate", plate(mirrored([(1.0, -6.3), (3.1, -4.5), (3.1, -3.9), (1.2, -4.3)]), -0.1, 0.18, 0.05, 0.03))

        # La nacelle du réacteur : entrée d'air, bagues, tuyère et flamme bleue.
        x = 2.9 * side
        kit.put("Hull", rod((x, 0.15, 0.6), (x, 0.15, 7.6), 1.9, 2.1, verts=16, round_=0.12))
        kit.put("Plate", ring(1.85, 0.32, (x, 0.15, 0.62), axis="z", seg=16))
        kit.put("Dark", rod((x, 0.15, 0.5), (x, 0.15, 0.68), 1.55, verts=16))
        kit.put("Plate", ball(0.7, (x, 0.15, 0.55), seg=10, rings=6))
        for z in (2.6, 5.6):
            kit.put("Dark", ring(2.06, 0.14, (x, 0.15, z), axis="z", seg=16))
        kit.put("Accent", ring(2.04, 0.2, (x, 0.15, 3.1), axis="z", seg=16))
        kit.put("Dark", rod((x, 0.15, 7.6), (x, 0.15, 8.7), 1.9, 1.55, verts=16, round_=0.05))
        kit.put("Glow", rod((x, 0.15, 8.6), (x, 0.15, 8.76), 1.25, verts=16))
        kit.put("Plate", ball(0.55, (x, 0.15, 8.75), seg=10, rings=6))
        # La dérive, penchée vers l'extérieur.
        kit.put("Hull", fin([(0.9, 3.6), (3.6, 6.4), (3.6, 7.6), (0.9, 7.4)], 2.6 * side, 0.2, 0.28 * side))
        kit.put("Accent", fin([(2.9, 5.9), (3.45, 6.45), (3.45, 7.55), (2.9, 7.52)], 2.6 * side, 0.26, 0.28 * side))
        # Trois hublots allumés sur le flanc.
        for z in (-1.2, -0.3, 0.6):
            kit.put("Glow", box((0.12, 0.22, 0.42), (1.9 * side + z * 0.06 * side, 0.42, z), round_=0.03))

    # La tuyère centrale.
    kit.put("Dark", rod((0, 0.05, 6.8), (0, 0.05, 7.9), 1.9, 1.5, verts=8, round_=0.06))
    kit.put("Glow", rod((0, 0.05, 7.8), (0, 0.05, 7.96), 1.15, verts=8))
    kit.done()


def lathe(profile, segments=32, width=0.04):
    """Une forme de révolution autour de l'axe Y : `profile` en (rayon, hauteur), de bas en haut."""
    verts = []
    for radius, y in profile:
        for i in range(segments):
            a = 2 * math.pi * i / segments
            verts.append((math.cos(a) * radius, y, math.sin(a) * radius))
    faces = []
    for k in range(len(profile) - 1):
        low, high = k * segments, (k + 1) * segments
        faces += [(low + i, low + (i + 1) % segments, high + (i + 1) % segments, high + i) for i in range(segments)]
    faces.append(tuple(range(segments)))
    top = (len(profile) - 1) * segments
    faces.append(tuple(top + i for i in reversed(range(segments))))
    return edges(mesh(verts, faces), width)


def rocket():
    """La fusée : environ 21 studs, nez vers -Z, deux propulseurs sur les côtés."""
    kit = Kit("rocket")

    def tube(z0, z1, d0, d1=None, x=0.0, y=0.0, verts=20, round_=0.06):
        return rod((x, y, z0), (x, y, z1), d0, d1, verts=verts, round_=round_)

    # Le nez, en trois tronçons, et sa pointe.
    kit.put("Plate", tube(-11.0, -9.6, 0.15, 1.3), tube(-9.6, -7.6, 1.3, 2.7), tube(-7.6, -5.6, 2.7, 3.4))
    kit.put("Dark", tube(-11.6, -10.9, 0.04, 0.2, verts=8, round_=0))
    # Le corps, ses bagues et ses bandes.
    kit.put("Hull", tube(-5.6, 6.4, 3.4))
    for z, w in [(-5.5, 0.3), (-1.2, 0.18), (2.6, 0.18), (6.2, 0.4)]:
        kit.put("Dark", tube(z - w / 2, z + w / 2, 3.54))
    kit.put("Accent", tube(-4.9, -4.1, 3.46), tube(4.6, 4.9, 3.46))
    # Les hublots, sur les deux flancs et le dessus.
    for z in (-3.0, -1.9, -0.4):
        for x, y in [(1.7, 0.0), (-1.7, 0.0), (0.0, 1.7)]:
            if y:
                kit.put("Dark", ring(0.66, 0.14, (x, y, z), axis="y", seg=14))
                kit.put("Glow", ball(0.55, (x, y - 0.14, z), scl=(1, 0.6, 1), seg=12, rings=6))
            else:
                kit.put("Dark", ring(0.66, 0.14, (x, y, z), axis="x", seg=14))
                kit.put("Glow", ball(0.55, (x * 0.92, y, z), scl=(0.6, 1, 1), seg=12, rings=6))
    # Des trappes et des conduites.
    for x, y, z, sx, sy, sz in [(0.0, 1.74, 2.0, 0.9, 0.12, 1.6), (0.0, 1.72, 3.9, 0.6, 0.14, 0.9), (0.0, -1.74, 0.5, 1.0, 0.12, 2.2)]:
        kit.put("Plate", box((sx, sy, sz), (x, y, z), round_=0.04))
    for x in (0.9, -0.9):
        kit.put("Dark", rod((x, 1.5, -1.0), (x, 1.5, 5.8), 0.16, verts=6))
    # La tuyère.
    kit.put("Dark", tube(6.4, 7.2, 2.9, 2.3), tube(7.2, 8.4, 1.8, 2.7, round_=0.03))
    kit.put("Glow", tube(8.3, 8.45, 2.3))
    # Les propulseurs latéraux.
    for side in (1, -1):
        x = 2.5 * side
        kit.put("Plate", tube(-2.2, -0.4, 0.2, 1.5, x=x, verts=14))
        kit.put("Hull", tube(-0.4, 6.8, 1.5, x=x, verts=14))
        kit.put("Accent", tube(0.1, 0.5, 1.56, x=x, verts=14))
        kit.put("Dark", tube(6.8, 8.0, 1.1, 1.55, x=x, verts=14))
        kit.put("Glow", tube(7.9, 8.05, 1.25, x=x, verts=14))
        for z in (0.8, 5.4):
            kit.put("Dark", box((0.7, 0.4, 0.5), (1.9 * side, 0, z), round_=0.05))
        kit.put("GreenLight" if side == 1 else "RedLight", ball(0.4, (3.3 * side, 0, 5.6), seg=10, rings=6))
    # Les dérives, en haut et en bas.
    for up in (1, -1):
        kit.put("Hull", fin([(1.5 * up, 2.4), (4.4 * up, 6.4), (4.4 * up, 7.9), (1.5 * up, 6.9)], 0, 0.24))
        kit.put("Accent", fin([(3.5 * up, 5.2), (4.3 * up, 6.3), (4.3 * up, 7.8), (3.5 * up, 7.5)], 0, 0.3))
    kit.done()


def saucer():
    """La soucoupe : 20 studs de large, coupole vitrée, feux tout autour."""
    kit = Kit("saucer")
    kit.put("Hull", lathe([(2.6, -1.35), (6.0, -1.05), (9.2, -0.4), (10.0, 0.0), (9.4, 0.35), (6.2, 1.15), (3.8, 1.6)], 48, 0.06))
    kit.put("Dark", lathe([(9.75, -0.2), (10.12, -0.06), (10.12, 0.12), (9.75, 0.24)], 48, 0.02))
    kit.put("Plate", lathe([(3.7, 1.55), (4.4, 1.6), (4.2, 1.95), (3.3, 2.05)], 48, 0.04))
    kit.put("Glass", lathe([(3.15, 1.95), (3.0, 2.7), (2.4, 3.4), (1.4, 3.85), (0.2, 4.0)], 32, 0.0))
    kit.put("Dark", ring(5.6, 0.2, (0, 2.85, 0), seg=32))
    kit.put("Dark", rod((0, 3.9, 0), (0, 5.4, 0), 0.18, 0.06, verts=8))
    kit.put("RedLight", ball(0.42, (0, 5.4, 0), seg=10, rings=6))
    # Le dessous : bagues et grand propulseur lumineux.
    kit.put("Dark", lathe([(1.9, -1.95), (3.0, -1.7), (3.2, -1.3)], 32, 0.05))
    kit.put("Plate", ring(7.4, 0.5, (0, -1.28, 0), seg=40), ring(13.6, 0.34, (0, -0.74, 0), seg=48))
    kit.put("Glow", lathe([(1.5, -2.02), (1.75, -1.9)], 32, 0.0), ring(5.2, 0.22, (0, -1.46, 0), seg=40))
    # Les plaques du dessus et les feux sur le pourtour.
    for i in range(12):
        a = 2 * math.pi * i / 12
        cx, cz = math.cos(a), math.sin(a)
        kit.put("Glow", ball(0.75, (cx * 9.5, 0.3, cz * 9.5), scl=(1, 0.6, 1), seg=10, rings=6))
        b = a + math.pi / 12
        kit.put("Plate" if i % 2 else "Dark", rod((math.cos(b) * 4.6, 1.52, math.sin(b) * 4.6), (math.cos(b) * 8.7, 0.58, math.sin(b) * 8.7), 0.34, 0.22, verts=6))
    kit.done()


def satellite():
    """Le satellite : un corps doré, deux grands panneaux solaires (22 studs), une parabole."""
    kit = Kit("satellite")
    kit.put("Gold", box((3.4, 3.4, 4.6), (0, 0, 0), round_=0.18))
    kit.put("Plate", box((3.6, 0.35, 4.8), (0, 1.75, 0), round_=0.08), box((3.6, 0.35, 4.8), (0, -1.75, 0), round_=0.08))
    for z in (-1.5, 0.2, 1.7):
        kit.put("Dark", box((3.52, 1.0, 0.7), (0, 0.1, z), round_=0.05))
    kit.put("Glow", box((3.58, 0.18, 0.5), (0, 0.9, -1.5), round_=0.02), box((3.58, 0.18, 0.5), (0, -0.7, 1.7), round_=0.02))
    for side in (1, -1):
        kit.put("Plate", rod((1.7 * side, 0, 0), (3.4 * side, 0, 0), 0.36, verts=8))
        for k in range(3):
            x = side * (4.9 + k * 3.05)
            kit.put("Dark", box((2.95, 0.14, 4.3), (x, 0, 0), round_=0.02))
            for i in range(3):
                for j in range(4):
                    kit.put("Panel", box((0.86, 0.2, 0.95), (x + (i - 1) * 0.93, 0, (j - 1.5) * 1.03), round_=0.015))
        kit.put("Plate", rod((3.4 * side, 0, 2.2), (12.5 * side, 0, 2.2), 0.14, verts=6), rod((3.4 * side, 0, -2.2), (12.5 * side, 0, -2.2), 0.14, verts=6))
        kit.put("GreenLight" if side == 1 else "RedLight", ball(0.45, (12.6 * side, 0, 0), seg=10, rings=6))
    # La parabole, tournée vers l'avant et un peu vers le haut, et son bras.
    dish = lathe([(0.25, 0.0), (1.2, 0.18), (2.0, 0.65), (2.45, 1.15), (2.3, 1.2), (1.85, 0.8), (1.1, 0.38), (0.2, 0.22)], 28, 0.02)
    dish.rotation_euler = (math.radians(70), 0, 0)
    dish.location = P(0, 1.4, -3.1)
    kit.put("Plate", dish)
    kit.put("Dark", rod((0, 0.9, -2.3), (0, 1.5, -3.2), 0.4, verts=8), rod((0, 1.55, -3.3), (0, 2.4, -5.0), 0.12, verts=6))
    kit.put("Glow", ball(0.4, (0, 2.4, -5.0), seg=10, rings=6))
    # Les antennes et le petit propulseur arrière.
    for x, y in [(1.2, 1.9), (-1.2, 1.9)]:
        kit.put("Plate", rod((x, y, 1.4), (x * 2.0, y + 2.6, 2.4), 0.12, 0.05, verts=6))
    kit.put("Dark", rod((0, 0, 2.3), (0, 0, 3.2), 1.1, 1.7, verts=14, round_=0.03))
    kit.done()


def asteroid():
    """L'astéroïde : un rocher bosselé d'environ 17 studs, creusé de cratères, et deux éclats."""
    from mathutils import Vector, noise

    rng = random.Random(4)

    def rock(radius, centre, scale, craters, detail, seed):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1)
        obj = bpy.context.active_object
        holes = []
        for _ in range(craters):
            at = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
            holes.append((at, rng.uniform(0.22, 0.5)))
        dark = []
        for vert in obj.data.vertices:
            n = vert.co.normalized()
            bump = noise.fractal(n * 1.6 + Vector((seed, 0, 0)), 0.6, 2.2, 4)
            height = 1 + bump * 0.2
            hollow = False
            for at, size in holes:
                near = (n - at).length / size
                if near < 1:
                    height -= (1 - near * near) * size * 0.3
                    hollow = near < 0.75
                elif near < 1.3:
                    height += (1.3 - near) * size * 0.12
            vert.co = n * height * radius
            dark.append(hollow or noise.fractal(n * 2.7 + Vector((0, seed, 0)), 0.7, 2.0, 3) > 0.35)
        obj.scale = scale
        obj.location = P(*centre)
        # Deux teintes : les faces sombres partent dans un second objet.
        shade = obj.copy()
        shade.data = obj.data.copy()
        bpy.context.scene.collection.objects.link(shade)
        for part, keep_dark in ((obj, False), (shade, True)):
            bm = bmesh.new()
            bm.from_mesh(part.data)
            bm.verts.ensure_lookup_table()
            gone = [f for f in bm.faces if (sum(dark[v.index] for v in f.verts) >= 2) != keep_dark]
            bmesh.ops.delete(bm, geom=gone, context="FACES")
            bm.to_mesh(part.data)
            bm.free()
        return obj, shade

    kit = Kit("asteroid")
    for radius, centre, scale, craters, detail, seed in [
        (7.6, (0, 0, 0), (1.15, 0.9, 0.85), 11, 4, 3.0),
        (1.5, (9.5, 3.0, 4.0), (1.2, 0.8, 1.0), 2, 3, 9.0),
        (1.0, (-8.0, -3.5, 7.0), (1.0, 1.1, 0.8), 1, 3, 15.0),
    ]:
        light, shade = rock(radius, centre, scale, craters, detail, seed)
        kit.put("Rock", light)
        kit.put("RockDark", shade)
    kit.done(smooth=False)


def srgb_to_linear(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def preview(path, direction):
    """Chaque engin seul, en perspective depuis `direction` (repère Roblox), sur fond transparent."""
    from mathutils import Vector

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    shading = scene.display.shading
    shading.light, shading.color_type = "STUDIO", "MATERIAL"
    shading.show_cavity, shading.cavity_type = True, "BOTH"
    shading.show_shadows = True
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = 900, 640
    data = bpy.data.cameras.new("cam")
    data.lens = 65
    camera = bpy.data.objects.new("cam", data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    at = P(*direction).normalized() * 50
    camera.location = at
    camera.rotation_euler = (Vector((0, 0, 0)) - at).to_track_quat("-Z", "Y").to_euler()
    groups = [o for o in scene.objects if o.type == "EMPTY" and o.parent is None and o.name != "compass"]
    for shown in groups:
        for group in groups:
            for part in group.children:
                part.hide_render = group != shown or part.name.endswith("Origin")
        scene.render.filepath = path.format(shown.name)
        bpy.ops.render.render(write_still=True)


reset()
ship()
rocket()
saucer()
satellite()
asteroid()
compass()
fix_normals()
report()
export(os.path.join(here(__file__), "travelers.glb"))
for material in bpy.data.materials:  # pour l'aperçu : les couleurs telles qu'écrites
    r, g, b, a = material.diffuse_color
    material.diffuse_color = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), a)
preview(os.path.join(here(__file__), "shot_{}.png"), (0.75, 0.55, -1.0))
