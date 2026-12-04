"""Fabrique les cinq dessins de l'arbre des compétences, en autocollants.

Même rendu que l'Index (make_index.py) : de petits modèles faits ici, aux couleurs du jeu,
contour foncé et ombre à deux tons.

Lancer depuis la racine du projet :  python -P assets/icons/make_skills.py
Il faut Pillow et Blender. Produit assets/icons/skills/sheet.png (envoyée sur Roblox : cinq
cases de 128, dans l'ordre places d'arbres, mains vertes, grand sac, composteurs, poseurs) et
preview.png.
"""

import math
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "models"))

import make_index

SKILLS = ["treeSlots", "greenHands", "bigBag", "fastComposters", "fastPlacers"]


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


GRASS, GRASS_DARK = c(96, 196, 80), c(66, 160, 66)
SOIL, SOIL_DARK = c(150, 108, 78), c(116, 82, 64)
TRUNK = c(133, 88, 52)
GOLD, GOLD_DARK, WHITE = c(255, 200, 60), c(225, 150, 30), c(244, 244, 250)
RED, RED_DARK = c(224, 90, 76), c(176, 62, 58)
BLUE, BLUE_DARK = c(66, 150, 240), c(48, 108, 190)
ORANGE = c(240, 150, 40)


def treeSlots():
    """Une jeune pousse dans son carré de terre, et un « + » doré."""
    from blender_kit import Group, ball, box, rod

    g = Group("treeSlots")
    g.add("Soil", [box((9.0, 2.2, 7.0), (0, 0, 0), round_=0.6)], SOIL)
    g.add("Grass", [box((9.4, 0.8, 7.4), (0, 1.4, 0), round_=0.35)], GRASS)
    g.add("Trunk", [rod((-1.4, 1.4, 0), (-1.4, 5.0, 0), 1.2, 0.8)], TRUNK)
    g.add("Leaves", [ball(4.2, (-1.4, 6.4, 0)), ball(2.8, (0.1, 5.4, -0.3)),
                     ball(2.8, (-2.9, 5.4, -0.3))], GRASS_DARK)
    g.add("Plus", [box((3.8, 1.3, 1.0), (3.0, 6.2, -1.0), round_=0.3),
                   box((1.3, 3.8, 1.0), (3.0, 6.2, -1.0), round_=0.3)], GOLD)


def greenHands():
    """Une main verte ouverte, une pièce d'or au-dessus."""
    from blender_kit import Group, ball, box, rod

    g = Group("greenHands")
    g.add("Palm", [box((5.0, 4.2, 2.0), (0, 0, 0), round_=0.9)], GRASS)
    fingers = []
    for x, top in ((-1.8, 4.2), (-0.6, 5.0), (0.6, 4.9), (1.8, 4.0)):
        fingers += [rod((x, 1.4, 0), (x * 1.12, top, 0), 1.15, 1.1), ball(1.1, (x * 1.12, top, 0))]
    fingers += [rod((-2.0, -0.6, 0), (-4.4, 1.6, 0), 1.4, 1.15), ball(1.15, (-4.4, 1.6, 0))]
    g.add("Fingers", fingers, GRASS)
    g.add("Cuff", [box((4.4, 1.5, 2.4), (0, -2.6, 0), round_=0.45)], GRASS_DARK)
    g.add("Coin", [rod((2.9, 6.0, -1.4), (2.9, 6.0, -0.7), 3.8)], GOLD)
    g.add("CoinMark", [rod((2.9, 6.0, -1.65), (2.9, 6.0, -1.4), 1.9)], GOLD_DARK)


def bigBag():
    """Un gros sac à dos plein de feuilles."""
    from blender_kit import Group, ball, box, rod

    g = Group("bigBag")
    g.add("Body", [box((7.2, 7.0, 4.0), (0, 0, 0), round_=1.7)], RED)
    g.add("Pocket", [box((5.0, 3.0, 1.2), (0, -1.5, -2.2), round_=0.55)], RED_DARK)
    g.add("Button", [ball(1.0, (0, -0.8, -2.9))], GOLD)
    g.add("Leaves", [ball(2.6, (-1.9, 3.9, 0)), ball(3.2, (0.2, 4.4, 0.2)), ball(2.4, (2.1, 3.8, -0.2))], GRASS)
    g.add("Rim", [box((7.6, 1.3, 4.4), (0, 2.9, 0), round_=0.5)], GOLD)
    g.add("Straps", [rod((-3.5, 1.8, 0), (-4.7, -0.6, 0), 1.0), rod((-4.7, -0.6, 0), (-3.4, -2.6, 0), 1.0),
                     rod((3.5, 1.8, 0), (4.7, -0.6, 0), 1.0), rod((4.7, -0.6, 0), (3.4, -2.6, 0), 1.0)], SOIL_DARK)


