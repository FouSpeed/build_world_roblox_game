"""Fabrique les images des 10 badges pour create.roblox.com (PNG 512 x 512).

Même famille que les images des pass (make_pass_images.py) : un disque de couleur, l'icône en
blanc, parfois une étiquette ; en plus, un double anneau de médaille. Roblox rogne l'image en
rond. Le badge arc-en-ciel a un fond aux couleurs de l'arc-en-ciel.

Lancer depuis la racine du projet :  python -P assets/icons/make_badge_images.py
Il faut Pillow (python -m pip install --user pillow).
"""

import colorsys
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import make_icons  # noqa: E402
import make_pass_images as passes  # noqa: E402

OUT = HERE / "badge"
SIZE = passes.SIZE
BIG = passes.BIG

# Nom du fichier (ligne de BadgeConfig) -> icône, couleur (ou "rainbow"), étiquette.
BADGES = {
    "welcome": ("waving_hand", (255, 175, 70), None),
    "takeoff": ("rocket_launch", (90, 150, 255), None),
    "golden": ("star", (255, 200, 40), None),
    "page": ("bookmark", (110, 190, 120), "1"),
    "gifts": ("card_giftcard", (240, 100, 120), "7"),
    "nexus": ("public", (70, 80, 170), "11"),
    "reborn": ("autorenew", (170, 90, 230), None),
    "giant": ("pets", (60, 180, 110), "×2"),
    "rainbow": ("looks", "rainbow", None),
    "book": ("auto_stories", (200, 140, 60), "100 %"),
}


def rainbow_background() -> Image.Image:
    """Les couleurs de l'arc-en-ciel tout autour du centre, éclaircies en haut à gauche."""
    side = SIZE * BIG
    small = 96
    grad = Image.new("RGB", (small, small))
    cx = cy = small / 2
    lx, ly = small * 0.38, small * 0.32
    for y in range(small):
        for x in range(small):
            hue = (math.atan2(y - cy, x - cx) / (2 * math.pi)) % 1.0
            r, g, b = colorsys.hsv_to_rgb(hue, 0.55, 1.0)
            color = (round(r * 255), round(g * 255), round(b * 255))
            d = min(1.0, ((x - lx) ** 2 + (y - ly) ** 2) ** 0.5 / (small * 0.85))
            light = passes.mix(color, (255, 255, 255), 0.3)
            dark = passes.mix(color, (0, 0, 0), 0.3)
            grad.putpixel((x, y), passes.mix(light, dark, d))
    picture = grad.resize((side, side), Image.BICUBIC).convert("RGBA")
    inset = side * 0.045
    ImageDraw.Draw(picture).ellipse(
        (inset, inset, side - inset, side - inset), outline=(255, 255, 255, 255), width=int(side * 0.018)
    )
    return picture


def medal_ring(picture: Image.Image, color) -> None:
    """Un second anneau, plus fin, juste à l'intérieur du premier : l'air d'une médaille."""
    side = picture.width
    tone = (255, 255, 255) if color == "rainbow" else passes.mix(color, (255, 255, 255), 0.55)
    inset = side * 0.085
    ImageDraw.Draw(picture).ellipse(
        (inset, inset, side - inset, side - inset), outline=tone + (200,), width=int(side * 0.008)
    )


def main() -> None:
    OUT.mkdir(exist_ok=True)
    table = make_icons.codepoints()
    for name, (icon, color, label) in BADGES.items():
        picture = rainbow_background() if color == "rainbow" else passes.background(color)
        medal_ring(picture, color)
        shape = make_icons.glyph(table[icon])
        label_color = (150, 80, 200) if color == "rainbow" else color
        if label:
            passes.place_icon(picture, shape, center_y=0.43, box=0.42, shaded=False)
            passes.place_label(picture, label, label_color)
        else:
            passes.place_icon(picture, shape, center_y=0.5, box=0.5, shaded=False)
        picture.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / f"{name}.png", optimize=True)
    print(f"{len(BADGES)} images de badges dans {OUT}")


if __name__ == "__main__":
    main()
