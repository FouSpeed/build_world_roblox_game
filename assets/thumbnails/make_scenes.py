# Les scènes 3D des miniatures et des icônes du jeu, rendues par Blender sur fond transparent.
# make_thumbnails.py ajoute ensuite le fond étoilé, les lueurs et le texte.
#
# Lancer depuis la racine du projet (toutes les scènes, ou seulement celles nommées) :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/thumbnails/make_scenes.py
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/thumbnails/make_scenes.py -- build pets
# Produit : assets/thumbnails/renders/<scène>.png
#
# Les arbres, animaux et créatures viennent des scripts de assets/models (mêmes formes que dans le
# jeu). La planète en tuiles et l'avatar en blocs sont faits ici. Repère Blender : Z en haut, la
# caméra regarde vers +Y ; l'avatar regarde vers -Y (la caméra), les modèles du jeu vers +Y.

import colorsys
import math
import os
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
MODELS = HERE.parent / "models"
OUT = HERE / "renders"
sys.path.insert(0, str(MODELS))


# ---------------------------------------------------------------- couleurs et matières

def lin(x):
    """sRGB (0..1) -> linéaire, ce que Blender attend."""
    return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4


def rgb(r, g, b):
    return (r / 255, g / 255, b / 255)


def mat(color, emit=0.0, metal=0.0, rough=0.5, coat=0.0):
    """Une matière ; `color` en sRGB 0..1."""
    m = bpy.data.materials.new("m")
    try:
        m.use_nodes = True
    except AttributeError:
        pass
    col = (*[lin(x) for x in color], 1)
    m.diffuse_color = col
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    if coat:
        bsdf.inputs["Coat Weight"].default_value = coat
    if emit:
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = emit
    return m


def paint(obj, m):
    obj.data.materials.clear()
    obj.data.materials.append(m)


def hue(h, s=0.85, v=1.0):
    return colorsys.hsv_to_rgb(h % 1.0, s, v)


GOLD = rgb(255, 196, 40)
EMIT_ROLES = {"Glow", "Flame", "Star", "Ember"}
KEEP_ROLES = {"Dark", "EyeWhite"}


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def empty(name):
    return link(bpy.data.objects.new(name, None))


# ---------------------------------------------------------------- modèles du jeu

_NS = {}


def _load(script):
    """Charge les fonctions d'un script de assets/models sans lancer son main()."""
    if script not in _NS:
        path = MODELS / script
        src = path.read_text(encoding="utf-8").rsplit("\nmain()", 1)[0]
        ns = {"__file__": str(path), "__name__": "kit_" + script}
        exec(compile(src, str(path), "exec"), ns)
        _NS[script] = ns
    return _NS[script]


def model(script, fn, style=None, emit_glow=1.5, emit_roles=EMIT_ROLES):
    """Construit un objet du jeu et rend sa matière vive. style : None, "gold" ou "rainbow"."""
    before = {o.name for o in bpy.data.objects}
    _load(script)[fn]()
    new = [o for o in bpy.data.objects if o.name not in before]
    root = next(o for o in new if o.parent is None)
    base = root.name.split(".")[0]
    for i, ch in enumerate(o for o in new if o.type == "MESH" and not o.hide_render):
        role = ch.name.split(".")[0][len(base) + 1:]
        color = tuple(ch.active_material.diffuse_color[:3]) if ch.active_material else (1, 1, 1)
        if role in KEEP_ROLES:
            paint(ch, mat(color, rough=0.3))
        elif style == "gold":
            paint(ch, mat(GOLD, emit=0.45, metal=0.3, rough=0.25, coat=0.8))
        elif style == "rainbow":
            paint(ch, mat(hue(i * 0.17 + 0.05), emit=1.2, rough=0.3))
        else:
            sat = colorsys.rgb_to_hsv(*color)
            vivid = colorsys.hsv_to_rgb(sat[0], min(1, sat[1] * 1.15), min(1, sat[2] * 1.05))
            paint(ch, mat(vivid, emit=emit_glow if role in emit_roles else 0.0, rough=0.45))
    for o in new:
        if o.name.endswith("_Origin") or "_Origin." in o.name:
            o.hide_render = True
    return root


