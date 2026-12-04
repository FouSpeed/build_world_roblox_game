"""Fabrique la planche des dessins de l'Index : 54 autocollants colorés à contour foncé.

Les dessins viennent des modèles 3D du jeu (assets/models) : Blender les rend en aplats, avec un
contour autour de chaque pièce, puis Pillow ajoute l'ombre à deux tons, le grand contour et les
versions dorées et arc-en-ciel. L'ordre des cases est celui de l'Index (Game/Collection).

Lancer depuis la racine du projet :  python -P assets/icons/make_index.py
Il faut Pillow et Blender. Produit assets/icons/index/sheet.png (envoyée sur Roblox) et
preview.png (la même sur fond clair et sombre, pour la regarder).
"""

import math
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"

# Les mêmes ordres que LootConfig.Rarities, AnimalConfig.Roles et CreatureConfig.All.
RARITIES = ["common", "rare", "epic", "legendary", "mythic", "celestial"]
ANIMALS = [f"{role}_{rarity}" for rarity in RARITIES for role in ("collector", "placer")]
CREATURES = ["butterfly", "ladybug", "snail", "firefly", "bee", "beetle", "frog", "fish",
             "salamander", "cosmic", "jelly", "comet"]

RENDER = 512  # taille des rendus
CELL, ART = 128, 124  # la case de la planche et la place du dessin
COLUMNS = 8
INK = (38, 26, 52)  # la couleur des contours


# --- Rendu (dans Blender) ------------------------------------------------------------------------

def render(out):
    import bpy
    from mathutils import Vector

    sys.path.insert(0, os.path.join(HERE, "..", "models"))
    import blender_kit
    import make_animals
    import make_creatures
    import make_trees

    # Les arbres : la forme de la Terre, feuillage teinté à la rareté (Models.foliageColor).
    leaves = (58, 160, 70)
    tints = {"common": (200, 210, 220), "rare": (80, 160, 255), "epic": (180, 100, 240),
             "legendary": (255, 190, 40), "mythic": (255, 80, 110), "celestial": (110, 245, 235)}

    def tree(rarity):
        # Plus teinté que dans le jeu (0,55), et trois fruits : les raretés se distinguent en petit.
        mix = tuple((a + (b - a) * 0.8) / 255 for a, b in zip(leaves, tints[rarity]))
        make_trees.FOLIAGE = mix
        make_trees.FOLIAGE_DARK = tuple(v * 0.8 for v in mix)
        make_trees.TRUNK = (133 / 255, 88 / 255, 52 / 255)
        make_trees.leafy()
        fruits = blender_kit.Group("fruits")
        spots = ((1.5, 7.6, -2.1), (-2.0, 6.1, -2.1), (0.5, 5.4, -2.5))
        fruits.add("Fruit", [blender_kit.ball(1.25, spot) for spot in spots], tuple(v / 255 for v in tints[rarity]))

    animal_names = ["hamster", "ant", "squirrel", "beaver", "raccoon", "mole", "fox", "bear",
                    "griffin", "golem", "phoenix", "titan"]
    builds = {f"animals_{key}": getattr(make_animals, name) for key, name in zip(ANIMALS, animal_names)}
    builds.update({f"trees_{r}": (lambda r=r: tree(r)) for r in RARITIES})
    builds.update({f"creatures_{k}": getattr(make_creatures, k) for k in CREATURES})

    for key, build in builds.items():
        snapshot(out, key, build)


