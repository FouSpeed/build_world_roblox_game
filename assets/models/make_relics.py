# Les 4 reliques (RelicConfig : coins, leaves, recycle, build), modélisées par Blender, sans
# texture : le jeu donne les couleurs (voir src/client/World/RelicMeshes.luau). Mêmes formes que
# les blocs (RelicModels.luau) : centrées sur l'origine, environ 3,5 studs, leur face vers le
# joueur (+Z, d'où regarde la carte) ; elles tournent sur leur socle, donc symétriques avant/arrière.
# Style « arrondi premium » (v2, 12/2026) : bords biseautés, cannelures, boulons, nervures fines.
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
from mathutils import Matrix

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


def place(objs, center=(0, 0, 0), axis=(0, 0, 1)):
    """Déplace des pièces faites autour de l'origine, axe Z : l'axe Z va vers `axis`, puis le
    tout se pose en `center` (repère Roblox)."""
    q = P(0, 0, 1).rotation_difference(P(*axis).normalized())
    m = Matrix.Translation(P(*center)) @ q.to_matrix().to_4x4()
    for o in flat(objs):
        o.matrix_world = m @ o.matrix_world


def coin(k, center, diameter, thick, axis=(0, 0, 1), emblem=True):
    """Une pièce frappée : disque (Main), bord cannelé et relevé (DarkGold), marche en relief,
    perles (Gold) et étoile (Glow), des deux côtés. Le tout le long de `axis`."""
    d, t = diameter, thick
    h = t / 2
    parts = {"Main": [], "DarkGold": [], "Gold": [], "Glow": []}
    parts["Main"].append(rod((0, 0, -h), (0, 0, h), d, verts=40, round_=0.03))
    parts["DarkGold"].append(ring(d, t * 1.35, (0, 0, 0), axis="z", seg=40, mseg=8))
    # cannelures autour du bord
    n = max(18, int(d * 14))
    for i in range(n):
        a = i * math.tau / n
        r = d / 2 + t * 0.62
        parts["DarkGold"].append(box((t * 0.5, d * 0.035, t * 0.9), (math.cos(a) * r, math.sin(a) * r, 0), rot=(0, 0, a), round_=0))
    for s in (1, -1):
        z = s * h
        # marche en relief et filet intérieur
        parts["Gold"].append(rod((0, 0, z), (0, 0, z + s * 0.06), d * 0.74, verts=36, round_=0.015))
        parts["DarkGold"].append(ring(d * 0.76, 0.07 * d / 2 + 0.03, (0, 0, z + s * 0.03), axis="z", seg=36, mseg=4))
        # perles entre le filet et le bord
        pearls = max(8, int(d * 5))
        for i in range(pearls):
            a = i * math.tau / pearls
            r = d * 0.43
            parts["Gold"].append(ball(d * 0.05 + 0.04, (math.cos(a) * r, math.sin(a) * r, z + s * 0.01), scl=(1, 1, 0.5), seg=8, rings=4))
    if emblem:
        parts["Glow"].extend(star((0, 0), d * 0.27, d * 0.12, h + 0.05, 0.08))
    for role, objs in parts.items():
        place(objs, center, axis)
        k.put(role, objs)


# --- Les reliques ------------------------------------------------------------------------------


def coins():
    """Grande pièce d'or frappée d'une étoile, avec deux petites pièces qui l'accompagnent."""
    k = Kit("coins", (255, 205, 50))
    coin(k, (0, 0, 0), 3.0, 0.34)
    coin(k, (-1.45, -1.25, 0.35), 1.05, 0.2, axis=(0.35, 0.25, 1))
    coin(k, (1.5, -1.05, -0.3), 0.85, 0.18, axis=(-0.3, 0.3, 1))
    # éclats de lumière autour de la pile
    k.put("Shine", star((1.2, 1.35), 0.3, 0.08, 0.05, 0.05, tips=4), star((-1.35, 1.1), 0.22, 0.06, 0.05, 0.04, tips=4))
    k.done()


