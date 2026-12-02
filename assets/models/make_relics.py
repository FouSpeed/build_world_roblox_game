# Les 4 reliques (RelicConfig : coins, leaves, recycle, build), modélisées par Blender, sans
# texture : le jeu donne les couleurs (voir src/client/World/RelicMeshes.luau). Mêmes formes que
# les blocs (RelicModels.luau) : centrées sur l'origine, environ 3,5 studs, leur face vers le
# joueur (+Z, d'où regarde la carte) ; elles tournent sur leur socle, donc symétriques avant/arrière.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_relics.py
# Produit, à côté de ce script : relics.glb (envoyé sur Roblox) et relics_preview.png.
#
# Rôles : Main (couleur de la relique), Shade (Main plus sombre), Gold, DarkGold, Glow (or clair
# lumineux), Shine (blanc lumineux), Metal, Dark.

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from blender_kit import P, Group, ball, box, compass, export, fix_normals, flat, here, preview, report, reset, ring, rod  # noqa: E402


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


# Couleurs fixes (le jeu met les mêmes) ; Main et Shade viennent de la relique.
FIXED = {
    "Gold": c(255, 205, 50),
    "DarkGold": c(215, 150, 25),
    "Glow": c(255, 232, 130),
    "Shine": c(250, 246, 232),
    "Metal": c(215, 222, 235),
    "Dark": c(60, 45, 40),
}


class Kit:
    """Une relique : ses pièces rangées par rôle, réunies en un groupe à la fin."""

    def __init__(self, name, main):
        self.name = name
        m = c(*main)
        self.colors = dict(FIXED)
        self.colors.update(Main=m, Shade=tuple(x * 0.7 for x in m))
        self.parts = {}

    def put(self, role, *objs):
        self.parts.setdefault(role, []).extend(flat(objs))

    def done(self):
        g = Group(self.name)
        for role, objs in self.parts.items():
            # le cristal garde ses facettes
            g.add(role, objs, self.colors[role], smooth=not (self.name == "leaves" and role == "Main"))


