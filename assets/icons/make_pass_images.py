"""Fabrique les images des 8 pass et des 3 produits pour create.roblox.com (PNG 512 x 512).

Roblox affiche ces images rognées en rond : tout tient dans le cercle. Chaque image : un disque
de la couleur du pass (celle de la barre des bonus), l'icône du jeu en blanc, et parfois une
étiquette (x2, +2...). Les icônes viennent de make_icons.py (police Material Icons Round).

Lancer depuis la racine du projet :  python -P assets/icons/make_pass_images.py
Il faut Pillow (python -m pip install --user pillow). L'étiquette utilise Arial Black de Windows.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import make_icons  # noqa: E402  (glyph, coin, codepoints)

OUT = HERE / "pass"
SIZE = 512
BIG = 2  # on dessine 2 fois plus grand, puis on réduit (bords lisses)
LABEL_FONT = Path("C:/Windows/Fonts/ariblk.ttf")

# Nom du fichier (ligne de StoreConfig) -> icône, couleur, étiquette.
PASSES = {
    "coins": ("coin", (255, 205, 50), "×2"),
    "animals": ("pets", (200, 140, 250), "+2"),
    "bigCreatures": ("zoom_out_map", (120, 215, 130), "XL"),
    "pickup": ("back_hand", (255, 160, 60), None),
    "offline": ("bedtime", (150, 190, 255), "12 h"),
    "seedMax": ("spa", (60, 200, 190), "MAX"),
    "autoEggs": ("egg", (250, 130, 180), "AUTO"),
    "auto": ("smart_toy", (90, 210, 150), "AUTO"),
    # Les 3 produits développeur, dans le même dossier (déjà autorisé pour les envois de Studio).
    "boost": ("bolt", (255, 100, 80), "×2"),
    "goldRain": ("water_drop", (255, 190, 40), "3 min"),
    "voidSeed": ("spa", (120, 80, 200), "?"),
}


def mix(color, other, amount):
    return tuple(round(a + (b - a) * amount) for a, b in zip(color, other))


def background(color) -> Image.Image:
    """Un disque éclairé en haut à gauche, plus sombre sur les bords, avec un anneau clair."""
    side = SIZE * BIG
    light = mix(color, (255, 255, 255), 0.35)
    dark = mix(color, (0, 0, 0), 0.35)
    # Dégradé radial : un petit dessin de 64 pixels agrandi suffit (il est très doux).
    small = 64
    grad = Image.new("RGB", (small, small))
    cx, cy = small * 0.38, small * 0.32
    for y in range(small):
        for x in range(small):
            d = min(1.0, ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 / (small * 0.85))
            grad.putpixel((x, y), mix(light, dark, d))
    picture = grad.resize((side, side), Image.BICUBIC).convert("RGBA")
    ring = ImageDraw.Draw(picture)
    inset = side * 0.045
    ring.ellipse((inset, inset, side - inset, side - inset), outline=light + (255,), width=int(side * 0.018))
    return picture


def place_icon(picture: Image.Image, shape: Image.Image, center_y: float, box: float, shaded: bool) -> None:
    """Colle l'icône blanche (avec son ombre) centrée sur `center_y`, dans un carré `box`."""
    side = picture.width
    scale = side * box / max(shape.width, shape.height)
    shape = shape.resize((max(1, round(shape.width * scale)), max(1, round(shape.height * scale))), Image.LANCZOS)
    x = (side - shape.width) // 2
    y = round(side * center_y - shape.height / 2)
    mask = shape.point(lambda v: 255 if v > 0 else 0) if shaded else shape
    tone = shape if shaded else Image.new("L", shape.size, 255)

    shadow = Image.new("L", (side, side), 0)
    shadow.paste(mask, (x, y + int(side * 0.02)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(side * 0.018)).point(lambda v: int(v * 0.45))
    picture.alpha_composite(Image.merge("RGBA", (Image.new("L", (side, side), 0),) * 3 + (shadow,)))

    face = Image.merge("RGBA", (tone, tone, tone, mask))
    picture.alpha_composite(face, (x, y))


def place_label(picture: Image.Image, text: str, color) -> None:
    """Une pastille blanche en bas, avec le texte de la couleur du pass, assombrie."""
    side = picture.width
    font = ImageFont.truetype(str(LABEL_FONT), int(side * 0.12))
    draw = ImageDraw.Draw(picture)
    left, top, right, bottom = draw.textbbox((0, 0), text, font=font)
    width, height = right - left, bottom - top
    pad_x, pad_y = side * 0.055, side * 0.03
    cy = side * 0.775
    box = (
        (side - width) / 2 - pad_x,
        cy - height / 2 - pad_y,
        (side + width) / 2 + pad_x,
        cy + height / 2 + pad_y,
    )
    shadow = Image.new("L", (side, side), 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        (box[0], box[1] + side * 0.012, box[2], box[3] + side * 0.012), radius=side, fill=255
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(side * 0.012)).point(lambda v: int(v * 0.4))
    picture.alpha_composite(Image.merge("RGBA", (Image.new("L", (side, side), 0),) * 3 + (shadow,)))
    draw = ImageDraw.Draw(picture)
    draw.rounded_rectangle(box, radius=side, fill=(255, 255, 255, 255))
    draw.text(((side - width) / 2 - left, cy - height / 2 - top), text, font=font, fill=mix(color, (0, 0, 0), 0.45))


def main() -> None:
    OUT.mkdir(exist_ok=True)
    table = make_icons.codepoints()
    for name, (icon, color, label) in PASSES.items():
        picture = background(color)
        if icon == "coin":
            shape, shaded = make_icons.coin(make_icons.glyph(table["star"])), True
        else:
            shape, shaded = make_icons.glyph(table[icon]), False
        if label:
            place_icon(picture, shape, center_y=0.43, box=0.44, shaded=shaded)
            place_label(picture, label, color)
        else:
            place_icon(picture, shape, center_y=0.5, box=0.52, shaded=shaded)
        picture.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / f"{name}.png", optimize=True)
    print(f"{len(PASSES)} images de pass dans {OUT}")


if __name__ == "__main__":
    main()