def leaves():
    """Feuille de cristal à facettes : une arête au milieu de chaque face, des nervures lumineuses,
    un liseré, une goutte de rosée et une tige."""
    k = Kit("leaves", (90, 220, 130))
    # (hauteur, demi-largeur) de la pointe à la queue
    levels = [(2.05, 0), (1.7, 0.5), (1.3, 0.92), (0.85, 1.2), (0.3, 1.32), (-0.25, 1.25), (-0.75, 0.95), (-1.15, 0.5), (-1.4, 0)]
    ridge = 0.34

    def lift_z(y):
        # la feuille se creuse un peu : les pointes se courbent vers l'arrière
        return -0.12 * max(0.0, y - 0.9) ** 2 * 0.5

    def rf(i, s=1):
        y, w = levels[i]
        return (0, y, s * ridge * (w / 1.3) + lift_z(y))

    def edge(i, s):
        y, w = levels[i]
        return (s * w, y, lift_z(y) * 1.1)

    faces = []
    for i in range(len(levels) - 1):
        for side in (1, -1):
            for face in (1, -1):
                quad = [rf(i, face), rf(i + 1, face), edge(i + 1, side), edge(i, side)]
                faces.append(quad if side * face > 0 else quad[::-1])
    k.put("Main", mesh(faces))
    veins, rims = [], []
    for face in (1, -1):
        lift = lambda p, f=face: (p[0], p[1], p[2] + f * 0.045)  # noqa: E731
        for i in range(len(levels) - 1):
            veins.append(rod(lift(rf(i, face)), lift(rf(i + 1, face)), 0.12, 0.1, verts=6))
        for i in range(2, 7):
            start = rf(i + 1, face) if i < 6 else rf(i, face)
            for side in (1, -1):
                tip = edge(i, side)
                end = tuple(a + (b - a) * 0.66 for a, b in zip(start, tip))
                veins.append(rod(lift(start), lift(end), 0.085, 0.045, verts=6))
    # liseré le long du bord (Shade)
    for i in range(1, len(levels) - 2):
        for side in (1, -1):
            rims.append(rod(edge(i, side), edge(i + 1, side), 0.13, verts=6))
    k.put("Shine", veins)
    k.put("Shade", rims)
    # tige courbée en trois segments et petit bourgeon
    stem = [(0, -1.3, 0), (0.1, -1.7, 0.02), (0.32, -2.05, 0.03), (0.62, -2.2, 0.03)]
    for a, b, d in zip(stem, stem[1:], (0.26, 0.22, 0.2)):
        k.put("Shade", rod(a, b, d, d * 0.85, verts=10), ball(d * 1.05, b, seg=8, rings=4))
    k.put("Glow", ball(0.34, (0.38, 1.0, 0.36), scl=(1, 1.25, 0.7), seg=10, rings=6), ball(0.2, (-0.55, 0.15, 0.4), scl=(1, 1.2, 0.7), seg=8, rings=4))
    k.done()


def gear(k, center, radius, teeth, body, hub, turn=0.0, spokes=5):
    """Un engrenage : disque, couronne relevée, rayons en relief, moyeu à boulons, dents arrondies."""
    x, y, _ = center
    k.put(body, rod((x, y, -0.28), (x, y, 0.28), radius * 2, verts=40, round_=0.04))
    pitch = radius * 2 * math.pi / teeth
    for i in range(teeth):
        a = turn + i * math.pi * 2 / teeth
        at = (x + math.cos(a) * (radius + 0.16), y + math.sin(a) * (radius + 0.16), 0)
        k.put(body, box((pitch * 0.55, 0.44, 0.52), at, rot=(0, 0, a - math.pi / 2), round_=0.08))
    for s in (1, -1):
        # couronne relevée et rayons
        k.put("DarkGold" if body == "Gold" else "Gold", ring(radius * 1.72, 0.13, (x, y, s * 0.3), axis="z", seg=40, mseg=5))
        for i in range(spokes):
            a = turn + 0.3 + i * math.pi * 2 / spokes
            m = radius * 0.62
            k.put("DarkGold" if body == "Gold" else "Gold", box((radius * 0.7, radius * 0.17, 0.1), (x + math.cos(a) * m, y + math.sin(a) * m, s * 0.31), rot=(0, 0, a), round_=0.03))
        k.put(hub, rod((x, y, s * 0.28), (x, y, s * 0.46), radius * 0.78, verts=28, round_=0.05))
        # boulons autour du moyeu
        bolts = 6 if radius > 1 else 4
        for i in range(bolts):
            a = turn + i * math.pi * 2 / bolts
            k.put("Gold" if hub == "Main" else "DarkGold", ball(radius * 0.12, (x + math.cos(a) * radius * 0.52, y + math.sin(a) * radius * 0.52, s * 0.47), scl=(1, 1, 0.6), seg=8, rings=4))