def tree(fn, style=None):
    return model("make_trees.py", fn, style)


def animal(fn, style=None):
    return model("make_animals.py", fn, style)


def creature(fn, style=None):
    extra = {"Head", "Tail", "TailOuter"} if fn == "comet" else set()
    return model("make_creatures.py", fn, style, emit_glow=2.5, emit_roles=EMIT_ROLES | extra)


def place(root, loc, scale=1.0, up=(0, 0, 1), spin=0.0, face=None, stretch=1.0):
    """Pose `root` en `loc`, son Z vers `up`, tourné de `spin` (degrés) autour de `up`."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(up).normalized())
    rot = q.to_matrix().to_4x4() @ Matrix.Rotation(math.radians(spin), 4, "Z")
    if face is not None:  # direction (monde) vers laquelle pointe le +Y local
        rot = Vector((0, 1, 0)).rotation_difference(Vector(face).normalized()).to_matrix().to_4x4()
    root.matrix_world = Matrix.Translation(Vector(loc)) @ rot @ Matrix.Diagonal((scale, scale * stretch, scale, 1))
    return root


# ---------------------------------------------------------------- planète en tuiles

BIOMES = {
    "earth": dict(tops=[(96, 205, 72), (120, 220, 85), (80, 185, 60), (105, 212, 78)], side=(140, 94, 56), core=(255, 140, 30)),
    "rock": dict(tops=[(150, 150, 165), (125, 125, 140), (175, 170, 178)], side=(90, 85, 95), core=(255, 90, 40)),
    "desert": dict(tops=[(245, 205, 110), (235, 188, 95), (252, 220, 135)], side=(205, 150, 80), core=(255, 140, 40)),
    "ice": dict(tops=[(230, 245, 255), (130, 200, 245), (95, 165, 235)], side=(70, 120, 190), core=(90, 220, 255)),
    "lava": dict(tops=[(65, 45, 50), (85, 55, 50), (255, 110, 30)], side=(50, 35, 38), core=(255, 80, 20), hot=(255, 110, 30)),
    "crystal": dict(tops=[(175, 115, 245), (135, 95, 225), (215, 155, 255)], side=(80, 50, 140), core=(255, 120, 255)),
    "nexus": dict(rainbow=True, side=(45, 30, 80), core=(170, 90, 255)),
}

CUBE = [((1, 0, 0), (0, 1, 0), (0, 0, 1)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)),
        ((0, 1, 0), (0, 0, 1), (1, 0, 0)), ((0, -1, 0), (1, 0, 0), (0, 0, 1)),
        ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (0, 1, 0), (1, 0, 0))]


class Planet:
    def __init__(self, center, R, n, biome="earth", holes=None, seed=1, depth=None, glow=1.0, core=True, core_color=None):
        """holes(direction, rng) -> True pour laisser une tuile vide (le noyau se voit)."""
        self.c, self.R = Vector(center), R
        bio = BIOMES[biome]
        rng = random.Random(seed)
        depth = depth or R * 0.14
        me = bpy.data.meshes.new("planet")
        obj = link(bpy.data.objects.new("planet", me))
        rainbow = bio.get("rainbow")
        if rainbow:
            tops = [mat(hue(i / 12, 0.75), emit=0.9 * glow, rough=0.25) for i in range(12)]
        else:
            tops = [mat(rgb(*t), emit=(1.6 * glow if t == bio.get("hot") else 0), rough=0.6) for t in bio["tops"]]
        for m in tops:
            me.materials.append(m)
        me.materials.append(mat(rgb(*bio["side"]), rough=0.8))
        side = len(tops)
        bm = bmesh.new()
        g = 0.045
        for F, A, B in CUBE:
            F, A, B = Vector(F), Vector(A), Vector(B)

            def d(u, v):
                return (F + math.tan(u * math.pi / 4) * A + math.tan(v * math.pi / 4) * B).normalized()

            for i in range(n):
                for j in range(n):
                    mid = d((i + 0.5) / n * 2 - 1, (j + 0.5) / n * 2 - 1)
                    if holes and holes(mid, rng):
                        continue
                    uv = [(i + g, j + g), (i + 1 - g, j + g), (i + 1 - g, j + 1 - g), (i + g, j + 1 - g)]
                    corners = [d(a / n * 2 - 1, b / n * 2 - 1) for a, b in uv]
                    top = [bm.verts.new(c * R) for c in corners]
                    bot = [bm.verts.new(c * (R - depth)) for c in corners]
                    f = bm.faces.new(top)
                    if rainbow:
                        h = (math.atan2(mid.y, mid.x) / (2 * math.pi) + mid.z * 0.35 + rng.uniform(-0.07, 0.07)) % 1
                        f.material_index = int(h * 12) % 12
                    else:
                        f.material_index = rng.randrange(len(tops))
                    bm.faces.new(list(reversed(bot))).material_index = side
                    for k in range(4):
                        bm.faces.new([top[k], bot[k], bot[(k + 1) % 4], top[(k + 1) % 4]]).material_index = side
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = R * 0.008
        mod.segments = 2
        obj.location = self.c
        if core:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=R - depth * 1.1, location=self.c, segments=32, ring_count=16)
            paint(bpy.context.active_object, mat(rgb(*(core_color or bio["core"])), emit=1.3 * glow))
        self.obj = obj

    def at(self, direction, lift=0.0):
        d = Vector(direction).normalized()
        return self.c + d * (self.R + lift), d

    def put(self, root, direction, scale=1.0, spin=0.0, lift=0.0):
        loc, d = self.at(direction, lift)
        return place(root, loc, scale, up=d, spin=spin)


def blob(center, axis, cos_min, jitter=0.07):
    """Un trou en forme de tache autour de `axis`."""
    a = Vector(axis).normalized()
    return lambda d, rng: d.dot(a) > cos_min + rng.uniform(-jitter, jitter)


# ---------------------------------------------------------------- avatar en blocs

def _block(size, offset, pivot, color_mat, parent, rnd=0.12, shape="box"):
    if shape == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(radius=size[0] / 2, depth=size[2], vertices=32)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    if shape != "cyl":
        o.data.transform(Matrix.Diagonal((*size, 1)))
    o.data.transform(Matrix.Translation(Vector(offset)))
    o.location = pivot
    mod = o.modifiers.new("bevel", "BEVEL")
    mod.width, mod.segments = rnd, 3
    bpy.ops.object.shade_smooth()
    paint(o, color_mat)
    o.parent = parent
    return o


def _ball(center, scl, m, parent):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=center, segments=20, ring_count=10)
    o = bpy.context.active_object
    o.scale = scl
    bpy.ops.object.shade_smooth()
    paint(o, m)
    o.parent = parent
    return o


def _arc(center, radius, thick, m, parent, smile=True):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=thick, major_segments=32, minor_segments=8)
    o = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(o.data)
    gone = [v for v in bm.verts if (v.co.y > -radius * 0.15 if smile else v.co.y < radius * 0.15)]
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    o.rotation_euler = (math.radians(90), 0, 0)
    o.location = center
    bpy.ops.object.shade_smooth()
    paint(o, m)
    o.parent = parent
    return o


SKIN = rgb(250, 205, 60)
LOOKS = {
    "hero": dict(skin=SKIN, shirt=rgb(30, 120, 230), pants=rgb(120, 200, 70)),
    "red": dict(skin=rgb(255, 220, 185), shirt=rgb(235, 60, 70), pants=rgb(40, 50, 80)),
    "purple": dict(skin=rgb(150, 95, 60), shirt=rgb(160, 80, 230), pants=rgb(30, 30, 40)),
    "orange": dict(skin=rgb(255, 215, 170), shirt=rgb(255, 150, 30), pants=rgb(40, 110, 200)),
    "teal": dict(skin=SKIN, shirt=rgb(30, 200, 180), pants=rgb(60, 60, 75)),
    "gold": dict(skin=SKIN, shirt=GOLD, pants=rgb(255, 160, 30), gold=True),
}


def avatar(look="hero", arms=(0, 10, 0, 10), legs=(0, 0), face="smile", crown=False, hold=None):
    """Un avatar en blocs, 5,2 de haut, pieds en z = 0, qui regarde vers -Y.
    arms = (avant D, écart D, avant G, écart G) en degrés ; legs = (avant D, avant G).
    face : smile, wow, sad. hold : un objet (racine) tenu au-dessus de la tête."""
    L = LOOKS[look]
    root = empty("avatar")
    gold = L.get("gold")
    skin = mat(L["skin"], rough=0.45, coat=0.3)
    shirt = mat(L["shirt"], metal=0.3 if gold else 0, rough=0.25 if gold else 0.5, emit=0.45 if gold else 0, coat=0.8 if gold else 0)
    pants = mat(L["pants"], rough=0.55)
    dark = mat(rgb(20, 18, 28), rough=0.3)
    _block((2, 1, 2), (0, 0, 0), (0, 0, 3), shirt, root)
    _block((1.3, 1.3, 1.2), (0, 0, 0), (0, 0, 4.62), skin, root, rnd=0.25, shape="cyl")
    for s, (fwd, side) in ((1, arms[:2]), (-1, arms[2:])):
        a = _block((1, 1, 2), (0, 0, -0.85), (s * 1.5, 0, 3.85), skin, root)
        a.rotation_euler = (math.radians(-fwd), math.radians(-side * s), 0)
    for s, fwd in ((1, legs[0]), (-1, legs[1])):
        leg = _block((0.98, 1, 2), (0, 0, -1), (s * 0.5, 0, 2), pants, root)
        leg.rotation_euler = (math.radians(-fwd), 0, 0)
    for s in (1, -1):
        _ball((s * 0.24, -0.6, 4.78), (0.09, 0.05, 0.15 if face != "wow" else 0.18), dark, root)
    if face == "wow":
        _ball((0, -0.62, 4.36), (0.13, 0.05, 0.17), dark, root)
    else:
        _arc((0, -0.6, 4.42 if face == "smile" else 4.3), 0.22, 0.045, dark, root, smile=(face == "smile"))
    if crown:
        cm = mat(GOLD, emit=0.5, metal=0.3, rough=0.2, coat=0.8)
        _block((1.45, 1.45, 0.35), (0, 0, 0), (0, 0, 5.32), cm, root, rnd=0.05, shape="cyl")
        for k in range(5):
            ang = k / 5 * 2 * math.pi
            bpy.ops.mesh.primitive_cone_add(radius1=0.22, depth=0.6, location=(math.cos(ang) * 0.6, math.sin(ang) * 0.6, 5.75))
            o = bpy.context.active_object
            paint(o, cm)
            o.parent = root
    if hold is not None:
        hold.parent = root
    return root


def grass_tile(size=1.8, top=(110, 215, 80), side=(140, 94, 56), glow=0.0):
    """Un bloc de la planète (herbe sur terre), centre en 0."""
    root = empty("tile")
    _block((size, size, size * 0.3), (0, 0, size * 0.1), (0, 0, 0), mat(rgb(*top), emit=glow), root, rnd=size * 0.06)
    _block((size * 0.98, size * 0.98, size * 0.45), (0, 0, -size * 0.25), (0, 0, 0), mat(rgb(*side)), root, rnd=size * 0.05)
    return root


def egg(radius, colors, cut=None, spots=(255, 255, 255)):
    """Un œuf (hauteur 2,6 × radius). cut : hauteur (0..1) où la coquille est cassée en zigzag."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, segments=48, ring_count=24)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((1, 1, 1.3, 1)))
    o.data.transform(Matrix.Translation((0, 0, radius * 1.3)))
    if cut is not None:
        h = cut * radius * 2.6
        bm = bmesh.new()
        bm.from_mesh(o.data)
        res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, h),
                                     plane_no=(0, 0, 1), clear_outer=True)
        edge = [v for v in bm.verts if abs(v.co.z - h) < 1e-4]
        edge.sort(key=lambda v: math.atan2(v.co.y, v.co.x))
        for k, v in enumerate(edge):
            v.co.z += radius * (0.22 if k % 2 else -0.12)
        bm.to_mesh(o.data)
        bm.free()
        sol = o.modifiers.new("shell", "SOLIDIFY")
        sol.thickness = radius * 0.06
    bpy.ops.object.shade_smooth()
    paint(o, mat(rgb(*colors), emit=0.35, rough=0.3, coat=0.6))
    rng = random.Random(4)
    for k in range(9):
        a = k / 9 * 2 * math.pi + rng.uniform(-0.2, 0.2)
        z = rng.uniform(0.25, (cut or 0.85) - 0.08) * radius * 2.6
        r = math.sqrt(max(0.0, 1 - ((z - radius * 1.3) / (radius * 1.3)) ** 2)) * radius
        p = Vector((math.cos(a) * r, math.sin(a) * r, z))
        bpy.ops.mesh.primitive_uv_sphere_add(radius=radius * 0.16, location=p, segments=16, ring_count=8)
        s = bpy.context.active_object
        s.scale = (1, 1, 1)
        s.rotation_euler = Vector((p.x, p.y, 0)).to_track_quat("Z", "Y").to_euler()
        s.scale = (1, 1, 0.3)
        paint(s, mat(rgb(*spots), emit=0.6, rough=0.3))
        s.parent = o
    return o


