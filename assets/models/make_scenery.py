# Le décor naturel des planètes (src/client/World/SceneryModels, voir Shared/Planet/Scenery),
# modélisé par Blender en style « arrondi premium » pour la qualité haute. La qualité basse garde les
# blocs de SceneryModels. Un modèle par sorte de décor, à la taille 1 (le jeu le grossit : 1,4 sur
# la planète, 4 à l'observatoire), sol à y = 0. Peu de triangles (de 100 à 700) : le décor couvre
# jusqu'à une case sur dix.
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_scenery.py
# Produit, à côté de ce script : scenery.glb (envoyé sur Roblox) et scenery_preview.png.
#
# Rôles (les couleurs viennent de la planète, voir client/World/SceneryMeshes) : Trunk, Foliage, Leaf, Detail,
# DetailAlt, TileLight, TileDark, Side, Core (couleurs de la planète) ; les autres rôles sont dérivés ou fixes.

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from mathutils import Matrix, Vector  # noqa: E402

from blender_kit import Group, ball, box, compass, disc, export, fix_normals, flat, here, report, reset, ring, rod, showcase  # noqa: E402

PM = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


GREY = c(150, 150, 160)


def lean(objs, rx, ry, rz):
    """Penche des objets comme CFrame.Angles(rx, ry, rz) de Roblox, autour de l'origine."""
    rot = Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")
    rb = PM @ rot @ PM.inverted()
    for o in flat(objs):
        o.matrix_world = rb @ o.matrix_world
    return objs


def direction(turn, tilt):
    """Le haut d'un bloc tourné de `turn` puis penché de `tilt` (comme les pics de SceneryModels)."""
    return (Matrix.Rotation(turn, 3, "Y") @ Matrix.Rotation(tilt, 3, "X")) @ Vector((0, 1, 0))


def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def scaled(v, k):
    return (v[0] * k, v[1] * k, v[2] * k)


def shard(width, height, tilt, turn, at=(0, 0, 0), verts=6, top=0.12, sunk=0.1):
    """Un pic penché, planté dans le sol, qui finit en pointe."""
    d = direction(turn, tilt)
    return rod(add(at, scaled(d, -sunk * height)), add(at, scaled(d, 0.92 * height)), width, width * top, verts=verts, round_=0.015)


def crystal(width, height, tilt, turn, at=(0, 0, 0), verts=6):
    """Un cristal : un prisme et sa pointe à facettes."""
    d = direction(turn, tilt)
    body = rod(add(at, scaled(d, -0.08 * height)), add(at, scaled(d, 0.62 * height)), width, width * 0.92, verts=verts)
    tip = rod(add(at, scaled(d, 0.62 * height)), add(at, scaled(d, height)), width * 0.92, width * 0.04, verts=verts)
    return [body, tip]


def blob(diameter, center, scl=(1, 1, 1), seg=10, rings=5):
    return ball(diameter, center, scl=scl, seg=seg, rings=rings)


def polar(r, a, y):
    return (r * math.cos(a), y, r * math.sin(a))


# ---------------------------------------------------------------- bonbons

def lollipop():
    g = Group("lollipop")
    g.add("Trunk", [rod((0, 0, 0), (0, 1.42, 0), 0.18, 0.15, verts=10, round_=0.02), blob(0.26, (0, 0.04, 0), scl=(1, 0.6, 1), seg=8, rings=4)], c(240, 235, 225))
    g.add("Foliage", [blob(0.95, (0, 1.7, 0), scl=(1, 1, 0.5), seg=14, rings=7)], c(255, 120, 170))
    g.add("White", [ring(0.62, 0.075, (0, 1.7, -0.2), axis="z", seg=16, mseg=4), ring(0.3, 0.075, (0, 1.7, -0.22), axis="z", seg=12, mseg=4),
                    blob(0.1, (0, 1.7, -0.23), seg=6, rings=3)], c(255, 255, 255))


