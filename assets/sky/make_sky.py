"""Fabrique les images du ciel de nuit : les six faces du fond et l'étoile qui scintille.

Lancer depuis la racine du projet :  python -P assets/sky/make_sky.py
Il faut Pillow. Produit dans assets/sky :
- face_rt/lf/up/dn/ft/bk.png (1024 x 1024) : le fond, envoyé sur Roblox comme ciel (objet Sky) ;
- sparkle.png (256 x 256) : l'étoile à quatre branches qui scintille ;
- preview.png : aperçu des quatre faces du tour d'horizon.
Le tirage est fixe : relancer le script redonne les mêmes images.
"""

import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SIZE = 1024  # côté d'une face
LOW = 256  # côté des parties floues (dégradé, nuages, voie lactée), agrandies ensuite
PAD = 2

# Pour chaque face du ciel Roblox : vers où elle regarde, la droite et le haut de son image.
# (Vérifié dans Studio avec des images repères.)
FACES = {
    "rt": ((-1, 0, 0), (0, 0, -1), (0, 1, 0)),
    "lf": ((1, 0, 0), (0, 0, 1), (0, 1, 0)),
    "bk": ((0, 0, 1), (-1, 0, 0), (0, 1, 0)),
    "ft": ((0, 0, -1), (1, 0, 0), (0, 1, 0)),
    "up": ((0, 1, 0), (0, 0, -1), (1, 0, 0)),
    "dn": ((0, -1, 0), (0, 0, -1), (-1, 0, 0)),
}


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def unit(v):
    length = math.sqrt(dot(v, v))
    return (v[0] / length, v[1] / length, v[2] / length)


# La voie lactée suit un grand cercle penché, de normale MILKY.
MILKY = unit((0.35, 0.8, -0.48))


# --- Bruit en trois dimensions (sans couture entre les faces) --------------------------------

_random = random.Random(7)
_PERM = list(range(256))
_random.shuffle(_PERM)
_PERM += _PERM
_VALUES = [_random.random() for _ in range(256)]


def noise(x, y, z):
    xi, yi, zi = math.floor(x), math.floor(y), math.floor(z)
    xf, yf, zf = x - xi, y - yi, z - zi
    u, v, w = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf), zf * zf * (3 - 2 * zf)
    xi &= 255
    yi &= 255
    zi &= 255

    def at(i, j, k):
        return _VALUES[_PERM[_PERM[_PERM[xi + i] + yi + j] + zi + k]]

    a = at(0, 0, 0) + (at(1, 0, 0) - at(0, 0, 0)) * u
    b = at(0, 1, 0) + (at(1, 1, 0) - at(0, 1, 0)) * u
    c = at(0, 0, 1) + (at(1, 0, 1) - at(0, 0, 1)) * u
    d = at(0, 1, 1) + (at(1, 1, 1) - at(0, 1, 1)) * u
    low = a + (b - a) * v
    high = c + (d - c) * v
    return low + (high - low) * w


def fbm(d, scale, shift, octaves):
    total, weight, amount = 0.0, 0.0, 1.0
    x, y, z = d[0] * scale + shift, d[1] * scale + shift, d[2] * scale + shift
    for _ in range(octaves):
        total += noise(x, y, z) * amount
        weight += amount
        amount *= 0.55
        x, y, z = x * 2.03, y * 2.03, z * 2.03
    return total / weight