def island(center, radius, seed=3):
    """Une île volante : herbe dessus, roche en pointe dessous."""
    rng = random.Random(seed)
    root = empty("island")
    bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=1.4, vertices=14, location=(0, 0, -0.7))
    top = bpy.context.active_object
    paint(top, mat(rgb(105, 210, 80), rough=0.6))
    top.modifiers.new("b", "BEVEL").width = 0.3
    top.parent = root
    bpy.ops.mesh.primitive_cone_add(radius1=radius * 0.97, radius2=0, depth=radius * 0.9, vertices=14,
                                    location=(0, 0, -1.4 - radius * 0.45), rotation=(math.pi, 0, 0))
    rock = bpy.context.active_object
    for v in rock.data.vertices:
        v.co.x += rng.uniform(-0.5, 0.5)
        v.co.y += rng.uniform(-0.5, 0.5)
    paint(rock, mat(rgb(150, 105, 70), rough=0.9))
    rock.parent = root
    root.location = center
    return root


# ---------------------------------------------------------------- scène, lumière, rendu

def setup(w=1920, h=1080, world=(0.45, 0.5, 0.75), ambient=0.9):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            continue
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    try:
        sc.eevee.taa_render_samples = 48
    except AttributeError:
        pass
    wd = bpy.data.worlds.new("world")
    sc.world = wd
    try:
        wd.use_nodes = True
    except AttributeError:
        pass
    bg = wd.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (*[lin(x) for x in world], 1)
    bg.inputs[1].default_value = ambient
    light("key", (-0.55, -0.6, -0.75), 4.2, (1.0, 0.96, 0.88))
    light("rim", (0.6, 0.9, -0.15), 2.5, (0.55, 0.8, 1.0))
    return sc