def fastComposters():
    """Le bac à compost bleu, une feuille dedans et un éclair."""
    from blender_kit import Group, ball, box, rod

    g = Group("fastComposters")
    g.add("Bin", [box((6.4, 6.0, 5.0), (0, 0, 0), round_=0.7)], BLUE)
    g.add("Rim", [box((7.2, 1.1, 5.8), (0, 3.2, 0), round_=0.4)], BLUE_DARK)
    g.add("Slats", [box((1.0, 4.0, 0.4), (x, -0.4, -2.6), round_=0.18) for x in (-1.8, 0, 1.8)], BLUE_DARK)
    g.add("Leaves", [ball(2.6, (-1.6, 4.2, 0)), ball(2.2, (0.2, 4.5, 0.3)), ball(1.8, (1.6, 4.0, 0))], GRASS)
    g.add("Bolt", [rod((4.6, 5.8, -2.8), (2.6, 2.2, -2.8), 1.5, 1.3, verts=6),
                   rod((2.6, 2.4, -2.8), (4.6, 2.4, -2.8), 1.2, 1.2, verts=6),
                   rod((4.4, 2.6, -2.8), (2.4, -1.4, -2.8), 1.4, 0.3, verts=6)], GOLD, smooth=False)


def fastPlacers():
    """Des blocs de terre qu'on pose, avec des traits de vitesse."""
    from blender_kit import Group, box, rod

    g = Group("fastPlacers")

    def block(x, y, name):
        g.add(name, [box((3.4, 2.6, 3.4), (x, y, 0), round_=0.3)], SOIL)
        g.add(name + "Top", [box((3.6, 0.9, 3.6), (x, y + 1.6, 0), round_=0.3)], GRASS)

    block(-0.6, 0, "One")
    block(3.4, 0, "Two")
    g.add("Moving", [box((3.4, 2.6, 3.4), (1.6, 5.2, 0), rot=(0, 0, -0.22), round_=0.3)], ORANGE)
    g.add("Speed", [rod((-4.2, 6.8, 0), (-1.4, 6.5, 0), 0.7), rod((-4.8, 5.2, 0), (-1.6, 5.0, 0), 0.7),
                    rod((-4.0, 3.6, 0), (-1.4, 3.5, 0), 0.7)], WHITE)


def main():
    from PIL import Image

    with tempfile.TemporaryDirectory() as out:
        done = subprocess.run(
            [make_index.BLENDER, "-b", "--python-exit-code", "1", "-P", os.path.abspath(__file__), "--", out],
            capture_output=True, text=True, errors="replace")
        if done.returncode != 0:
            print(done.stdout[-3000:], done.stderr[-3000:])
            sys.exit(1)
        cell, art = make_index.CELL, make_index.ART
        sheet = Image.new("RGBA", (len(SKILLS) * cell, cell), (0, 0, 0, 0))
        for index, key in enumerate(SKILLS):
            sheet.paste(make_index.sticker(out, key), (index * cell + (cell - art) // 2, (cell - art) // 2))
    folder = os.path.join(HERE, "skills")
    os.makedirs(folder, exist_ok=True)
    sheet.save(os.path.join(folder, "sheet.png"), optimize=True)
    back = Image.new("RGBA", sheet.size, (74, 62, 110, 255))
    seen = Image.alpha_composite(back, sheet).resize((sheet.width * 2, sheet.height * 2), Image.LANCZOS)
    seen.save(os.path.join(folder, "preview.png"), optimize=True)
    print(f"{len(SKILLS)} dessins dans {folder}")


if __name__ == "__main__":
    if "--" in sys.argv:
        import blender_kit

        for name in SKILLS:
            make_index.snapshot(sys.argv[sys.argv.index("--") + 1], name, globals()[name])
    else:
        main()