def gumdrop():
    g = Group("gumdrop")
    g.add("Gum", [blob(1.1, (0, 0.2, 0), scl=(1, 0.85, 1), seg=16, rings=8)], c(255, 120, 150))
    sugar = []
    for i in range(14):
        a = i * 2.4
        r = 0.46 * math.sqrt((i + 1) / 14)
        h = 0.2 + 0.42 * math.sqrt(max(0, 1 - (r / 0.55) ** 2)) * 0.85
        sugar.append(blob(0.07, polar(r, a, h), seg=5, rings=3))
    g.add("Sugar", sugar, c(255, 255, 255))
    g.add("Shine", [blob(0.2, (-0.2, 0.52, -0.24), scl=(1, 0.5, 1.3), seg=8, rings=4)], c(255, 255, 255))


def candycane():
    g = Group("candycane")
    red, white = [], []
    steps = [((0, 0, 0), (0, 0.38, 0)), ((0, 0.38, 0), (0, 0.76, 0)), ((0, 0.76, 0), (0, 1.14, 0)), ((0, 1.14, 0), (0, 1.5, 0))]
    for i, (a, b) in enumerate(steps):
        (red if i % 2 == 0 else white).append(rod(a, b, 0.3, 0.3, verts=8))
    # La crosse : un demi-cercle de huit tronçons, qui finit en pointe.
    center, radius = (0.3, 1.5, 0), 0.3
    for i in range(8):
        a0, a1 = math.pi - i * math.pi / 8, math.pi - (i + 1) * math.pi / 8
        p0 = (center[0] + radius * math.cos(a0), center[1] + radius * math.sin(a0), 0)
        p1 = (center[0] + radius * math.cos(a1), center[1] + radius * math.sin(a1), 0)
        (red if (i + 4) % 2 == 0 else white).append(rod(p0, p1, 0.3, 0.3, verts=8))
    red.append(blob(0.3, (0.6, 1.5, 0), seg=8, rings=4))
    g.add("Red", red, c(220, 35, 60))
    g.add("White", white, c(255, 255, 255))
    g.add("Bow", [blob(0.2, (0.02, 0.1, -0.02), scl=(1.2, 0.6, 1), seg=8, rings=4)], c(80, 190, 110))


# ---------------------------------------------------------------- cristal

def cluster():
    g = Group("cluster")
    g.add("Foliage", crystal(0.55, 1.5, 0.05, 0.3) + crystal(0.2, 0.55, 0.9, 1.2, at=(0.2, 0, 0.1)), c(150, 215, 255))
    g.add("Detail", crystal(0.4, 1.1, -0.6, 0.0, at=(0.1, 0, 0)) + crystal(0.16, 0.5, 0.5, 4.0, at=(-0.3, 0, 0.2)), c(190, 150, 255))
    g.add("DetailAlt", crystal(0.32, 0.9, 0.55, 2.4, at=(-0.1, 0, 0.1)) + crystal(0.15, 0.4, 0.8, 5.2, at=(0.25, 0, -0.25)), c(255, 160, 220))


def diamond():
    g = Group("diamond")
    low = rod((0, 0.02, 0), (0, 0.72, 0), 0.02, 0.96, verts=8)
    girdle = rod((0, 0.72, 0), (0, 0.8, 0), 0.96, 0.96, verts=8)
    up = rod((0, 0.8, 0), (0, 1.35, 0), 0.96, 0.46, verts=8)
    table = rod((0, 1.35, 0), (0, 1.4, 0), 0.46, 0.4, verts=8)
    g.add("Leaf", [low, girdle, up, table], c(120, 230, 255))
    g.add("Shine", [blob(0.16, (-0.2, 1.1, -0.3), scl=(1, 1.5, 0.5), seg=6, rings=3)], c(255, 255, 255))


def pearlrock():
    g = Group("pearlrock")
    g.add("Trunk", [blob(1.5, (0, 0.2, 0), scl=(1, 0.73, 0.87), seg=14, rings=7), blob(0.5, (-0.55, 0.1, -0.4), scl=(1, 0.7, 1), seg=8, rings=4)], c(150, 120, 140))
    g.add("TileDark", [blob(0.8, (0.75, 0.1, 0.2), scl=(1, 0.88, 1), seg=10, rings=5)], c(120, 150, 200))
    g.add("Pearl", [blob(0.36, (0.1, 0.62, -0.1), seg=12, rings=6)], c(255, 244, 250))


