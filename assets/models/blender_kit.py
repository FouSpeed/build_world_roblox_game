# Outils communs aux scripts Blender des objets (machines, et les suivants).
#
# Les coordonnées s'écrivent comme dans Roblox, dans le repère de l'objet : X à droite, Y vers
# le haut (sol à y = 0), Z vers l'arrière (l'avant est -Z). `P` les convertit pour Blender
# (Z en haut, avant vers +Y). 1 unité = 1 stud.
#
# Chaque objet est un « groupe » : des pièces "<nom>_<rôle>" posées sous un parent vide "<nom>",
# avec un repère "<nom>_Origin" à l'origine. Le jeu colore chaque pièce selon son rôle. Le
# groupe "compass" (Origin, Front à l'avant, Right à droite) dit au serveur comment l'import a
# tourné le modèle (voir src/server/MeshLoader.luau).

import math
import os

import bpy
from mathutils import Euler, Vector

PREVIEW_DARK = (0.04, 0.03, 0.05)


def P(x, y, z):
    """Roblox (x, y, z) -> Blender."""
    return Vector((x, -z, y))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    Group.created.clear()


def _active():
    return bpy.context.active_object


def bevel(obj, width=0.06, segments=2):
    mod = obj.modifiers.new("bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    return obj


def box(size, center, rot=(0, 0, 0), round_=0.06):
    """Une boîte de taille Roblox (sx, sy, sz) centrée en `center`, aux bords arrondis.
    `rot` : angles Roblox (x, y, z) en radians."""
    sx, sy, sz = size
    bpy.ops.mesh.primitive_cube_add(size=1, location=P(*center))
    obj = _active()
    obj.scale = (sx, sz, sy)
    rx, ry, rz = rot
    obj.rotation_euler = Euler((rx, -rz, ry), "XZY")
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if round_ > 0:
        bevel(obj, round_)
    return obj


def ball(diameter, center, scl=(1, 1, 1), seg=14, rings=7):
    """Une boule ; `scl` en axes Roblox."""
    sx, sy, sz = scl
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=seg, ring_count=rings, radius=diameter / 2, location=P(*center), scale=(sx, sz, sy)
    )
    return _active()


def rod(a, b, d1, d2=None, verts=12, round_=0.0):
    """Un cylindre (ou un cône si d2) de a vers b, diamètres d1 et d2."""
    a, b = P(*a), P(*b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts,
        radius1=d1 / 2,
        radius2=(d1 if d2 is None else d2) / 2,
        depth=d.length,
        location=(a + b) / 2,
        rotation=d.to_track_quat("Z", "Y").to_euler(),
    )
    obj = _active()
    if round_ > 0:
        bevel(obj, round_)
    return obj


def disc(diameter, y, height, x=0, z=0, verts=24, round_=0.05):
    """Un cylindre debout, posé à la hauteur y."""
    return rod((x, y, z), (x, y + height, z), diameter, verts=verts, round_=round_)


def ring(diameter, thickness, center, axis="y", seg=24, mseg=6):
    """Un anneau (tore) ; `axis` : l'axe Roblox qui le traverse."""
    rot = {"y": (0, 0, 0), "x": (0, math.radians(90), 0), "z": (math.radians(90), 0, 0)}[axis]
    bpy.ops.mesh.primitive_torus_add(
        major_radius=diameter / 2,
        minor_radius=thickness / 2,
        major_segments=seg,
        minor_segments=mseg,
        location=P(*center),
        rotation=rot,
    )
    return _active()


def cut_below(obj, y):
    """Retire la partie d'un objet sous la hauteur Roblox y (un dôme posé sur un socle)."""
    import bmesh

    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, y), plane_no=(0, 0, 1), clear_inner=True)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def flat(objs):
    out = []
    for o in objs:
        out.extend(flat(o) if isinstance(o, (list, tuple)) else [o])
    return out


class Group:
    """Un objet du jeu : ses pièces par rôle, sous un parent vide."""

    created = []  # dans l'ordre de création (pour l'aperçu)

    def __init__(self, name):
        self.name = name
        Group.created.append(self)
        self.root = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(self.root)
        marker = self.add("Origin", [ball(0.04, (0, 0, 0), seg=4, rings=2)], (1, 0, 1), smooth=False)
        marker.hide_render = True

    def add(self, role, objs, color, smooth=True):
        objs = flat(objs)
        for o in objs:
            for mod in list(o.modifiers):
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        obj = _active()
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if smooth:
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
        else:
            bpy.ops.object.shade_flat()
        name = f"{self.name}_{role}"
        obj.name = name
        obj.data.name = name
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*color, 1)
        obj.data.materials.append(mat)
        obj.parent = self.root
        return obj