def smooth(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


# --- Le fond ---------------------------------------------------------------------------------

DEEP = (7, 11, 36)  # en haut et en bas
NIGHT = (17, 31, 78)  # vers l'horizon
CLOUD_BLUE = (34, 78, 160)
CLOUD_TEAL = (30, 128, 152)
MILK = (120, 150, 220)
MILK_CORE = (196, 206, 250)


def sky_color(d):
    color = mix(NIGHT, DEEP, smooth(0.05, 0.9, abs(d[1])))

    cloud = smooth(0.52, 0.76, fbm(d, 2.1, 11.0, 5))
    if cloud > 0:
        tone = mix(CLOUD_BLUE, CLOUD_TEAL, smooth(0.4, 0.65, fbm(d, 1.3, 47.0, 3)))
        color = mix(color, tone, cloud * 0.55)

    across = dot(d, MILKY)
    across += (fbm(d, 3.0, 83.0, 3) - 0.5) * 0.18  # le bord de la bande ondule
    band = math.exp(-((across / 0.2) ** 2))
    if band > 0.01:
        grain = 0.35 + 1.3 * smooth(0.3, 0.75, fbm(d, 7.0, 29.0, 5))
        color = mix(color, MILK, min(1.0, band * grain * 0.52))
        core = math.exp(-((across / 0.07) ** 2))
        color = mix(color, MILK_CORE, min(1.0, core * grain * 0.3))
        # Les traînées sombres au milieu de la voie lactée.
        lane = smooth(0.53, 0.68, fbm(d, 9.0, 131.0, 4)) * math.exp(-((across / 0.09) ** 2))
        color = mix(color, DEEP, lane * 0.7)
    return color


def soft_face(name):
    forward, right, up = FACES[name]
    side = LOW + 2 * PAD
    pixels = []
    for y in range(side):
        b = 1 - 2 * (y - PAD + 0.5) / LOW
        for x in range(side):
            a = 2 * (x - PAD + 0.5) / LOW - 1
            d = unit(tuple(forward[i] + right[i] * a + up[i] * b for i in range(3)))
            r, g, bl = sky_color(d)
            pixels.append((int(r + 0.5), int(g + 0.5), int(bl + 0.5)))
    image = Image.new("RGB", (side, side))
    image.putdata(pixels)
    scale = SIZE // LOW
    big = image.resize((side * scale, side * scale), Image.BICUBIC)
    return big.crop((PAD * scale, PAD * scale, PAD * scale + SIZE, PAD * scale + SIZE))


# --- Les étoiles fixes ------------------------------------------------------------------------

STAR_TINTS = [(255, 255, 255), (200, 220, 255), (255, 236, 200), (180, 240, 255)]


def on_face(d):
    """La face qui voit la direction d, et le pixel où elle la voit."""
    name = max(FACES, key=lambda key: dot(d, FACES[key][0]))
    forward, right, up = FACES[name]
    depth = dot(d, forward)
    a, b = dot(d, right) / depth, dot(d, up) / depth
    return name, (a + 1) / 2 * SIZE, (1 - b) / 2 * SIZE


def random_direction(rng):
    z = rng.uniform(-1, 1)
    angle = rng.uniform(0, 2 * math.pi)
    flat = math.sqrt(1 - z * z)
    return (flat * math.cos(angle), z, flat * math.sin(angle))


def scatter_stars():
    rng = random.Random(21)
    stars = {name: [] for name in FACES}

    def add(d, radius, strength):
        name, x, y = on_face(d)
        stars[name].append((x, y, radius, strength, rng.choice(STAR_TINTS)))

    for _ in range(2600):  # la poussière d'étoiles, partout
        add(random_direction(rng), rng.uniform(0.6, 1.2), rng.uniform(0.25, 0.8))
    placed = 0
    while placed < 3200:  # bien plus serrée dans la voie lactée
        d = random_direction(rng)
        if rng.random() < math.exp(-((dot(d, MILKY) / 0.16) ** 2)):
            add(d, rng.uniform(0.5, 1.1), rng.uniform(0.25, 0.75))
            placed += 1
    for _ in range(260):  # les étoiles bien visibles
        add(random_direction(rng), rng.uniform(1.5, 2.6), rng.uniform(0.8, 1.0))
    return stars


def draw_stars(image, stars):
    scale = 2  # dessin en double taille puis réduit, pour des points doux
    layer = Image.new("RGB", (SIZE * scale, SIZE * scale), (0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for x, y, radius, strength, tint in stars:
        color = tuple(int(c * strength) for c in tint)
        r = radius * scale
        draw.ellipse((x * scale - r, y * scale - r, x * scale + r, y * scale + r), fill=color)
    layer = layer.resize((SIZE, SIZE), Image.LANCZOS)
    glow = layer.filter(ImageFilter.GaussianBlur(3))
    return ImageChops.screen(ImageChops.screen(image, glow), layer)


def dither(image, seed):
    """Un grain très léger, pour que le dégradé sombre ne fasse pas de bandes."""
    rng = random.Random(seed)
    grain = Image.frombytes("L", image.size, rng.randbytes(image.size[0] * image.size[1]))
    grain = grain.point(lambda v: v * 4 // 256)  # 0 à 3
    return ImageChops.add(image, Image.merge("RGB", (grain, grain, grain)), 1.0, -1)


# --- L'étoile qui scintille -------------------------------------------------------------------

CELL = 256
OVER = 4  # dessin quatre fois plus grand puis réduit


def points(list_):
    return [(x * OVER, y * OVER) for x, y in list_]


def sparkle():
    side = CELL * OVER
    halo = Image.new("L", (side, side), 0)
    ImageDraw.Draw(halo).ellipse(((128 - 44) * OVER, (128 - 44) * OVER, (128 + 44) * OVER, (128 + 44) * OVER), fill=190)
    image = Image.new("RGBA", (side, side), (200, 225, 255, 0))
    image.putalpha(halo.filter(ImageFilter.GaussianBlur(13 * OVER)))
    draw = ImageDraw.Draw(image)
    long, short = 118, 13
    draw.polygon(
        points([(128, 128 - long), (128 + short, 128 - short), (128 + long, 128), (128 + short, 128 + short),
                (128, 128 + long), (128 - short, 128 + short), (128 - long, 128), (128 - short, 128 - short)]),
        fill=(255, 255, 255, 255),
    )
    draw.ellipse(((128 - 22) * OVER, (128 - 22) * OVER, (128 + 22) * OVER, (128 + 22) * OVER), fill=(255, 255, 255, 255))
    # Réduction en couleurs prémultipliées, pour ne pas avoir de liseré sombre.
    return image.convert("RGBa").resize((CELL, CELL), Image.LANCZOS).convert("RGBA")


def main():
    stars = scatter_stars()
    faces = {}
    for number, name in enumerate(FACES):
        face = dither(soft_face(name), number)
        faces[name] = draw_stars(face, stars[name])
        faces[name].save(os.path.join(HERE, f"face_{name}.png"), optimize=True)
        print("face", name)
    sparkle().save(os.path.join(HERE, "sparkle.png"), optimize=True)

    preview = Image.new("RGB", (1600, 400))
    for index, name in enumerate(["ft", "lf", "bk", "rt"]):
        preview.paste(faces[name].resize((400, 400), Image.LANCZOS), (index * 400, 0))
    preview.save(os.path.join(HERE, "preview.png"))


if __name__ == "__main__":
    main()