def recycle():
    """Deux engrenages dorés qui s'emboîtent : le grand garde la couleur de la relique au centre."""
    k = Kit("recycle", (255, 160, 40))
    big, small = (-0.4, -0.35, 0), (1.3, 1.25, 0)
    gear(k, big, 1.25, 12, "Gold", "Main")
    gear(k, small, 0.62, 8, "DarkGold", "Main", turn=math.pi / 8 + 0.35, spokes=4)
    for (x, y, _), d in ((big, 0.36), (small, 0.22)):
        k.put("Dark", rod((x, y, -0.55), (x, y, 0.55), d, verts=16, round_=0.02))
    k.put("Glow", ball(0.34, (big[0], big[1], 0.56), scl=(1, 1, 0.7), seg=12, rings=6), ball(0.34, (big[0], big[1], -0.56), scl=(1, 1, 0.7), seg=12, rings=6))
    k.put("Shine", star((1.9, -1.0), 0.28, 0.08, 0.0, 0.05, tips=4), star((-1.6, 1.4), 0.22, 0.06, 0.0, 0.04, tips=4))
    k.done()


def build():
    """Truelle étoilée : lame d'acier à nervure centrale, manche de la couleur de la relique à
    bagues, garde et pommeau dorés ornés d'une gemme."""
    k = Kit("build", (255, 110, 100))
    blade = [(0, -2.05), (0.5, -1.45), (1.15, -0.4), (1.1, 0.0), (0.7, 0.14), (0.25, 0.2), (-0.25, 0.2), (-0.7, 0.14), (-1.1, 0.0), (-1.15, -0.4), (-0.5, -1.45)]
    k.put("Metal", prism(blade, -0.1, 0.1, at=(0, -0.45)))
    # nervure centrale et liseré doré de la lame
    k.put("DarkGold", box((0.18, 1.7, 0.26), (0, -0.85, 0), round_=0.05))
    for sx in (1, -1):
        k.put("Shade", box((0.07, 1.3, 0.22), (sx * 0.62, -0.75, 0), rot=(0, 0, sx * -0.28), round_=0.02))
    # garde : deux ailes et une collerette
    k.put("Gold", box((0.9, 0.2, 0.34), (0, 0.16, 0), round_=0.07), rod((0, 0.1, 0), (0, 0.55, 0), 0.5, 0.3, verts=16, round_=0.04))
    for sx in (1, -1):
        k.put("Gold", ball(0.28, (sx * 0.5, 0.16, 0), scl=(1, 1.1, 1.1), seg=10, rings=6))
    # manche
    k.put("Main", rod((0, 0.5, 0), (0, 1.8, 0), 0.62, 0.54, verts=20, round_=0.08))
    for y in (0.75, 1.15, 1.55):
        k.put("DarkGold", ring(0.66, 0.1, (0, y, 0), axis="y", seg=24, mseg=5))
    # pommeau : bague, boule et gemme
    k.put("Gold", rod((0, 1.78, 0), (0, 1.98, 0), 0.76, 0.6, verts=20, round_=0.04), ball(0.84, (0, 2.3, 0), seg=18, rings=9))
    k.put("Glow", ball(0.34, (0, 2.62, 0), scl=(1, 0.85, 1), seg=10, rings=6), ball(0.2, (0, 2.3, 0.38), scl=(1, 1, 0.6), seg=8, rings=4), ball(0.2, (0, 2.3, -0.38), scl=(1, 1, 0.6), seg=8, rings=4))
    k.put("Glow", star((0, -0.75), 0.5, 0.22, 0.1, 0.08))
    k.put("Shine", star((1.2, 1.4), 0.36, 0.1, 0.0, 0.08, tips=4), star((-1.1, 0.9), 0.26, 0.07, 0.0, 0.06, tips=4), star((0.9, 2.5), 0.2, 0.06, 0.0, 0.05, tips=4))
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