def frozenpond():
    g = Group("frozenpond")
    g.add("Pond", [disc(2.4, 0.02, 0.1, verts=24, round_=0.03)], c(150, 210, 245))
    g.add("White", [ring(2.4, 0.16, (0, 0.1, 0), seg=28, mseg=5)] + [box((0.9, 0.04, 0.12), (-0.35, 0.13, -0.25), rot=(0, 0.7, 0), round_=0), box((0.5, 0.04, 0.12), (0.1, 0.13, 0.3), rot=(0, 0.7, 0), round_=0),
                    box((0.7, 0.04, 0.08), (0.6, 0.13, -0.4), rot=(0, -0.5, 0), round_=0)], c(255, 255, 255))


# ---------------------------------------------------------------- nuages

def cloudpuff():
    g = Group("cloudpuff")
    puffs = [((0, 0.45, 0), 1.1), ((0.6, 0.3, 0.1), 0.8), ((-0.55, 0.3, -0.1), 0.75), ((0.2, 0.72, -0.2), 0.6), ((-0.25, 0.65, 0.3), 0.55)]
    g.add("Foliage", [blob(d, p, seg=12, rings=6) for p, d in puffs], c(250, 250, 255))
    g.add("Tint", [blob(0.6, (0.1, 0.12, 0.35), scl=(1, 0.7, 1), seg=10, rings=5), blob(0.45, (-0.4, 0.1, 0.25), scl=(1, 0.7, 1), seg=8, rings=4)], c(255, 225, 190))


def cloudtower():
    g = Group("cloudtower")
    steps = [(0.4, 1.3, -0.1), (1.15, 1.0, 0.15), (1.75, 0.75, -0.1), (2.2, 0.5, 0.15)]
    for i, (y, d, x) in enumerate(steps):
        parts = [blob(d, (x, y, 0), seg=12, rings=6), blob(d * 0.55, (x + d * 0.4, y - 0.1 * d, 0.1), seg=8, rings=4), blob(d * 0.5, (x - d * 0.4, y - 0.15 * d, -0.1), seg=8, rings=4)]
        g.add(f"Cloud{i}", parts, c(250, 250, 255))


def sunpool():
    g = Group("sunpool")
    g.add("Pond", [disc(2.4, 0.02, 0.1, verts=24, round_=0.03)], c(255, 190, 150))
    g.add("Rim", [ring(2.5, 0.2, (0, 0.1, 0), seg=28, mseg=5)], c(250, 245, 255))
    g.add("White", [box((0.8, 0.04, 0.14), (-0.3, 0.13, 0.2), rot=(0, 0.5, 0), round_=0), box((0.4, 0.04, 0.1), (0.4, 0.13, -0.3), rot=(0, 0.5, 0), round_=0)], c(255, 255, 255))


def feather():
    g = Group("feather")
    parts_stem = [rod((0, 0, 0), (0, 1.9, 0), 0.09, 0.05, verts=6)]
    vane = [blob(0.6, (0.12, 1.2, 0), scl=(1, 2.5, 0.14), seg=10, rings=6)]
    barbs = []
    for i in range(6):
        y = 0.55 + i * 0.22
        w = 0.5 - abs(y - 1.1) * 0.25
        barbs.append(blob(w, (0.2 + 0.1 * (i % 2), y, 0), scl=(1, 0.35, 0.12), seg=8, rings=4))
    tip = [blob(0.4, (0.1, 1.75, 0), scl=(1, 1.3, 0.14), seg=8, rings=4)]
    lean(parts_stem, 0.25, 0, 0.15)
    lean(vane + barbs, 0.25, 0, 0.15)
    lean(tip, 0.25, 0, 0.15)
    g.add("Trunk", parts_stem, c(240, 235, 225))
    g.add("Foliage", vane + barbs, c(255, 255, 255))
    g.add("Detail", tip, c(255, 190, 150))


# ---------------------------------------------------------------- jouets