def light(name, direction, energy, color):
    data = bpy.data.lights.new(name, "SUN")
    data.energy = energy
    data.color = color
    data.angle = math.radians(8)
    o = link(bpy.data.objects.new(name, data))
    o.rotation_euler = Vector(direction).to_track_quat("-Z", "Y").to_euler()
    return o


def camera(loc, target, lens=35):
    data = bpy.data.cameras.new("cam")
    data.lens = lens
    cam = link(bpy.data.objects.new("cam", data))
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def render(name):
    OUT.mkdir(exist_ok=True)
    sc = bpy.context.scene
    sc.render.filepath = str(OUT / f"{name}.png")
    bpy.ops.render.render(write_still=True)
    print(f"rendu : {name}")


def up(x, y, z=None, R=None):
    """Direction d'un point (x, y) vu de face sur le haut d'une planète."""
    return Vector((x, y, z if z is not None else 1)).normalized()


# ---------------------------------------------------------------- les scènes

def scene_build():
    """Construis ta planète : l'avatar brandit un bloc au sommet d'une planète en chantier."""
    setup()
    p = Planet((8.5, 0, -13.5), 13, 9, "earth", holes=blob(0, (0.5, -0.62, 0.6), 0.88), seed=2)
    tile = grass_tile(1.9)
    place(tile, (0, 0, 7.0))
    tile.rotation_euler = (math.radians(12), math.radians(-18), math.radians(25))
    hero = avatar("hero", arms=(10, 160, 10, 160), face="smile", hold=tile)
    p.put(hero, (-0.12, -0.2, 1), scale=1.2, spin=-12)
    p.put(tree("leafy"), (0.5, 0.25, 0.83), scale=0.8)
    p.put(tree("fruit"), (-0.5, 0.3, 0.82), scale=0.65)
    p.put(animal("fox"), (-0.38, -0.42, 0.82), scale=1.1, spin=200)
    p.put(animal("hamster"), (0.1, -0.5, 0.86), scale=1.0, spin=165)
    for k, (x, z, s) in enumerate(((18.5, 0.0, 1.4), (16.5, 3.5, 1.1), (20.5, 4.5, 0.9))):
        t = grass_tile(s)
        place(t, (x, -4, z))
        t.rotation_euler = (0.4 * k + 0.3, 0.6 - 0.3 * k, 0.5 * k)
    b = creature("butterfly", "gold")
    place(b, (16.0, -6, 8.0), scale=2.4, spin=200)
    camera((0, -38, 11), (2.5, 0, -1.5))
    render("build")


