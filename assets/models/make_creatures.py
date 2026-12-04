# Les 12 créatures à attraper, modélisées par Blender (sans texture : le jeu donne les couleurs).
#
# Lancer :
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b -P assets/models/make_creatures.py
# Produit, à côté de ce script :
#   creatures.glb          toutes les créatures, chacune à l'origine (envoyée sur Roblox)
#   creatures_preview.png  un aperçu des 12, pour les regarder avant l'envoi
#
# Repère de Blender : X à droite, Y vers l'avant (la tête), Z vers le haut, 1 m = 1 stud.
# Les marcheurs ont le sol à z = 0 ; les volants sont centrés sur l'origine (comme dans
# CreatureModels.luau). Chaque pièce s'appelle "<sorte>_<rôle>" ; le rôle dit au jeu sa couleur
# (voir CreatureMeshes.luau). "Wing_R"/"Wing_L" battent ; "<sorte>_Origin" marque l'origine.

import math
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))

# Couleurs de l'aperçu seulement (le jeu met les siennes).
PREVIEW = {
    "Dark": (0.04, 0.03, 0.05),
    "EyeWhite": (1, 1, 1),
    "Origin": (1, 0, 1),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def sph(r, loc, scl=(1, 1, 1), rot=(0, 0, 0), seg=12, rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=seg, ring_count=rings, radius=r, location=loc, rotation=rot, scale=scl
    )
    return bpy.context.active_object


def limb(a, b, r1, r2=None, verts=8):
    """Un cylindre (ou un cône si r2) de a vers b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    rot = d.to_track_quat("Z", "Y").to_euler()
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts,
        radius1=r1,
        radius2=r1 if r2 is None else r2,
        depth=d.length,
        location=(a + b) / 2,
        rotation=rot,
    )
    return bpy.context.active_object


def torus(major, minor, loc, rot=(0, 0, 0), seg=14, mseg=4):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major,
        minor_radius=minor,
        major_segments=seg,
        minor_segments=mseg,
        location=loc,
        rotation=rot,
    )
    return bpy.context.active_object


def mirrored(make):
    """Appelle make(signe) pour la droite (+1) et la gauche (-1)."""
    return [make(1), make(-1)]


def flat(objs):
    out = []
    for o in objs:
        out.extend(flat(o) if isinstance(o, list) else [o])
    return out


class Creature:
    def __init__(self, kind):
        self.kind = kind
        self.root = bpy.data.objects.new(kind, None)
        bpy.context.scene.collection.objects.link(self.root)
        marker = self.add("Origin", [sph(0.02, (0, 0, 0), seg=4, rings=2)], (1, 0, 1), smooth=False)
        marker.hide_render = True

    def add(self, role, objs, color, smooth=True):
        objs = flat(objs)
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        obj = bpy.context.active_object
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if smooth:
            bpy.ops.object.shade_smooth()
        else:
            bpy.ops.object.shade_flat()
        name = f"{self.kind}_{role}"
        obj.name = name
        obj.data.name = name
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*PREVIEW.get(role, color), 1)
        obj.data.materials.append(mat)
        obj.parent = self.root
        return obj


def eyes(c, x, y, z, r, look=1.0):
    """Deux yeux ronds (blanc et pupille) regardant vers l'avant."""
    c.add("EyeWhite", mirrored(lambda s: sph(r, (s * x, y, z), seg=10, rings=5)), (1, 1, 1))
    return mirrored(lambda s: sph(r * 0.55, (s * (x + r * 0.08), y + r * 0.62 * look, z + r * 0.12), seg=8, rings=4))


# --- Les créatures -----------------------------------------------------------------------------

def butterfly():
    c = Creature("butterfly")
    dark = [
        sph(0.12, (0, -0.05, 0), scl=(1, 3.8, 1)),
        sph(0.16, (0, 0.45, 0.02)),
        *mirrored(lambda s: limb((s * 0.05, 0.55, 0.1), (s * 0.2, 0.85, 0.35), 0.018, verts=5)),
        *mirrored(lambda s: sph(0.045, (s * 0.2, 0.85, 0.35), seg=8, rings=4)),
    ]
    dark += eyes(c, 0.09, 0.56, 0.08, 0.07)
    c.add("Dark", dark, (0, 0, 0))
    for side, s in (("R", 1), ("L", -1)):
        c.add(f"Wing_{side}", [
            sph(0.5, (s * 0.56, 0.2, 0), scl=(1, 0.72, 0.06), rot=(0, 0, math.radians(s * 22))),
            sph(0.36, (s * 0.44, -0.33, 0), scl=(1, 0.8, 0.06), rot=(0, 0, math.radians(s * -28))),
        ], (1, 0.55, 0.15))
        c.add(f"Wing_{side}_Spots", [
            sph(0.13, (s * 0.8, 0.3, 0.02), scl=(1, 1, 0.35), seg=10, rings=5),
            sph(0.1, (s * 0.52, -0.42, 0.02), scl=(1, 1, 0.35), seg=10, rings=5),
        ], (1, 0.95, 0.8))


def firefly():
    c = Creature("firefly")
    dark = [
        sph(0.2, (0, 0.35, 0.02)),
        sph(0.18, (0, 0.08, 0), scl=(1, 1.2, 0.9)),
        *mirrored(lambda s: limb((s * 0.06, 0.48, 0.15), (s * 0.18, 0.72, 0.38), 0.02, verts=5)),
    ]
    dark += eyes(c, 0.1, 0.5, 0.08, 0.09)
    c.add("Dark", dark, (0, 0, 0))
    c.add("Glow", [sph(0.27, (0, -0.32, -0.03), scl=(1, 1.35, 0.95), seg=16, rings=8)], (0.75, 1, 0.45))
    for side, s in (("R", 1), ("L", -1)):
        c.add(f"Wing_{side}", [
            sph(0.3, (s * 0.27, -0.08, 0.2), scl=(1, 0.5, 0.05), rot=(0, 0, math.radians(s * -25))),
        ], (0.86, 0.94, 1))


def beetle():
    c = Creature("beetle")
    c.add("Body", [sph(0.6, (0, -0.08, 0.4), scl=(0.95, 1.2, 0.62), seg=16, rings=8)], (0.25, 0.67, 0.35))
    dark = [
        sph(0.5, (0, -0.08, 0.24), scl=(0.88, 1.22, 0.42)),
        sph(0.6, (0, -0.08, 0.41), scl=(0.035, 1.21, 0.63), seg=12, rings=8),
        sph(0.3, (0, 0.68, 0.3), scl=(1, 0.85, 0.8)),
        *mirrored(lambda s: limb((s * 0.12, 0.88, 0.45), (s * 0.3, 1.15, 0.7), 0.025, verts=5)),
        *mirrored(lambda s: sph(0.05, (s * 0.3, 1.15, 0.7), seg=8, rings=4)),
    ]
    for y in (0.35, -0.05, -0.45):
        dark += mirrored(lambda s, y=y: limb((s * 0.38, y, 0.2), (s * 0.72, y + 0.08, 0.02), 0.045, verts=6))
    dark += eyes(c, 0.14, 0.86, 0.4, 0.1)
    c.add("Dark", dark, (0, 0, 0))


def fish():
    c = Creature("fish")
    c.add("Body", [sph(0.5, (0, 0, 0), scl=(0.6, 1.4, 0.85), seg=16, rings=8)], (0.27, 0.67, 0.94))
    c.add("Fins", [
        sph(0.35, (0, -0.82, 0.2), scl=(0.14, 1, 0.55), rot=(math.radians(35), 0, 0)),
        sph(0.35, (0, -0.82, -0.2), scl=(0.14, 1, 0.55), rot=(math.radians(-35), 0, 0)),
        sph(0.3, (0, -0.05, 0.38), scl=(0.12, 1.1, 0.55)),
    ], (1, 0.47, 0.35))
    c.add("Dark", eyes(c, 0.21, 0.36, 0.12, 0.12), (0, 0, 0))
    for side, s in (("R", 1), ("L", -1)):
        c.add(f"Wing_{side}", [
            sph(0.24, (s * 0.38, 0.05, -0.12), scl=(1, 0.6, 0.08), rot=(0, math.radians(s * 20), 0)),
        ], (0.75, 0.9, 1))


def salamander():
    c = Creature("salamander")
    c.add("Body", [
        sph(0.5, (0, 0, 0.25), scl=(0.55, 1.35, 0.42), seg=16, rings=8),
        sph(0.32, (0, 0.78, 0.3), scl=(1, 1.1, 0.72)),
        limb((0, -0.55, 0.22), (0, -1.45, 0.1), 0.17, 0.02, verts=10),
    ], (1, 0.43, 0.12))
    c.add("Legs", [
        *mirrored(lambda s: sph(0.13, (s * 0.32, 0.38, 0.1), scl=(1.5, 1, 0.75), seg=10, rings=5)),
        *mirrored(lambda s: sph(0.13, (s * 0.32, -0.42, 0.1), scl=(1.5, 1, 0.75), seg=10, rings=5)),
    ], (0.9, 0.35, 0.08))
    dark = [sph(0.075, (x, y, 0.42), scl=(1, 1, 0.5), seg=8, rings=4)
            for x, y in ((0.12, 0.2), (-0.1, -0.15), (0.08, -0.45), (-0.12, 0.45), (0, -0.75))]
    dark += eyes(c, 0.16, 0.92, 0.46, 0.11)
    c.add("Dark", dark, (0, 0, 0))


def ladybug():
    c = Creature("ladybug")
    center, radii = Vector((0, -0.05, 0.34)), Vector((0.52, 0.58, 0.36))
    c.add("Body", [sph(1, center, scl=radii, seg=16, rings=8)], (0.88, 0.16, 0.16))

    def on_shell(x, y):
        z = math.sqrt(max(0.0, 1 - (x / radii.x) ** 2 - ((y - center.y) / radii.y) ** 2))
        return (x, y, center.z + z * radii.z - 0.03)

    dark = [
        sph(0.27, (0, 0.55, 0.25), scl=(1, 0.8, 0.8)),
        sph(1, center + Vector((0, 0, 0.01)), scl=(0.03, radii.y + 0.01, radii.z + 0.01), seg=12, rings=8),
    ]
    for x, y, r in ((0.22, 0.2, 0.1), (-0.22, 0.2, 0.1), (0.25, -0.2, 0.11), (-0.25, -0.2, 0.11), (0.12, -0.45, 0.08), (-0.12, -0.45, 0.08)):
        dark.append(sph(r, on_shell(x, y), scl=(1, 1, 0.55), seg=10, rings=5))
    for y in (0.25, 0, -0.25):
        dark += mirrored(lambda s, y=y: limb((s * 0.35, y, 0.12), (s * 0.58, y + 0.05, 0.01), 0.035, verts=5))
    dark += eyes(c, 0.11, 0.7, 0.3, 0.09)
    c.add("Dark", dark, (0, 0, 0))


def snail():
    c = Creature("snail")
    c.add("Body", [
        sph(0.5, (0, 0.05, 0.15), scl=(0.45, 1.6, 0.32), seg=16, rings=8),
        sph(0.24, (0, 0.62, 0.32), scl=(1, 1.15, 1.1)),
        *mirrored(lambda s: limb((s * 0.07, 0.66, 0.48), (s * 0.16, 0.74, 0.82), 0.035, verts=6)),
    ], (0.85, 0.8, 0.62))
    c.add("Shell", [sph(0.48, (0, -0.15, 0.65), scl=(0.72, 1, 1), seg=16, rings=8)], (0.74, 0.47, 0.24))
    c.add("Spiral", [
        *mirrored(lambda s: torus(0.27, 0.035, (s * 0.31, -0.15, 0.65), rot=(0, math.radians(90), 0))),
        *mirrored(lambda s: torus(0.12, 0.035, (s * 0.345, -0.15, 0.65), rot=(0, math.radians(90), 0))),
    ], (0.55, 0.32, 0.15))
    dark = eyes(c, 0.16, 0.74, 0.86, 0.075)
    c.add("Dark", dark, (0, 0, 0))


def bee():
    c = Creature("bee")
    cy, rx, ry = -0.05, 0.36, 0.48
    c.add("Body", [sph(1, (0, cy, 0), scl=(rx, ry, rx), seg=16, rings=8)], (1, 0.8, 0.16))

    def band(y):
        r = rx * math.sqrt(max(0.0, 1 - ((y - cy) / ry) ** 2)) + 0.02
        return sph(1, (0, y, 0), scl=(r, 0.07, r), seg=16, rings=6)

    dark = [
        band(0.04), band(-0.22),
        sph(0.25, (0, 0.5, 0.03)),
        limb((0, -0.5, 0), (0, -0.68, 0), 0.07, 0.005, verts=8),
        *mirrored(lambda s: limb((s * 0.07, 0.62, 0.18), (s * 0.18, 0.82, 0.38), 0.02, verts=5)),
        *mirrored(lambda s: sph(0.04, (s * 0.18, 0.82, 0.38), seg=8, rings=4)),
    ]
    dark += eyes(c, 0.1, 0.63, 0.1, 0.09)
    c.add("Dark", dark, (0, 0, 0))
    for side, s in (("R", 1), ("L", -1)):
        c.add(f"Wing_{side}", [
            sph(0.32, (s * 0.3, -0.08, 0.36), scl=(1, 0.55, 0.06), rot=(0, math.radians(s * -15), math.radians(s * -15))),
        ], (0.9, 0.96, 1))


def frog():
    c = Creature("frog")
    c.add("Body", [
        sph(0.5, (0, 0, 0.33), scl=(0.92, 1, 0.66), seg=16, rings=8),
        *mirrored(lambda s: sph(0.19, (s * 0.25, 0.22, 0.64))),
    ], (0.35, 0.78, 0.27))
    c.add("Legs", [
        *mirrored(lambda s: sph(0.24, (s * 0.44, -0.22, 0.2), scl=(0.8, 1.3, 0.7))),
        *mirrored(lambda s: sph(0.15, (s * 0.52, 0.02, 0.03), scl=(1.2, 1.6, 0.3), seg=10, rings=5)),
        *mirrored(lambda s: sph(0.1, (s * 0.32, 0.42, 0.06), scl=(1, 1.4, 0.6), seg=10, rings=5)),
    ], (0.27, 0.66, 0.2))
    dark = eyes(c, 0.25, 0.3, 0.72, 0.13)
    dark.append(torus(0.16, 0.022, (0, 0.44, 0.35), rot=(math.radians(-60), 0, 0), seg=14, mseg=4))
    c.add("Dark", dark, (0, 0, 0))


def jelly():
    c = Creature("jelly")
    c.add("Bell", [sph(0.6, (0, 0, 0.1), scl=(1, 1, 0.72), seg=16, rings=8)], (0.47, 0.86, 1))
    strands = []
    for i in range(5):
        a = i * 2 * math.pi / 5 + math.pi / 5
        x, y = math.cos(a) * 0.32, math.sin(a) * 0.32
        pts = [(x, y, -0.1), (x * 1.15 + 0.06, y * 1.15, -0.42), (x * 0.95 - 0.06, y * 0.95, -0.72), (x * 1.05, y * 1.05, -1.0)]
        for p, q in zip(pts, pts[1:]):
            strands.append(limb(p, q, 0.045, 0.035, verts=6))
    c.add("Strands", strands, (0.75, 0.63, 1))
    c.add("Rim", [torus(0.5, 0.07, (0, 0, -0.12), seg=16, mseg=5)], (0.6, 0.9, 1))
    c.add("Dark", [
        *mirrored(lambda s: sph(0.075, (s * 0.17, 0.56, 0.16), seg=10, rings=5)),
        torus(0.08, 0.018, (0, 0.54, 0.0), rot=(math.radians(-60), 0, 0), seg=12, mseg=4),
    ], (0, 0, 0))


def comet():
    c = Creature("comet")
    c.add("Head", [sph(0.42, (0, 0, 0), seg=16, rings=8)], (0.67, 0.92, 1))
    c.add("Tail", [limb((0, -0.15, 0), (0, -1.9, 0.12), 0.4, 0.02, verts=14)], (0.47, 0.78, 1))
    c.add("TailOuter", [limb((0, -0.05, 0), (0, -1.35, 0.25), 0.5, 0.06, verts=14)], (0.6, 0.85, 1))
    c.add("Dark", mirrored(lambda s: sph(0.075, (s * 0.15, 0.37, 0.09), seg=10, rings=5)), (0, 0, 0))


def cosmic():
    c = Creature("cosmic")
    mesh = bpy.data.meshes.new("star")
    outer, inner, depth = 0.78, 0.34, 0.24
    verts = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        r = outer if i % 2 == 0 else inner
        verts.append((math.cos(a) * r, 0, math.sin(a) * r))
    verts += [(0, depth, 0), (0, -depth, 0)]
    faces = []
    for i in range(10):
        j = (i + 1) % 10
        faces.append((i, j, 10))
        faces.append((j, i, 11))
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    star = bpy.data.objects.new("star", mesh)
    bpy.context.scene.collection.objects.link(star)
    c.add("Star", [star], (0.75, 0.47, 1), smooth=False)
    dark = eyes(c, 0.12, 0.17, 0.08, 0.09)
    c.add("Dark", dark, (0, 0, 0))


BUILDERS = [butterfly, firefly, beetle, fish, salamander, ladybug, snail, bee, frog, jelly, comet, cosmic]


def main():
    reset()
    for build in BUILDERS:
        build()

    # Les normales des faces doivent pointer dehors (sinon Roblox les cache).
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.mesh.normals_make_consistent(inside=False)
            bpy.ops.object.mode_set(mode="OBJECT")

    report = []
    for root in [o for o in bpy.context.scene.objects if o.parent is None]:
        tris = sum(sum(len(p.vertices) - 2 for p in ch.data.polygons) for ch in root.children)
        report.append(f"{root.name}: {len(root.children)} pièces, {tris} triangles")
    print("\n".join(report))

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(HERE, "creatures.glb"),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
    )

    # L'aperçu : les 12 sur une grille, vues de trois quarts avant.
    roots = [o for o in bpy.context.scene.objects if o.parent is None]
    for i, root in enumerate(roots):
        root.location = ((i % 4) * 2.8, -(i // 4) * 3.2, 0)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1200
    scene.render.film_transparent = False
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 12.5
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    target = Vector((4.2, -3.2, 0.3))
    cam.location = target + Vector((5, 14, 9))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = os.path.join(HERE, "creatures_preview.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