def snapshot(out, key, build):
    """Trois rendus (couleurs, lumière, masque) du modèle que `build` construit."""
    import bpy
    from mathutils import Vector

    import blender_kit

    def linear(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    high = {"creatures_butterfly": 1.5, "creatures_salamander": 1.1, "creatures_fish": 0.35}
    blender_kit.reset()
    build()
    for obj in list(bpy.context.scene.objects):
        if obj.type == "MESH" and obj.name.endswith("_Origin"):
            bpy.data.objects.remove(obj)
    blender_kit.fix_normals()
    bpy.context.view_layer.update()
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    points = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]

    # La caméra : de trois quarts avant (la tête vers +Y), cadrée au plus juste.
    if key.startswith("trees_"):
        view = Vector((0.3, 1, 0.25))
    else:
        view = Vector((0.62, 1, high.get(key, 0.45)))
    view.normalize()
    rotation = (-view).to_track_quat("-Z", "Y")
    right, up = rotation @ Vector((1, 0, 0)), rotation @ Vector((0, 1, 0))
    xs, ys = [p.dot(right) for p in points], [p.dot(up) for p in points]
    size = max(max(xs) - min(xs), max(ys) - min(ys))
    middle = right * (max(xs) + min(xs)) / 2 + up * (max(ys) + min(ys)) / 2
    depth = sum((p.dot(view) for p in points)) / len(points)
    data = bpy.data.cameras.new("cam")
    data.type = "ORTHO"
    data.ortho_scale = size * 1.12
    camera = bpy.data.objects.new("cam", data)
    bpy.context.scene.collection.objects.link(camera)
    camera.location = middle + view * (depth + size * 5)
    camera.rotation_euler = rotation.to_euler()

    # Le contour de chaque pièce : une coque un peu plus grosse, retournée, couleur encre.
    ink = bpy.data.materials.new("ink")
    ink.diffuse_color = (*(linear(v / 255) for v in INK), 1)
    bases = []
    for obj in meshes:
        material = obj.data.materials[0]
        r, g, b, _ = material.diffuse_color
        role = obj.name.split("_")[-1]
        feature = role in ("Dark", "EyeWhite", "Nose", "Tooth") and not key.startswith("trees_")
        bases.append((material, (linear(r), linear(g), linear(b), 1), feature))
        obj.data.materials.append(ink)
        shell = obj.modifiers.new("contour", "SOLIDIFY")
        shell.thickness = size * 0.011
        shell.offset = 1
        shell.use_flip_normals = True
        shell.use_rim = False
        shell.material_offset = 1

    scene = bpy.context.scene
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = scene.render.resolution_y = RENDER
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.display.render_aa = "16"
    shading = scene.display.shading
    shading.color_type = "MATERIAL"
    shading.show_backface_culling = True

    # Trois passes : les couleurs, la lumière (tout blanc), ce qui peut changer de couleur.
    for name, light, paint in (
        ("color", "FLAT", lambda color, feature: color),
        ("light", "STUDIO", lambda color, feature: (0.8, 0.8, 0.8, 1)),
        ("mask", "FLAT", lambda color, feature: (0, 0, 0, 1) if feature else (1, 1, 1, 1)),
    ):
        for material, color, feature in bases:
            material.diffuse_color = paint(color, feature)
            material.specular_intensity = 0
            material.roughness = 1
        shading.light = light
        scene.render.filepath = os.path.join(out, f"{key}_{name}.png")
        bpy.ops.render.render(write_still=True)


# --- Assemblage (Pillow) -------------------------------------------------------------------------

