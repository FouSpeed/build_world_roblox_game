"""Fabrique les trois dessins du voyage (île, observatoire, planète), en autocollants.

Même rendu que l'Index (make_index.py) : de petits modèles faits ici, aux couleurs du jeu,
contour foncé et ombre à deux tons.

Lancer depuis la racine du projet :  python -P assets/icons/make_travel.py
Il faut Pillow et Blender. Produit assets/icons/travel/sheet.png (envoyée sur Roblox : trois
cases de 128, dans l'ordre île, observatoire, planète) et preview.png.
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

PLACES = ["island", "observatory", "planet"]


def c(r, g, b):
    return (r / 255, g / 255, b / 255)


GRASS, GRASS_DARK = c(96, 196, 80), c(66, 160, 66)
ROCK, ROCK_DARK = c(150, 108, 78), c(116, 82, 64)
TRUNK = c(133, 88, 52)
SEA, GOLD, WHITE = c(66, 150, 240), c(255, 200, 60), c(244, 244, 250)
PURPLE, NIGHT = c(128, 86, 205), c(62, 66, 130)


def island():
    """L'île qui flotte : herbe, roche en pointe, un arbre et un œuf."""
    from blender_kit import Group, ball, disc, rod

    g = Group("island")
    g.add("Rock", [rod((0, 0, 0), (0.3, -4.6, 0), 8.6, 0.9, verts=9)], ROCK, smooth=False)
    g.add("RockDark", [rod((-2.4, -0.4, -1), (-2.6, -3.0, -1), 2.4, 0.3, verts=6),
                       rod((2.2, -0.4, -1.4), (2.5, -2.6, -1.4), 2.0, 0.3, verts=6)], ROCK_DARK, smooth=False)
    g.add("Grass", [disc(9.6, -0.2, 1.1, round_=0.4)], GRASS)
    g.add("Trunk", [rod((-1.8, 0.8, 0.6), (-1.8, 3.4, 0.6), 1.1, 0.8)], TRUNK)
    g.add("Leaves", [ball(3.8, (-1.8, 4.6, 0.6)), ball(2.6, (-0.4, 3.9, 0.2)),
                     ball(2.6, (-3.1, 3.9, 0.2))], GRASS_DARK)
    g.add("Egg", [ball(2.0, (2.2, 2.1, -0.8), scl=(1, 1.35, 1))], c(255, 232, 150))
    g.add("Spots", [ball(0.6, (1.9, 2.6, -1.75)), ball(0.45, (2.7, 1.8, -1.65))], c(240, 120, 90))


def observatory():
    """La coupole et sa lunette, sous une étoile."""
    from blender_kit import Group, ball, box, cut_below, disc, rod

    g = Group("observatory")
    g.add("Base", [disc(7.4, 0, 3.0, round_=0.2)], WHITE)
    g.add("Band", [disc(8.0, 3.0, 0.7, round_=0.2)], GOLD)
    g.add("Dome", [cut_below(ball(7.0, (0, 3.7, 0), seg=24, rings=12), 3.7)], PURPLE)
    g.add("Door", [box((1.8, 2.2, 0.5), (0, 1.1, -3.6), round_=0.25)], NIGHT)
    g.add("Tube", [rod((0.4, 5.6, -0.6), (5.0, 9.0, 0.6), 1.6, 2.2)], WHITE)
    g.add("Lens", [rod((5.0, 9.0, 0.6), (5.6, 9.45, 0.75), 2.7)], GOLD)
    g.add("Star", [box((1.3, 1.3, 0.4), (-3.6, 8.4, -0.5), rot=(0, 0, math.pi / 4)),
                   box((1.3, 1.3, 0.4), (-3.6, 8.4, -0.5))], GOLD)


def planet():
    """Une petite planète : mers, terres et un arbre planté dessus."""
    from blender_kit import Group, ball, rod

    g = Group("planet")
    g.add("Sea", [ball(8.0, (0, 0, 0), seg=28, rings=16)], SEA)

    # Des terres : des boules aplaties qui dépassent à peine de la mer.
    def land(x, y, z, size):
        length = math.sqrt(x * x + y * y + z * z)
        reach = 4.0 - size * 0.32
        return ball(size, (x / length * reach, y / length * reach, z / length * reach), seg=12, rings=8)

    g.add("Land", [land(-0.5, 0.8, -0.6, 3.6), land(0.3, 0.5, -1, 2.6), land(0.9, -0.5, -0.6, 3.0),
                   land(-0.9, -0.4, -0.5, 2.4), land(0.1, 1, 0.1, 3.0)], GRASS)
    g.add("Trunk", [rod((0, 3.8, 0), (0, 5.6, 0), 0.8, 0.6)], TRUNK)
    g.add("Leaves", [ball(2.4, (0, 6.3, 0)), ball(1.7, (0.9, 5.7, 0)), ball(1.7, (-0.9, 5.7, 0))], GRASS_DARK)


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
        sheet = Image.new("RGBA", (len(PLACES) * cell, cell), (0, 0, 0, 0))
        for index, key in enumerate(PLACES):
            sheet.paste(make_index.sticker(out, key), (index * cell + (cell - art) // 2, (cell - art) // 2))
    folder = os.path.join(HERE, "travel")
    os.makedirs(folder, exist_ok=True)
    sheet.save(os.path.join(folder, "sheet.png"), optimize=True)
    back = Image.new("RGBA", sheet.size, (74, 62, 110, 255))
    seen = Image.alpha_composite(back, sheet).resize((sheet.width * 2, sheet.height * 2), Image.LANCZOS)
    seen.save(os.path.join(folder, "preview.png"), optimize=True)
    print(f"{len(PLACES)} dessins dans {folder}")


if __name__ == "__main__":
    if "--" in sys.argv:
        import blender_kit

        for name in PLACES:
            make_index.snapshot(sys.argv[sys.argv.index("--") + 1], name, globals()[name])
    else:
        main()