def mesh(faces):
    """Un objet fait de faces (listes de points Roblox) ; les points égaux sont partagés, et un
    point répété de suite compte une fois (une face à 4 points peut devenir un triangle)."""
    import bmesh

    me = bpy.data.meshes.new("poly")
    bm = bmesh.new()
    seen = {}

    def vert(p):
        key = tuple(round(v, 5) for v in p)
        if key not in seen:
            seen[key] = bm.verts.new(P(*p))
        return seen[key]

    for face in faces:
        vs = []
        for p in face:
            v = vert(p)
            if not vs or vs[-1] is not v:
                vs.append(v)
        if len(vs) > 2 and vs[0] is vs[-1]:
            vs.pop()
        if len(vs) >= 3:
            bm.faces.new(vs)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new("poly", me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def prism(points, z0, z1, at=(0, 0)):
    """Une forme plate vue de face (points (x, y) autour de `at`, en étoile depuis `at`),
    épaisse de z0 à z1."""
    ax, ay = at
    n = len(points)
    faces = []
    for i in range(n):
        (x1, y1), (x2, y2) = points[i], points[(i + 1) % n]
        faces.append([(ax, ay, z1), (x1, y1, z1), (x2, y2, z1)])
        faces.append([(ax, ay, z0), (x2, y2, z0), (x1, y1, z0)])
        faces.append([(x1, y1, z0), (x2, y2, z0), (x2, y2, z1), (x1, y1, z1)])
    return mesh(faces)


def star_points(at, outer, inner, tips=5, turn=math.pi / 2):
    ax, ay = at
    out = []
    for i in range(tips * 2):
        r = outer if i % 2 == 0 else inner
        a = turn + i * math.pi / tips
        out.append((ax + math.cos(a) * r, ay + math.sin(a) * r))
    return out


def star(at, outer, inner, z, depth, tips=5):
    """Une étoile en relief sur chaque face, à la profondeur z (et -z)."""
    pts = star_points(at, outer, inner, tips)
    return [prism(pts, z - 0.02, z + depth, at), prism(pts, -z - depth, -z + 0.02, at)]


def coin(k, center, diameter, thick, axis=(0, 0, 1)):
    """Une pièce : son disque (Main) et son bord relevé (DarkGold), le long de `axis`."""
    x, y, z = center
    ax, ay, az = axis
    n = math.sqrt(ax * ax + ay * ay + az * az)
    h = thick / 2 / n
    k.put("Main", rod((x - ax * h, y - ay * h, z - az * h), (x + ax * h, y + ay * h, z + az * h), diameter, verts=36))
    rim = ring(diameter, thick * 1.3, (x, y, z), axis="z", seg=36, mseg=8)
    if (ax, ay) != (0, 0):
        # l'axe propre du tore (Z de Blender) tourné vers `axis`
        rim.rotation_euler = P(ax, ay, az).to_track_quat("Z", "Y").to_euler()
    k.put("DarkGold", rim)


# --- Les reliques ------------------------------------------------------------------------------


def coins():
    """Grande pièce d'or frappée d'une étoile, avec deux petites pièces qui l'accompagnent."""
    k = Kit("coins", (255, 205, 50))
    coin(k, (0, 0, 0), 3.0, 0.34)
    k.put("DarkGold", ring(2.15, 0.08, (0, 0, 0.17), axis="z", seg=32, mseg=4), ring(2.15, 0.08, (0, 0, -0.17), axis="z", seg=32, mseg=4))
    k.put("Glow", star((0, 0), 0.8, 0.36, 0.17, 0.1))
    coin(k, (-1.45, -1.25, 0.35), 1.05, 0.2, axis=(0.35, 0.25, 1))
    coin(k, (1.5, -1.05, -0.3), 0.85, 0.18, axis=(-0.3, 0.3, 1))
    k.done()


def leaves():
    """Feuille de cristal à facettes : une arête au milieu de chaque face, des nervures lumineuses."""
    k = Kit("leaves", (90, 220, 130))
    # (hauteur, demi-largeur) de la pointe à la queue
    levels = [(2.0, 0), (1.35, 0.78), (0.6, 1.2), (-0.2, 1.15), (-0.9, 0.7), (-1.35, 0)]
    ridge = 0.32

    def rf(i, s=1):
        y, w = levels[i]
        return (0, y, s * ridge * w / 1.2)

    def edge(i, s):
        y, w = levels[i]
        return (s * w, y, 0)

    faces = []
    for i in range(len(levels) - 1):
        for side in (1, -1):
            for face in (1, -1):
                quad = [rf(i, face), rf(i + 1, face), edge(i + 1, side), edge(i, side)]
                faces.append(quad if side * face > 0 else quad[::-1])
    k.put("Main", mesh(faces))
    # Nervures : la grande sur l'arête, deux petites de chaque côté, sur les deux faces
    veins = []
    for face in (1, -1):
        lift = lambda p, f=face: (p[0], p[1], p[2] + f * 0.04)  # noqa: E731
        for i in range(len(levels) - 1):
            veins.append(rod(lift(rf(i, face)), lift(rf(i + 1, face)), 0.11, verts=6))
        for i in (1, 2, 3):
            start = rf(i + 1, face) if i < 3 else rf(i, face)
            for side in (1, -1):
                tip = edge(i, side)
                end = tuple(a + (b - a) * 0.62 for a, b in zip(start, tip))
                veins.append(rod(lift(start), lift(end), 0.08, verts=6))
    k.put("Shine", veins)
    k.put("Shade", rod((0, -1.25, 0), (0.3, -2.05, 0), 0.24, 0.16, verts=10))
    k.done()


def gear(k, center, radius, teeth, body, hub, turn=0.0):
    x, y, _ = center
    k.put(body, rod((x, y, -0.28), (x, y, 0.28), radius * 2, verts=36))
    tooth = radius * 2 * math.pi / teeth * 0.5
    for i in range(teeth):
        a = turn + i * math.pi * 2 / teeth
        at = (x + math.cos(a) * (radius + 0.18), y + math.sin(a) * (radius + 0.18), 0)
        k.put(body, box((tooth, 0.5, 0.5), at, rot=(0, 0, a - math.pi / 2), round_=0.07))
    k.put(hub, rod((x, y, -0.4), (x, y, 0.4), radius * 0.9, verts=28, round_=0.04))


def recycle():
    """Deux engrenages dorés qui s'emboîtent : le grand garde la couleur de la relique au centre."""
    k = Kit("recycle", (255, 160, 40))
    big, small = (-0.4, -0.35, 0), (1.3, 1.25, 0)
    gear(k, big, 1.25, 10, "Gold", "Main")
    gear(k, small, 0.62, 7, "DarkGold", "Main", turn=math.pi / 7 + 0.35)
    for x, y, _ in (big, small):
        k.put("Dark", rod((x, y, -0.5), (x, y, 0.5), 0.36 if (x, y) == big[:2] else 0.22, verts=16))
    k.put("DarkGold", ring(1.6, 0.14, (big[0], big[1], 0.29), axis="z", seg=32, mseg=4), ring(1.6, 0.14, (big[0], big[1], -0.29), axis="z", seg=32, mseg=4))
    k.put("Glow", ball(0.3, (big[0], big[1], 0.5), seg=10, rings=5), ball(0.3, (big[0], big[1], -0.5), seg=10, rings=5))
    k.done()


def build():
    """Truelle étoilée : lame d'acier, manche de la couleur de la relique, pommeau doré."""
    k = Kit("build", (255, 110, 100))
    blade = [(0, -2.0), (1.15, -0.35), (1.05, 0.02), (0.3, 0.18), (-0.3, 0.18), (-1.05, 0.02), (-1.15, -0.35)]
    k.put("Metal", prism(blade, -0.1, 0.1, at=(0, -0.45)))
    k.put("DarkGold", rod((0, 0.1, 0), (0, 0.6, 0), 0.22, verts=10))
    k.put("Gold", rod((0, 0.55, 0), (0, 0.85, 0), 0.5, verts=16, round_=0.05), ball(0.7, (0, 2.0, 0), seg=14, rings=7))
    k.put("Main", rod((0, 0.82, 0), (0, 1.8, 0), 0.6, 0.52, verts=16, round_=0.08))
    k.put("Glow", star((0, -0.7), 0.5, 0.22, 0.1, 0.08))
    k.put("Shine", star((0.95, 1.45), 0.36, 0.1, 0.0, 0.08, tips=4), star((-0.85, 1.0), 0.26, 0.07, 0.0, 0.06, tips=4))
    k.done()


def main():
    reset()
    for make in (coins, leaves, recycle, build):
        make()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "relics.glb"))
    preview(os.path.join(out, "relics_preview.png"), columns=4, spacing=5.5, ortho=24.0, facing=1)


main()