def scene_levels():
    """Niveau 1 contre niveau 999 : deux moitiés, rendues à part."""
    setup(1100, 1080, world=(0.4, 0.42, 0.5), ambient=0.7)
    p = Planet((0, 0, -3.5), 4.2, 5, "earth", holes=lambda d, rng: d.z < 0.3 + rng.uniform(-0.15, 0.15), seed=5, glow=0.25,
               core_color=(120, 85, 60))
    p.put(avatar("hero", arms=(0, 6, 0, 6), face="sad"), (0.12, -0.25, 1), scale=0.55, spin=8)
    p.put(tree("leafy"), (-0.35, 0.2, 1), scale=0.22)
    camera((0, -21, 2), (0, 0, -0.6))
    render("levels_left")

    setup(1100, 1080, world=(0.6, 0.45, 0.85), ambient=1.0)
    p = Planet((0, 0, -4.2), 7.0, 12, "nexus", seed=7, glow=1.2)
    p.put(avatar("gold", arms=(0, 150, 0, 150), face="smile", crown=True), (0.0, -0.3, 1), scale=0.85)
    for d, fn, s in (((-0.6, -0.15, 0.75), "crystal", 0.42), ((0.62, 0.1, 0.75), "void", 0.4), ((0.35, -0.6, 0.6), "crystal", 0.3)):
        p.put(tree(fn), d, scale=s)
    p.put(animal("phoenix", "gold"), (-0.45, -0.75, 0.45), scale=0.75, spin=170)
    p.put(animal("titan"), (0.55, -0.7, 0.4), scale=0.75, spin=200)
    for k, (x, z, fn, st) in enumerate(((-7.5, 4.5, "cosmic", "rainbow"), (7.0, 5.5, "butterfly", "gold"),
                                       (-8.0, -1.0, "bee", "gold"), (8.2, 0.8, "cosmic", "gold"),
                                       (-3.5, 7.8, "butterfly", "rainbow"), (4.0, 8.2, "firefly", "gold"))):
        place(creature(fn, st), (x, -2, z), scale=1.7, spin=180 + (-25 if x > 0 else 25))
    camera((0, -27, 2.5), (0, 0, 0.6))
    render("levels_right")