def blocks():
    g = Group("blocks")
    sizes = [((0, 0.35, 0), (0.7,) * 3, (0, 0, 0)), ((0.05, 1.05, 0), (0.7,) * 3, (0, 0.4, 0)), ((0.8, 0.3, 0.3), (0.6,) * 3, (0.3, 0.7, 0))]
    for i, (center, size, rot) in enumerate(sizes):
        cube = box(size, center, rot=rot, round_=0.07)
        g.add("BlockA" if i == 0 else ("BlockB" if i == 1 else "BlockC"), [cube], c(255, 120, 120))
    # Un rond blanc en relief sur la face avant du cube du bas et sur celle du cube du dessus.
    g.add("White", [rod((0, 0.35, -0.34), (0, 0.35, -0.4), 0.3, 0.3, verts=14, round_=0.01), rod((0.05, 1.05, -0.33), (0.05, 1.05, -0.39), 0.26, 0.26, verts=12, round_=0.01)], c(255, 255, 255))


def toyball():
    g = Group("toyball")
    g.add("Detail", [blob(1.2, (0, 0.6, 0), seg=18, rings=9)], c(235, 70, 80))
    g.add("DetailAlt", [ring(1.14, 0.12, (0, 0.8, 0), seg=24, mseg=6)], c(250, 210, 60))
    g.add("TileLight", [ring(1.14, 0.12, (0, 0.4, 0), seg=24, mseg=6), blob(0.2, (0, 0.04, 0), scl=(1, 0.5, 1), seg=8, rings=4)], c(90, 170, 240))
    g.add("White", [blob(0.28, (0, 1.2, 0), scl=(1, 0.4, 1), seg=8, rings=4)], c(255, 255, 255))


def spinningtop():
    g = Group("spinningtop")
    tip = [blob(0.25, (0, 0.12, 0), seg=8, rings=4)]
    a = [rod((0, 0.1, 0), (0, 0.4, 0), 0.18, 0.95, verts=14, round_=0.02)]  # cône du bas
    b = [rod((0, 0.4, 0), (0, 0.62, 0), 0.95, 1.2, verts=14, round_=0.02)]
    cc = [rod((0, 0.62, 0), (0, 0.84, 0), 1.2, 0.9, verts=14, round_=0.02)]
    dd = [rod((0, 0.84, 0), (0, 0.98, 0), 0.9, 0.5, verts=14, round_=0.02)]
    handle = [rod((0, 0.98, 0), (0, 1.5, 0), 0.14, 0.12, verts=8), blob(0.22, (0, 1.52, 0), seg=8, rings=4)]
    for parts in (tip, a, b, cc, dd, handle):
        lean(parts, 0.2, 0, 0.15)
    g.add("Core", tip + handle, c(60, 60, 80))
    g.add("TileLight", a + cc, c(255, 245, 230))
    g.add("Detail", b + dd, c(235, 70, 80))


def crayon():
    g = Group("crayon")
    body = [rod((0, 0, 0), (0, 1.5, 0), 0.4, 0.4, verts=6, round_=0.02)]
    wrap = [rod((0, 0.2, 0), (0, 0.46, 0), 0.43, 0.43, verts=6, round_=0.01)]
    tip = [rod((0, 1.5, 0), (0, 1.78, 0), 0.4, 0.07, verts=6)]
    mark = [box((0.2, 0.1, 0.03), (0, 0.33, -0.2), round_=0)]
    for parts in (body, wrap, tip, mark):
        lean(parts, 0.35, 0, 0)
    g.add("Paint", body, c(255, 120, 120))
    g.add("PaintTip", tip, c(200, 90, 90))
    g.add("White", wrap, c(255, 255, 255))
    g.add("Black", mark, c(40, 40, 50))


# ---------------------------------------------------------------- champignons

def toadstool():
    g = Group("toadstool")
    g.add("Trunk", [rod((0, 0, 0), (0, 0.78, 0), 0.34, 0.26, verts=12, round_=0.02), blob(0.5, (0, 0.04, 0), scl=(1, 0.5, 1), seg=10, rings=4)], c(245, 235, 215))
    g.add("White", [ring(0.32, 0.07, (0, 0.5, 0), seg=14, mseg=5)] + [blob(0.18, p, scl=(1, 0.6, 1), seg=6, rings=3) for p in (
        (0, 1.08, 0), (0.38, 0.97, 0.15), (-0.2, 0.97, -0.38), (-0.4, 0.95, 0.25), (0.25, 0.95, -0.4))], c(255, 255, 255))
    g.add("Foliage", [blob(1.2, (0, 0.75, 0), scl=(1, 0.58, 1), seg=16, rings=8)], c(220, 60, 90))
    g.add("Gills", [disc(0.95, 0.68, 0.05, verts=16, round_=0.01)], c(240, 220, 190))