def compass():
    g = Group("compass")
    g.add("Front", [ball(0.1, (0, 0, -1), seg=4, rings=2)], (1, 1, 0), smooth=False).hide_render = True
    g.add("Right", [ball(0.1, (1, 0, 0), seg=4, rings=2)], (1, 1, 0), smooth=False).hide_render = True
    g.root.hide_render = True


def fix_normals():
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.mesh.normals_make_consistent(inside=False)
            bpy.ops.object.mode_set(mode="OBJECT")


def roots():
    return [o for o in bpy.context.scene.objects if o.parent is None and o.type == "EMPTY" and o.name != "compass"]


def report():
    lines = []
    for root in roots():
        tris = sum(sum(len(p.vertices) - 2 for p in ch.data.polygons) for ch in root.children)
        lines.append(f"{root.name}: {len(root.children)} pièces, {tris} triangles")
    print("\n".join(lines))


def export(path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True)


def preview(path, columns=3, spacing=6.0, ortho=16.0, facing=-1):
    """Les objets sur une grille, vus de trois quarts du côté `facing` (-1 : -Z, l'avant)."""
    items = roots()
    for i, root in enumerate(items):
        root.location = P((i % columns) * spacing, 0, (i // columns) * spacing)
    rows = (len(items) + columns - 1) // columns
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1200
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    target = P((columns - 1) * spacing / 2, 1.5, (rows - 1) * spacing / 2)
    cam.location = target + P(8, 12, 18 * facing)
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def here(file):
    return os.path.dirname(os.path.abspath(file))


# Aperçu soigné (Cycles) : sol herbe, ciel, soleil, noms des objets. Les couleurs sont lues comme le
# jeu les lit (sRGB) ; Fire, FireHot et Glow brillent comme du Neon, Iron est métallique.
EMISSIVE = {"Fire": 2.2, "ChimneyFire": 2.2, "FireHot": 4.5, "Glow": 1.4, "Orb": 1.4, "Spinner": 1.4, "NodeX": 1.4, "NodeZ": 1.4}
METALLIC = {"Iron": 0.85}
ROUGHNESS = {"Iron": 0.32, "Leather": 0.75, "Wood": 0.7}


def _finish_materials():
    for mat in bpy.data.materials:
        role = mat.name.rsplit("_", 1)[-1]
        lin = tuple(ch**2.2 for ch in mat.diffuse_color[:3])
        try:
            mat.use_nodes = True
        except Exception:
            pass
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*lin, 1)
        bsdf.inputs["Roughness"].default_value = ROUGHNESS.get(role, 0.62)
        bsdf.inputs["Metallic"].default_value = METALLIC.get(role, 0.0)
        if role in EMISSIVE:
            bsdf.inputs["Emission Color"].default_value = (*lin, 1)
            bsdf.inputs["Emission Strength"].default_value = EMISSIVE[role]


def showcase(path, columns=4, spacing=8.5, width=2200, height=1150, samples=64, label_dist=3.9, size=0.7, zoom=1.0):
    """Les objets sur une grille, vus de l'avant (+Z) en perspective, avec leur nom. À appeler
    après l'export : ajoute un sol, des étiquettes et des lumières."""
    items = [g.root for g in Group.created if g.name != "compass"]
    rows = (len(items) + columns - 1) // columns
    for i, root in enumerate(items):
        x, z = (i % columns) * spacing, (i // columns) * spacing * 1.2
        root.location = P(x, 0, z)
        bpy.ops.object.text_add(location=P(x, 0.05, z + label_dist), rotation=(math.radians(90), 0, 0))
        text = _active()
        text.data.body = root.name
        text.data.size = size
        text.data.align_x = "CENTER"
        text.data.extrude = 0.04
        label = bpy.data.materials.new("label_Text")
        label.diffuse_color = (0.95, 0.95, 0.95, 1)
        text.data.materials.append(label)
    bpy.ops.mesh.primitive_plane_add(size=160, location=(0, 0, -0.01))
    ground = bpy.data.materials.new("ground_Ground")
    ground.diffuse_color = (112 / 255, 168 / 255, 92 / 255, 1)
    _active().data.materials.append(ground)
    _finish_materials()

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*(ch**2.2 for ch in (150 / 255, 190 / 255, 235 / 255)), 1)
    bg.inputs[1].default_value = 1.1
    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.energy, sun_data.angle, sun_data.color = 4.0, 0.12, (1.0, 0.95, 0.86)
    sun = bpy.data.objects.new("sun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), math.radians(8), math.radians(-35))
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = 34
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    target = P((columns - 1) * spacing / 2, 1.8, (rows - 1) * spacing * 0.6)
    dist = max((columns - 1) * spacing + 7, 14) * 1.45 * zoom
    cam.location = target + P(dist * 0.05, dist * 0.52, dist * 0.8)
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