def scene_rare():
    """Super rare : une créature arc-en-ciel géante devant un avatar ébahi."""
    setup(world=(0.55, 0.5, 0.85))
    ground = Planet((0, 6, -66), 60, 30, "earth", seed=9, core=False)
    b = creature("butterfly", "rainbow")
    place(b, (4.5, -2, 1.5), scale=7.5)
    b.rotation_euler = (math.radians(110), 0, math.radians(-12))
    hero = avatar("hero", arms=(40, 120, 40, 120), face="wow")
    ground.put(hero, (-8.0, -7.0, 60), scale=1.3, spin=-30)
    for x, y, fn in ((-4.5, -5, "ladybug"), (-1.0, -7, "snail"), (11, -4, "frog")):
        ground.put(creature(fn), (x, y, 60), scale=1.6, spin=170)
    ground.put(tree("leafy"), (-17, 9, 60), scale=0.9)
    ground.put(tree("fruit"), (14, 6, 60), scale=0.8)
    camera((0, -31, 1.5), (0, 0, 0.5))
    render("rare")


def scene_comets():
    """Pluie de comètes sur l'île, les avatars attrapent des créatures dorées."""
    setup(world=(0.45, 0.4, 0.8))
    island((1.5, 2, -6.0), 12.5)
    for x, y, look, arms, sp in ((-6, -2, "hero", (20, 150, 20, 150), -15), (0.5, -4, "red", (0, 160, 60, 40), 5),
                                 (6.5, -1, "purple", (30, 140, 30, 140), 20)):
        place(avatar(look, arms=arms, face="wow" if look == "red" else "smile"), (x, y, -6), scale=1.0, spin=sp)
    for x, y, fn in ((-2.5, -6, "frog"), (3.5, -7, "beetle"), (10, -3, "snail"), (-9.5, -4, "ladybug")):
        place(creature(fn, "gold"), (x, y, -6), scale=1.8, spin=180 + x * 3)
    place(tree("leafy"), (-11, 6, -6), scale=0.8)
    place(tree("fruit"), (11.5, 7, -6), scale=0.75)
    fall = Vector((-0.55, 0, -0.83))
    rng = random.Random(11)
    for x, z, s in ((-8, 9, 3.0), (-1, 11, 2.4), (5, 8.5, 3.4), (12, 10.5, 2.6), (16, 4.5, 3.0), (2, 4, 2.2),
                    (-14, 7, 2.0), (9, 1.0, 1.8), (17.5, 12, 2.2)):
        cm = creature("comet", "gold" if rng.random() < 0.3 else None)
        place(cm, (x, rng.uniform(-2, 4), z), scale=s * 0.8, face=fall, stretch=2.6)
        for ch in cm.children_recursive:
            if ch.type != "MESH":
                continue
            if "_TailOuter" in ch.name:
                paint(ch, mat(rgb(255, 120, 30), emit=3.0))
            elif "_Tail" in ch.name:
                paint(ch, mat(rgb(255, 220, 60), emit=4.0))
            elif "_Head" in ch.name:
                paint(ch, mat(rgb(255, 250, 220), emit=5.0))
    camera((0, -38, 5), (0, 0, 0))
    render("comets")