def moss():
    g = Group("moss")
    g.add("Moss", [blob(1.6, (0, 0.1, 0), scl=(1, 0.38, 0.87), seg=14, rings=6), blob(0.7, (-0.45, 0.12, 0.35), scl=(1, 0.5, 1), seg=8, rings=4), blob(0.55, (0.2, 0.18, -0.4), scl=(1, 0.5, 1), seg=8, rings=4)], c(60, 100, 60))
    g.add("Detail", [blob(0.9, (0.7, 0.1, 0.3), scl=(1, 0.6, 1), seg=10, rings=5), blob(0.4, (0.35, 0.22, -0.1), scl=(1, 0.7, 1), seg=8, rings=4)], c(110, 160, 90))
    g.add("Spore", [blob(0.09, polar(0.5 + 0.1 * i, i * 2.1, 0.3), seg=5, rings=3) for i in range(5)], c(255, 240, 200))


def fern():
    g = Group("fern")
    stems, leaflets = [], []
    for k in range(5):
        turn = k * math.pi * 2 / 5
        p = [(0, 0, 0)]
        for t in (0.35, 0.7, 1.0):
            r = 0.55 * t
            p.append(polar(r, turn, 0.2 + 0.95 * t - 0.5 * t * t * 0.8))
        # tige en trois tronçons
        for i in range(3):
            stems.append(rod(p[i], p[i + 1], 0.07 - 0.015 * i, 0.06 - 0.015 * i, verts=5))
        # folioles : de chaque côté de la tige
        for i in (1, 2):
            base = p[i]
            side = (-math.sin(turn), 0, math.cos(turn))
            for sgn in (-1, 1):
                leaflets.append(blob(0.3 * (1.1 - i * 0.2), (base[0] + side[0] * sgn * 0.12, base[1] + 0.02, base[2] + side[2] * sgn * 0.12), scl=(1, 0.3, 0.8), seg=6, rings=3))
        leaflets.append(blob(0.2, add(p[3], (0, 0.03, 0)), scl=(1, 0.4, 0.8), seg=6, rings=3))
    g.add("Stem", stems, c(50, 90, 50))
    g.add("Green", leaflets, c(70, 130, 70))


# ---------------------------------------------------------------- terre, roche, désert, océan, lave

def bush():
    g = Group("bush")
    g.add("Foliage", [blob(1.3, (0, 0.45, 0), scl=(1, 0.85, 1), seg=14, rings=7), blob(0.7, (-0.45, 0.22, -0.4), seg=8, rings=4)], c(80, 170, 70))
    g.add("FoliageLight", [blob(0.9, (0.6, 0.3, 0.2), seg=10, rings=5), blob(0.6, (0.05, 0.85, -0.1), seg=8, rings=4)], c(110, 195, 90))
    g.add("Berry", [blob(0.1, p, seg=6, rings=3) for p in ((0.2, 0.9, -0.5), (-0.3, 0.5, -0.65), (0.75, 0.55, -0.15), (0.45, 0.2, 0.55), (-0.5, 0.75, 0.3))], c(220, 60, 70))


def shrub():
    g = Group("shrub")
    twigs = []
    buds = []
    for k in range(3):
        turn = k * 2.1
        d = direction(turn, 0.5)
        base = scaled(d, -0.11)
        tip = scaled(d, 1.0)
        twigs.append(rod(base, tip, 0.16, 0.05, verts=6))
        mid = scaled(d, 0.55)
        side = Vector(d).cross(Vector((0, 1, 0)))
        if side.length > 0.01:
            side = side.normalized()
        else:
            side = Vector((1, 0, 0))
        twigs.append(rod(mid, add(mid, add(scaled(side, 0.3), (0, 0.28, 0))), 0.07, 0.025, verts=5))
        buds.append(blob(0.14, tip, seg=6, rings=3))
        buds.append(blob(0.1, add(mid, add(scaled(side, 0.3), (0, 0.28, 0))), seg=6, rings=3))
    g.add("Trunk", twigs, c(160, 120, 70))
    g.add("Foliage", buds, c(130, 170, 80))


