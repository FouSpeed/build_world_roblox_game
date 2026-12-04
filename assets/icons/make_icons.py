"""Fabrique les icônes de l'interface (PNG 128 x 128, blanches avec une légère ombre).

Les icônes viennent de la police Material Icons Round de Google (licence Apache 2.0, voir
material/LICENSE) ; la pièce, le cube, la comète et la spirale sont dessinés ici. Blanches, elles prennent la
couleur voulue dans le jeu (ImageColor3) ; les gris deviennent des ombres de cette couleur.

Lancer depuis la racine du projet :  python -P assets/icons/make_icons.py
Il faut Pillow (python -m pip install --user pillow).
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
FONT = HERE / "material" / "MaterialIconsRound-Regular.otf"
CODEPOINTS = HERE / "material" / "MaterialIconsRound-Regular.codepoints"
OUT = HERE / "png"

SIZE = 128  # l'image finale
BOX = 100  # la place de l'icône, au milieu
BIG = 4  # on dessine 4 fois plus grand, puis on réduit (bords lisses)

# Nom du fichier -> nom de l'icône dans la police.
GLYPHS = {
    "store": "shopping_cart",
    "auto_locked": "lock",
    "auto": "smart_toy",
    "daily": "card_giftcard",
    "book": "menu_book",
    "stats": "bar_chart",
    "machines": "factory",
    "trees": "park",
    "animals": "pets",
    "skills": "star",
    "rebirth": "rocket_launch",
    "reborn": "autorenew",
    "settings": "settings",
    "leaves": "eco",
    "stardust": "auto_awesome",
    # La barre des bonus, en bas de l'écran.
    "friends": "group",
    "boost": "bolt",
    "goldRain": "water_drop",
    "pickup": "back_hand",
    "offline": "bedtime",
    "bigCreatures": "zoom_out_map",
    # Le Sommaire : sa pastille et les schémas de ses pages.
    "guide": "format_list_numbered",
    "seed": "spa",
    "composter": "recycling",
    "planet": "public",
    "egg": "egg",
    "creature": "emoji_nature",
    "relic": "diamond",
    "pedestal": "account_balance",
    "trophy": "emoji_events",
    "favorite": "thumb_up",
}


def codepoints() -> dict[str, str]:
    table = {}
    for line in CODEPOINTS.read_text(encoding="ascii").splitlines():
        name, code = line.split()
        table[name] = chr(int(code, 16))
    return table


def glyph(char: str) -> Image.Image:
    """L'icône en niveaux de gris (blanc = plein), sans marge."""
    font = ImageFont.truetype(str(FONT), BOX * BIG)
    canvas = Image.new("L", (BOX * BIG * 2, BOX * BIG * 2), 0)
    ImageDraw.Draw(canvas).text((BOX * BIG // 2, BOX * BIG // 2), char, font=font, fill=255)
    return canvas.crop(canvas.getbbox())


def coin(star: Image.Image) -> Image.Image:
    """Une pièce : un disque, un anneau plus sombre et une étoile au milieu."""
    side = BOX * BIG
    image = Image.new("L", (side, side), 0)
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 0, side - 1, side - 1), fill=255)
    ring = side * 0.11
    draw.ellipse((ring, ring, side - 1 - ring, side - 1 - ring), outline=190, width=int(side * 0.05))
    star = star.resize((int(side * 0.5), int(side * 0.5 * star.height / star.width)), Image.LANCZOS)
    shade = Image.new("L", star.size, 190)
    image.paste(shade, ((side - star.width) // 2, (side - star.height) // 2), star)
    return image


def cube() -> Image.Image:
    """Un cube vu de trois quarts : le dessus clair, les côtés plus sombres."""
    side = BOX * BIG
    image = Image.new("L", (side, side), 0)
    draw = ImageDraw.Draw(image)
    mid, top, quarter = side / 2, 0, side / 4
    center = (mid, side / 2)
    left, right = side * 0.06, side * 0.94
    bottom = side - 1
    draw.polygon([(mid, top), (right, quarter), center, (left, quarter)], fill=255)  # dessus
    draw.polygon([(left, quarter), center, (mid, bottom), (left, bottom - quarter)], fill=205)  # gauche
    draw.polygon([center, (right, quarter), (right, bottom - quarter), (mid, bottom)], fill=150)  # droite
    return image


def comet() -> Image.Image:
    """Une comète : une boule en bas à gauche et trois traînées qui montent vers la droite."""
    side = BOX * BIG
    image = Image.new("L", (side, side), 0)
    draw = ImageDraw.Draw(image)

    def trail(start: tuple[float, float], end: tuple[float, float], width: float) -> None:
        a, b = (start[0] * side, start[1] * side), (end[0] * side, end[1] * side)
        half = width * side / 2
        draw.line((a, b), fill=255, width=int(width * side))
        for x, y in (a, b):
            draw.ellipse((x - half, y - half, x + half, y + half), fill=255)

    draw.ellipse((0, side * 0.42, side * 0.58, side - 1), fill=255)
    trail((0.28, 0.54), (0.92, 0.07), 0.11)
    trail((0.40, 0.70), (0.93, 0.35), 0.09)
    trail((0.13, 0.46), (0.52, 0.08), 0.09)
    return image


def spiral() -> Image.Image:
    """Le bouton Voyage : un portail, une spirale de deux tours."""
    side = BOX * BIG
    image = Image.new("L", (side, side), 0)
    draw = ImageDraw.Draw(image)
    middle = side / 2
    for i in range(801):
        t = i / 800
        angle = t * math.pi * 4.1
        reach = side * (0.02 + 0.41 * t)
        half = side * (0.065 - 0.02 * t)  # le trait s'affine vers le bout
        x, y = middle + math.cos(angle) * reach, middle + math.sin(angle) * reach
        draw.ellipse((x - half, y - half, x + half, y + half), fill=255)
    return image.crop(image.getbbox())


def finish(shape: Image.Image, name: str, shaded: bool = False) -> None:
    """Réduit l'icône dans sa place, la centre, ajoute l'ombre et l'enregistre.

    `shaded` : les gris de `shape` sont des teintes (pièce, cube) et non des bords adoucis.
    """
    scale = BOX * BIG / max(shape.width, shape.height)
    shape = shape.resize((max(1, round(shape.width * scale)), max(1, round(shape.height * scale))), Image.LANCZOS)
    side = SIZE * BIG
    placed = Image.new("L", (side, side), 0)
    placed.paste(shape, ((side - shape.width) // 2, (side - shape.height) // 2))
    if shaded:
        tone = placed
        mask = placed.point(lambda value: 255 if value > 0 else 0)
    else:
        tone = Image.new("L", (side, side), 255)
        mask = placed

    # L'ombre : la forme, un peu plus bas, floue et à demi transparente.
    shadow = Image.new("L", (side, side), 0)
    shadow.paste(mask, (0, int(3.5 * BIG)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(3 * BIG)).point(lambda value: int(value * 0.5))
    picture = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    picture.putalpha(shadow)

    face = Image.merge("RGBA", (tone, tone, tone, mask))
    picture = Image.alpha_composite(picture, face)
    picture = picture.resize((SIZE, SIZE), Image.LANCZOS)
    picture.save(OUT / f"{name}.png", optimize=True)


def main() -> None:
    OUT.mkdir(exist_ok=True)
    table = codepoints()
    for name, icon in GLYPHS.items():
        finish(glyph(table[icon]), name)
    finish(coin(glyph(table["star"])), "coins", shaded=True)
    finish(cube(), "blocks", shaded=True)
    finish(comet(), "comet")
    finish(spiral(), "travel")
    print(f"{len(GLYPHS) + 4} icônes dans {OUT}")


if __name__ == "__main__":
    main()