def scene_pets():
    """Animaux mythiques : un œuf doré éclate, un phénix en sort."""
    setup(world=(0.55, 0.45, 0.8))
    e = egg(3.6, (255, 205, 60), cut=0.62, spots=(170, 90, 255))
    e.location = (3, 0, -10.5)
    place(animal("phoenix"), (3, -1, -5.6), scale=2.7, spin=180)
    place(animal("griffin"), (-5.0, 1, -9.0), scale=2.1, spin=150)
    place(animal("titan"), (12.0, 1, -9.5), scale=2.0, spin=215)
    hero = avatar("orange", arms=(30, 110, 30, 110), face="wow")
    place(hero, (-11.5, -2, -9.5), scale=1.2, spin=-30)
    camera((0, -32, 1.0), (0, 0, -0.5))
    render("pets")


def scene_planets():
    """11 planètes : de la petite Terre au Nexus arc-en-ciel."""
    setup(world=(0.45, 0.45, 0.8))
    rows = [("earth", (-16.5, 0, -7.5), 2.2, "leafy"), ("rock", (-11, 0, -5.4), 2.6, "pine"),
            ("desert", (-4.8, 0, -4.4), 3.0, "cactus"), ("ice", (1.8, 0, -2.4), 3.4, "pine"),
            ("lava", (8.7, 0, 0.6), 3.8, "charred"), ("crystal", (16.3, 0, 4.6), 4.2, "crystal")]
    planets = []
    for i, (bio, c, R, tr) in enumerate(rows):
        n = 6 + i
        p = Planet(c, R, n, bio, seed=20 + i, glow=0.8)
        p.put(tree(tr), (0.45, 0.1, 1), scale=R * 0.11)
        planets.append(p)
    nexus = Planet((3, 26, 13), 8.5, 14, "nexus", seed=30, glow=1.3)
    nexus.put(tree("void"), (-0.3, -0.2, 1), scale=0.6)
    hero = avatar("hero", arms=(0, 165, 0, 165), legs=(25, -15), face="smile")
    planets[0].put(hero, (0.05, -0.3, 1), scale=0.6, lift=0.9, spin=-25)
    place(animal("hamster"), planets[1].at((-0.3, -0.5, 1))[0], scale=0.5, up=planets[1].at((-0.3, -0.5, 1))[1], spin=170)
    camera((0, -40, 1.5), (0, 0, 0))
    render("planets")