def flower():
    g = Group("flower")
    g.add("Stem", [rod((0, 0, 0), (0, 0.84, 0), 0.14, 0.1, verts=7), blob(0.34, (0.14, 0.28, 0), scl=(1, 0.25, 0.6), seg=6, rings=3), blob(0.3, (-0.13, 0.46, 0), scl=(1, 0.25, 0.6), seg=6, rings=3)], c(60, 130, 50))
    petals = [blob(0.26, polar(0.2, i * math.pi / 3, 0.88), scl=(1, 0.45, 1), seg=8, rings=4) for i in range(6)]
    g.add("Leaf", petals, c(255, 140, 190))
    g.add("Center", [blob(0.22, (0, 0.92, 0), scl=(1, 0.7, 1), seg=8, rings=4)], c(255, 214, 70))


def mushroom():
    g = Group("mushroom")
    g.add("StemWhite", [rod((0, 0, 0), (0, 0.85, 0), 0.38, 0.3, verts=10, round_=0.02), blob(0.55, (0, 0.04, 0), scl=(1, 0.5, 1), seg=8, rings=4)], c(235, 230, 245))
    g.add("Foliage", [blob(1.1, (0, 0.9, 0), scl=(1, 0.7, 1), seg=14, rings=7)], c(170, 100, 255))
    g.add("Spot", [blob(0.14, p, scl=(1, 0.6, 1), seg=6, rings=3) for p in ((0, 1.27, 0), (0.3, 1.18, 0.18), (-0.25, 1.2, -0.2), (0.0, 1.1, 0.4))], c(255, 255, 255))


def rock():
    g = Group("rock")
    g.add("Rock", [blob(1.0, (0, 0.28, 0), scl=(1, 0.62, 0.8), seg=10, rings=5), blob(0.55, (0.45, 0.14, 0.25), scl=(1, 0.7, 1), seg=8, rings=4), blob(0.4, (-0.4, 0.12, -0.2), scl=(1, 0.7, 1), seg=8, rings=4)], c(160, 160, 165))
    g.add("RockDark", [blob(0.2, (-0.15, 0.42, -0.32), scl=(1, 0.5, 1), seg=6, rings=3), blob(0.12, (0.45, 0.04, -0.3), seg=6, rings=3)], c(110, 110, 118))


def boulder():
    g = Group("boulder")
    g.add("Side", [blob(1.4, (0, 0.55, 0), scl=(1, 0.9, 0.95), seg=12, rings=6), blob(0.7, (0.75, 0.2, 0.3), seg=8, rings=4)], c(140, 140, 150))
    g.add("RockLight", [blob(0.8, (-0.25, 0.9, 0.1), seg=9, rings=5), blob(0.45, (-0.7, 0.2, -0.35), seg=8, rings=4)], c(170, 170, 180))
    g.add("RockDark", [blob(0.28, (0.2, 0.55, -0.62), scl=(1, 0.5, 0.6), seg=6, rings=3)], c(100, 100, 110))


def crystal_big():
    g = Group("crystal")
    g.add("Leaf", crystal(0.45, 1.8, 0.15, 0.0) + crystal(0.2, 0.5, 0.7, 3.5, at=(0.2, 0, -0.2)), c(120, 240, 255))
    g.add("Foliage", crystal(0.3, 1.1, 0.6, 2.4, at=(0.15, 0, 0.1)) + crystal(0.16, 0.45, 0.9, 5.0, at=(-0.25, 0, 0.1)), c(255, 130, 230))


def ice():
    g = Group("ice")
    g.add("Ice", [rod((0, -0.05, 0), (0, 1.0, 0), 0.55, 0.35, verts=7), rod((0, 1.0, 0), (0, 1.6, 0), 0.35, 0.03, verts=7)]
          + crystal(0.35, 1.0, 0.55, 2.0, at=(0.2, 0, 0.1)) + [blob(0.25, (-0.35, 0.05, 0.3), scl=(1, 0.5, 1), seg=6, rings=3)], c(190, 230, 250))
    g.add("Snow", [blob(0.5, (0.05, 0.05, 0.0), scl=(1, 0.3, 1), seg=8, rings=4)], c(255, 255, 255))


