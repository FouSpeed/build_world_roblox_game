"""Les textes de la vidéo (même style que les miniatures) : une image transparente par légende,
plus l'image de fin (icône, nom du jeu, « Joue maintenant »), en anglais et en français.

Lancer depuis la racine du projet :  python -P assets/video/make_titles.py
Produit : assets/video/titles/<langue>/<nom>.png (1920 x 1080). Les légendes sont dans montage.json.
"""

import json
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "thumbnails"))
import make_thumbnails as mt  # noqa: E402

OUT = HERE / "titles"
COLORS = {"yellow": mt.YELLOW, "white": mt.WHITE, "gold": mt.GOLD, "cyan": mt.CYAN, "pink": mt.PINK, "rainbow": mt.RAINBOW}
END = {"en": ("BUILD A PLANET", "PLAY NOW!"), "fr": ("BUILD A PLANET", "JOUE MAINTENANT !")}


def caption(text, color):
    img = Image.new("RGBA", (mt.W, mt.H), (0, 0, 0, 0))
    mt.title(img, text, (mt.W / 2, mt.H - 170), 120, COLORS[color], max_w=1500, angle=-2)
    return img


def end_card(lang):
    img = mt.base((95, 175, 255), (25, 30, 115), 9, [(255, 140, 220), (120, 220, 255), (160, 120, 255)])
    mt.rays(img, (960, 430), (255, 255, 255), count=22, alpha=55, rainbow=True)
    mt.halo(img, (960, 430), 330, (255, 240, 200), 140)
    icon = Image.open(mt.OUT / "icons" / "icon_planet.png").convert("RGBA").resize((470, 470), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    from PIL import ImageDraw
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *icon.size), radius=90, fill=255)
    img.paste(icon, (960 - 235, 190), mask)
    name, play = END[lang]
    mt.title(img, name, (960, 790), 150, mt.YELLOW, max_w=1600, angle=-2)
    mt.title(img, play, (960, 960), 100, mt.WHITE, max_w=1400, angle=-2)
    return mt.finish(img)


def main():
    plan = json.loads((HERE / "montage.json").read_text(encoding="utf-8"))
    for lang in ("en", "fr"):
        (OUT / lang).mkdir(parents=True, exist_ok=True)
        for k, shot in enumerate(plan["shots"]):
            if shot.get("caption"):
                caption(shot["caption"][lang], shot.get("color", "yellow")).save(OUT / lang / f"cap_{k}.png")
        end_card(lang).save(OUT / lang / "end.png")
    print("textes écrits dans", OUT)


main()