def scene_friends():
    """Jouer entre amis : quatre avatars font la fête au sommet d'une planète."""
    setup(world=(0.5, 0.5, 0.85))
    p = Planet((0, 2, -16.5), 14, 9, "earth", seed=40)
    cast = [("red", (-8.2, -1.0), (20, 140, 0, 20), "smile", 18), ("hero", (-2.8, -3.0), (10, 140, 10, 140), "smile", 5),
            ("purple", (2.8, -3.0), (0, 30, 20, 150), "wow", -6), ("orange", (8.2, -1.0), (10, 140, 10, 140), "smile", -18)]
    for look, (x, y), arms, face, sp in cast:
        p.put(avatar(look, arms=arms, face=face), (x / 14, y / 14, 1), scale=1.05, spin=sp)
    p.put(tree("leafy"), (-0.62, 0.35, 0.75), scale=0.75)
    p.put(tree("fruit"), (0.6, 0.4, 0.75), scale=0.7)
    p.put(animal("fox"), (-0.2, -0.55, 0.85), scale=0.8, spin=190)
    p.put(animal("bear"), (0.3, -0.55, 0.82), scale=0.8, spin=170)
    camera((0, -34, 3.0), (0, 0, -0.5))
    render("friends")


def scene_icons():
    """Trois icônes carrées (1024, réduites à 512 ensuite)."""
    setup(1024, 1024)
    p = Planet((0, 0, -4.6), 6.2, 7, "earth", holes=blob(0, (0.55, -0.7, 0.45), 0.9), seed=50)
    p.put(avatar("hero", arms=(10, 140, 10, 140), face="smile"), (0.0, -0.3, 1), scale=0.95)
    p.put(tree("leafy"), (0.6, 0.15, 0.8), scale=0.42)
    p.put(animal("fox"), (-0.55, -0.55, 0.7), scale=0.75, spin=200)
    camera((0, -19, 3.5), (0, 0, 0.8))
    render("icon_planet")

    setup(1024, 1024)
    mini = Planet((0, 0, 0), 1.7, 6, "nexus", seed=51, glow=1.4)
    holder = empty("mini")
    mini.obj.parent = holder
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o is not mini.obj and o.parent is None and o.name.startswith("Sphere"):
            o.parent = holder
    holder.location = (0, -0.3, 7.6)
    hero = avatar("hero", arms=(5, 168, 5, 168), face="wow", hold=None)
    place(hero, (0, 0, 0))
    holder.parent = hero
    place(creature("cosmic", "gold"), (-3.2, -1, 6.6), scale=1.4, spin=200)
    place(creature("butterfly", "gold"), (3.3, -1, 5.6), scale=1.5, spin=160)
    camera((0, -12.5, 5.0), (0, 0, 4.6))
    render("icon_hold")

    setup(1024, 1024, world=(0.6, 0.45, 0.85))
    p = Planet((0, 0, -3.0), 6.0, 10, "nexus", seed=52, glow=1.2)
    p.put(avatar("gold", arms=(0, 150, 0, 150), face="smile", crown=True), (0.0, -0.3, 1), scale=0.9)
    p.put(tree("crystal"), (-0.6, 0.1, 0.8), scale=0.38)
    p.put(animal("phoenix", "gold"), (0.55, -0.5, 0.6), scale=0.7, spin=200)
    camera((0, -18, 3.2), (0, 0, 1.6))
    render("icon_nexus")


SCENES = {"build": scene_build, "levels": scene_levels, "rare": scene_rare, "comets": scene_comets,
          "pets": scene_pets, "planets": scene_planets, "friends": scene_friends, "icons": scene_icons}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in args or SCENES:
        SCENES[name]()


main()