def sticker(out, key, variant=None):
    """L'autocollant (ART x ART) fait des trois rendus de `key`."""
    from PIL import Image, ImageChops, ImageDraw, ImageFilter

    def load(key, name):
        return Image.open(os.path.join(out, f"{key}_{name}.png")).convert("RGBA")

    def smooth_step(image, low, high):
        return image.point(lambda v: max(0, min(255, int((v - low) * 255 / (high - low)))))

    def drawing(key, variant):
        color = load(key, "color")
        alpha = color.getchannel("A")
        body = color.convert("RGB")
        mask = ImageChops.multiply(load(key, "mask").convert("L"), alpha)
        box = alpha.getbbox()

        if variant:
            lum = body.convert("L")
            w, h = box[2] - box[0], box[3] - box[1]
            paint = Image.new("RGB", body.size)
            pixels = paint.load()
            tones = lum.load()
            for y in range(box[1], box[3]):
                for x in range(box[0], box[2]):
                    tone = tones[x, y] / 255
                    if variant == "golden":
                        t = max(0.0, min(1.0, 0.15 + 0.75 * tone + 0.35 * (0.5 - (y - box[1]) / h)))
                        low, mid, top = (196, 116, 8), (255, 193, 32), (255, 243, 160)
                        a, b, f = (low, mid, t * 2) if t < 0.5 else (mid, top, t * 2 - 1)
                        pixels[x, y] = tuple(int(i + (j - i) * f) for i, j in zip(a, b))
                    else:
                        t = ((x - box[0]) / w * 0.6 + (y - box[1]) / h * 0.6) % 1
                        stops = [(255, 70, 90), (255, 165, 40), (255, 232, 60), (80, 214, 100),
                                 (60, 170, 255), (180, 100, 245)]
                        s = t * (len(stops) - 1)
                        i = min(int(s), len(stops) - 2)
                        v = 0.72 + 0.28 * tone
                        pixels[x, y] = tuple(int((a + (b - a) * (s - i)) * v) for a, b in zip(stops[i], stops[i + 1]))
            body = Image.composite(paint, body, mask)

        # L'ombre à deux tons, là où la lumière de studio est faible. L'encre ne change pas.
        light = load(key, "light").convert("L")
        shade = smooth_step(light, 100, 135).point(lambda v: int(196 + v * (255 - 196) / 255))
        shade = Image.composite(shade, Image.new("L", body.size, 255), mask)
        body = ImageChops.multiply(body, Image.merge("RGB", (shade, shade, shade)))
        art = body.convert("RGBA")
        art.putalpha(alpha)

        # Le grand contour autour de toute la silhouette.
        wide = alpha.filter(ImageFilter.GaussianBlur(7))
        wide = smooth_step(wide, 8, 28)
        edge = Image.new("RGBA", art.size, (*INK, 0))
        edge.putalpha(ImageChops.lighter(wide, alpha))
        art = Image.alpha_composite(edge, art)

        art = art.crop(art.getbbox())
        scale = RENDER / max(art.size)
        art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
        square = Image.new("RGBA", (RENDER, RENDER), (0, 0, 0, 0))
        square.paste(art, ((RENDER - art.width) // 2, (RENDER - art.height) // 2))

        if variant:  # quelques éclats
            fill = (255, 250, 200, 255) if variant == "golden" else (255, 255, 255, 255)
            draw = ImageDraw.Draw(square)
            for cx, cy, r in ((70, 90, 58), (448, 150, 44), (420, 440, 34)):
                for grow, tint in ((12, (*INK, 255)), (0, fill)):
                    points = []
                    for i in range(8):
                        a = i * math.pi / 4
                        d = (r + grow * 2) if i % 2 == 0 else (r * 0.28 + grow)
                        points.append((cx + math.cos(a) * d, cy + math.sin(a) * d))
                    draw.polygon(points, fill=tint)
        return square.resize((ART, ART), Image.LANCZOS)

    return drawing(key, variant)


def compose(out):
    from PIL import Image

    cells = [sticker(out, f"animals_{k}") for k in ANIMALS]
    cells += [sticker(out, f"trees_{r}") for r in RARITIES]
    for variant in (None, "golden", "rainbow"):  # les pages creatures, golden, rainbow
        cells += [sticker(out, f"creatures_{k}", variant) for k in CREATURES]

    rows = (len(cells) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGBA", (COLUMNS * CELL, rows * CELL), (0, 0, 0, 0))
    for index, cell in enumerate(cells):
        x, y = (index % COLUMNS) * CELL, (index // COLUMNS) * CELL
        sheet.paste(cell, (x + (CELL - ART) // 2, y + (CELL - ART) // 2))
    folder = os.path.join(HERE, "index")
    os.makedirs(folder, exist_ok=True)
    sheet.save(os.path.join(folder, "sheet.png"), optimize=True)

    light = Image.new("RGBA", sheet.size, (236, 232, 244, 255))
    silhouettes = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    silhouettes.putalpha(sheet.getchannel("A"))
    dark = Image.new("RGBA", sheet.size, (74, 62, 110, 255))
    both = Image.new("RGBA", (sheet.width * 2, sheet.height))
    both.paste(Image.alpha_composite(light, sheet), (0, 0))
    both.paste(Image.alpha_composite(dark, silhouettes), (sheet.width, 0))
    both.save(os.path.join(folder, "preview.png"), optimize=True)
    print(f"{len(cells)} dessins, planche {sheet.width} x {sheet.height} dans {folder}")


def main():
    with tempfile.TemporaryDirectory() as out:
        done = subprocess.run([BLENDER, "-b", "--python-exit-code", "1", "-P", os.path.abspath(__file__), "--", out],
                              capture_output=True, text=True, errors="replace")
        if done.returncode != 0:
            print(done.stdout[-3000:], done.stderr[-3000:])
            sys.exit(1)
        compose(out)


if __name__ == "__main__":
    if "--" in sys.argv:
        render(sys.argv[sys.argv.index("--") + 1])
    else:
        main()