def spike():
    g = Group("spike")
    g.add("SpikeRock", [shard(0.7, 1.9, 0.2, 0.0, verts=7, top=0.04), shard(0.4, 1.0, 0.55, 2.4, at=(0.25, 0, 0.1), verts=6, top=0.05), blob(0.35, (-0.3, 0.05, 0.2), scl=(1, 0.5, 1), seg=6, rings=3)], c(70, 50, 55))
    g.add("Core", [shard(0.2, 0.8, 0.6, 3.0, at=(-0.05, 0.1, -0.2), verts=5, top=0.05), blob(0.12, (0.2, 0.22, -0.3), seg=6, rings=3), blob(0.08, (-0.3, 0.4, -0.2), seg=6, rings=3)], c(255, 120, 40))


def dune():
    g = Group("dune")
    g.add("TileLight", [blob(2.6, (0, -0.05, 0), scl=(1, 0.27, 1), seg=18, rings=8), blob(1.3, (0.9, -0.02, 0.5), scl=(1, 0.28, 1), seg=10, rings=5)], c(240, 220, 160))
    g.add("Ripple", [ring(2.1, 0.07, (0, 0.14, 0), seg=24, mseg=4), ring(1.5, 0.06, (0, 0.24, 0), seg=20, mseg=4)], c(215, 190, 130))


def mound():
    g = Group("mound")
    g.add("Snow", [blob(1.8, (0, -0.1, 0), scl=(1, 0.45, 1), seg=14, rings=6), blob(0.9, (0.6, 0.0, 0.3), scl=(1, 0.5, 1), seg=8, rings=4), blob(0.6, (-0.55, 0.0, -0.3), scl=(1, 0.5, 1), seg=8, rings=4)], c(245, 250, 255))
    g.add("Glint", [blob(0.07, p, seg=4, rings=2) for p in ((0.1, 0.34, -0.2), (-0.3, 0.26, 0.15), (0.4, 0.2, 0.3))], c(180, 225, 255))


def pond():
    g = Group("pond")
    g.add("Water", [disc(2.4, 0.01, 0.1, verts=20, round_=0)], c(80, 170, 235))
    pebbles = [blob(0.28 + 0.06 * (i % 3), polar(1.28, i * math.pi * 2 / 8 + 0.2, 0.08), scl=(1, 0.6, 1), seg=6, rings=3) for i in range(8)]
    g.add("Pebble", pebbles, GREY)
    g.add("Pad", [disc(0.5, 0.1, 0.03, x=0.3, z=0.2, verts=10, round_=0.01), disc(0.35, 0.1, 0.03, x=-0.5, z=-0.3, verts=10, round_=0.01)], c(70, 160, 70))
    g.add("Ripple", [ring(1.0, 0.04, (-0.1, 0.12, -0.1), seg=16, mseg=3)], c(235, 248, 255))


def pool():
    g = Group("pool")
    g.add("Core", [disc(2.2, 0.01, 0.1, verts=22, round_=0.03)] + [blob(0.14 + 0.04 * (i % 3), polar(0.5 + 0.2 * i % 0.7, i * 2.4, 0.12), scl=(1, 0.7, 1), seg=6, rings=3) for i in range(5)], c(255, 120, 40))
    g.add("Crust", [blob(0.5 + 0.12 * (i % 2), polar(1.2, i * math.pi * 2 / 10, 0.1), scl=(1, 0.55, 1), seg=7, rings=3) for i in range(10)], c(50, 36, 40))


def main():
    reset()
    for build in (lollipop, gumdrop, candycane, cluster, diamond, pearlrock, frozenpond, cloudpuff, cloudtower, sunpool, feather,
                  blocks, toyball, spinningtop, crayon, toadstool, moss, fern, bush, shrub, flower, mushroom, rock, boulder,
                  crystal_big, ice, spike, dune, mound, pond, pool):
        build()
    compass()
    fix_normals()
    report()
    out = here(__file__)
    export(os.path.join(out, "scenery.glb"))
    showcase(os.path.join(out, "scenery_preview.png"), columns=8, spacing=3.4, width=2200, height=1250, label_dist=2.0, size=0.5, zoom=1.0)


if __name__ == "__main__":
    main()
