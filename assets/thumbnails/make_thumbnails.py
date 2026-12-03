"""Assemble les miniatures (1920 x 1080) et les icônes (512 x 512) du jeu pour create.roblox.com.

Chaque image : un fond spatial (dégradé, nébuleuses, étoiles, rayons), la scène 3D rendue par
make_scenes.py (dans renders/), une lueur sur ce qui brille, puis un gros titre en anglais ou en
français (Roblox accepte des images différentes selon la langue du joueur).

Lancer depuis la racine du projet, après make_scenes.py :  python -P assets/thumbnails/make_thumbnails.py
Produit : out/en/*.jpg, out/fr/*.jpg (miniatures) et out/icons/*.png. Il faut Pillow.
"""

import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
RENDERS = HERE / "renders"
OUT = HERE / "out"
FONT = "C:/Windows/Fonts/ariblk.ttf"
W, H = 1920, 1080

YELLOW = ((255, 245, 120), (255, 170, 20))
WHITE = ((255, 255, 255), (200, 225, 255))
GOLD = ((255, 240, 150), (255, 150, 0))
CYAN = ((200, 255, 255), (40, 200, 255))
PINK = ((255, 220, 250), (255, 80, 200))
GRAY = ((235, 235, 240), (150, 155, 170))
RAINBOW = "rainbow"


# ---------------------------------------------------------------- fond

def radial(size, inner, outer, center=None, power=1.2):
    w, h = size
    cx, cy = center or (w / 2, h / 2)
    small = Image.new("RGB", (w // 8, h // 8))
    px = small.load()
    rmax = math.hypot(max(cx, w - cx), max(cy, h - cy))
    for y in range(small.height):
        for x in range(small.width):
            t = min(1.0, math.hypot(x * 8 - cx, y * 8 - cy) / rmax) ** power
            px[x, y] = tuple(int(inner[k] + (outer[k] - inner[k]) * t) for k in range(3))
    return small.resize(size, Image.BILINEAR).filter(ImageFilter.GaussianBlur(6))


def nebula(img, rng, colors, count=6):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(count):
        c = rng.choice(colors)
        x, y = rng.uniform(0, img.width), rng.uniform(0, img.height)
        r = rng.uniform(0.15, 0.32) * img.width
        d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=(*c, 70))
    layer = layer.filter(ImageFilter.GaussianBlur(img.width * 0.06))
    img.alpha_composite(layer)


def stars(img, rng, count=260):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    s = img.width / W
    for _ in range(count):
        x, y = rng.uniform(0, img.width), rng.uniform(0, img.height)
        r = rng.choice((1, 1, 1.5, 2, 2.5)) * s * 1.4
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, rng.randint(90, 255)))
    for _ in range(14):
        sparkle(d, rng.uniform(0, img.width), rng.uniform(0, img.height), rng.uniform(10, 24) * s)
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(0.6)))


def sparkle(d, x, y, r, color=(255, 255, 255, 230)):
    t = r * 0.18
    d.polygon([(x, y - r), (x + t, y - t), (x + r, y), (x + t, y + t), (x, y + r), (x - t, y + t), (x - r, y), (x - t, y - t)],
              fill=color)


def rays(img, center, color, count=18, alpha=70, rainbow=False):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    R = img.width * 1.5
    for k in range(count):
        a0 = k / count * 2 * math.pi
        a1 = a0 + math.pi / count * 0.9
        c = color
        if rainbow:
            import colorsys
            c = tuple(int(v * 255) for v in colorsys.hsv_to_rgb(k / count, 0.6, 1))
        d.polygon([(cx, cy), (cx + R * math.cos(a0), cy + R * math.sin(a0)), (cx + R * math.cos(a1), cy + R * math.sin(a1))],
                  fill=(*c, alpha))
    mask = radial(img.size, (255, 255, 255), (0, 0, 0), center, power=0.8).convert("L")
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(3)))


def halo(img, center, radius, color, alpha=160):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = center
    d.ellipse((x - radius, y - radius, x + radius, y + radius), fill=(*color, alpha))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(radius * 0.45)))


# ---------------------------------------------------------------- la scène 3D

def scene(img, name, box=None, glow=0.9):
    """Colle le rendu (avec un liseré clair autour et une lueur sur ce qui brille)."""
    r = Image.open(RENDERS / f"{name}.png").convert("RGBA")
    if box:
        r = r.resize((box[2], box[3]), Image.LANCZOS)
        x, y = box[0], box[1]
    else:
        r = r.resize(img.size, Image.LANCZOS)
        x, y = 0, 0
    a = r.getchannel("A")
    rim = Image.new("RGBA", r.size, (255, 255, 255, 0))
    rim.putalpha(a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(10)).point(lambda v: v * 0.45))
    img.alpha_composite(rim, (x, y))
    img.alpha_composite(r, (x, y))
    lum = r.convert("L").point(lambda v: 255 if v > 205 else 0)
    lum = ImageChops.multiply(lum, a)
    bloom = Image.new("RGBA", r.size, (0, 0, 0, 0))
    bloom.paste(r, (0, 0), lum)
    bloom = bloom.filter(ImageFilter.GaussianBlur(img.width * 0.012))
    bloom.putalpha(bloom.getchannel("A").point(lambda v: min(255, v * glow * 1.6)))
    img.alpha_composite(bloom, (x, y))


# ---------------------------------------------------------------- texte

def fit(text, size, max_w):
    while True:
        font = ImageFont.truetype(FONT, size)
        if font.getbbox(text)[2] <= max_w or size < 30:
            return font
        size -= 4


def gradient(size, top, bottom):
    w, h = size
    g = Image.new("RGBA", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), (*[int(top[k] + (bottom[k] - top[k]) * t) for k in range(3)], 255))
    return g.resize((w, h))


def rainbow_fill(size):
    import colorsys
    w, h = size
    g = Image.new("RGBA", (w, 1))
    for x in range(w):
        g.putpixel((x, 0), (*[int(v * 255) for v in colorsys.hsv_to_rgb(x / w * 0.85, 0.55, 1)], 255))
    return g.resize((w, h))


def title(img, text, center, size, colors=YELLOW, max_w=None, angle=-4, anchor="mm"):
    """Un gros titre : dégradé, contour noir épais, ombre portée, un peu penché."""
    font = fit(text, size, max_w or img.width)
    l, t, r, b = font.getbbox(text)
    stroke = max(4, int(font.size * 0.11))
    pad = stroke * 3
    w, h = r - l + pad * 2, b - t + pad * 2
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).text((pad - l, pad - t), text, font=font, fill=255)
    outline = Image.new("L", (w, h), 0)
    ImageDraw.Draw(outline).text((pad - l, pad - t), text, font=font, fill=255, stroke_width=stroke)
    fill = rainbow_fill((w, h)) if colors == RAINBOW else gradient((w, h), *colors)
    shine = Image.new("L", (w, h), 0)
    ImageDraw.Draw(shine).rectangle((0, 0, w, pad + (b - t) * 0.42), fill=70)
    layer = Image.new("RGBA", (w + 40, h + 40), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (w, h), (10, 5, 30, 255))
    layer.paste(shadow, (18, 22), outline.filter(ImageFilter.GaussianBlur(4)))
    layer.paste(Image.new("RGBA", (w, h), (20, 12, 40, 255)), (0, 0), outline)
    layer.paste(fill, (0, 0), mask)
    layer.paste(Image.new("RGBA", (w, h), (255, 255, 255, 255)), (0, 0), ImageChops.multiply(mask, shine))
    layer = layer.rotate(angle, resample=Image.BICUBIC, expand=True)
    x, y = center
    if anchor == "lm":
        x += layer.width / 2 - 20
    img.alpha_composite(layer, (int(x - layer.width / 2), int(y - layer.height / 2)))


# ---------------------------------------------------------------- les miniatures

TEXTS = {
    "build": {"en": ["BUILD", "YOUR PLANET!"], "fr": ["CONSTRUIS", "TA PLANÈTE !"]},
    "levels": {"en": ["LVL 1", "LVL 999"], "fr": ["NIV. 1", "NIV. 999"]},
    "rare": {"en": ["SUPER", "RARE!"], "fr": ["SUPER", "RARE !"]},
    "comets": {"en": ["COMET", "RAIN!"], "fr": ["PLUIE DE", "COMÈTES !"]},
    "pets": {"en": ["MYTHIC", "PETS!"], "fr": ["ANIMAUX", "MYTHIQUES !"]},
    "planets": {"en": ["11 PLANETS", "TO BUILD!"], "fr": ["11 PLANÈTES", "À CONSTRUIRE !"]},
    "friends": {"en": ["+30%", "WITH FRIENDS!"], "fr": ["+30 %", "ENTRE AMIS !"]},
}


def base(inner, outer, seed, neb, center=None, nstars=260):
    rng = random.Random(seed)
    img = radial((W, H), inner, outer, center).convert("RGBA")
    nebula(img, rng, neb)
    stars(img, rng, nstars)
    return img


def two_lines(img, lines, x, y, sizes, colors, max_w, anchor="lm", gap=None):
    title(img, lines[0], (x, y), sizes[0], colors[0], max_w=max_w, anchor=anchor)
    title(img, lines[1], (x, y + (gap or sizes[0] * 1.05)), sizes[1], colors[1], max_w=max_w, anchor=anchor)


def thumb_build(lang):
    img = base((95, 175, 255), (25, 30, 115), 1, [(120, 220, 255), (255, 140, 220), (140, 120, 255)])
    halo(img, (1330, 860), 420, (255, 200, 90), 110)
    scene(img, "build")
    two_lines(img, TEXTS["build"][lang], 70, 230, (190, 150), (YELLOW, WHITE), 860)
    return img


def thumb_levels(lang):
    left = base((125, 130, 145), (40, 42, 55), 2, [(90, 95, 110)], nstars=80)
    halo(left, (480, 600), 260, (150, 140, 120), 60)
    scene(left, "levels_left", (-70, 0, 1100, 1080), glow=0.3)
    right = base((255, 130, 225), (75, 20, 130), 3, [(255, 220, 120), (120, 220, 255), (255, 120, 200)], nstars=320)
    rays(right, (1440, 560), (255, 240, 200), count=22, alpha=60, rainbow=True)
    halo(right, (1440, 600), 380, (255, 230, 255), 120)
    scene(right, "levels_right", (890, 0, 1100, 1080), glow=1.2)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon([(1030, 0), (W, 0), (W, H), (890, H)], fill=255)
    img = Image.composite(right, left, mask)
    bar = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(bar).line([(1030, -10), (890, H + 10)], fill=(255, 255, 255, 255), width=16)
    glowbar = bar.filter(ImageFilter.GaussianBlur(14))
    img.alpha_composite(glowbar)
    img.alpha_composite(glowbar)
    img.alpha_composite(bar)
    a, b = TEXTS["levels"][lang]
    title(img, a, (450, 120), 170, GRAY, max_w=760, angle=0)
    title(img, b, (1440, 120), 190, GOLD, max_w=820, angle=0)
    return img


def thumb_rare(lang):
    img = base((255, 160, 235), (60, 30, 140), 4, [(255, 200, 120), (120, 230, 255), (200, 140, 255)])
    rays(img, (1270, 430), (255, 255, 255), count=24, alpha=75, rainbow=True)
    halo(img, (1270, 450), 330, (255, 255, 255), 150)
    scene(img, "rare", glow=1.2)
    two_lines(img, TEXTS["rare"][lang], 60, 190, (200, 220), (WHITE, RAINBOW), 760)
    return img


def thumb_comets(lang):
    img = base((120, 95, 255), (18, 12, 70), 5, [(255, 150, 80), (120, 120, 255), (255, 90, 180)])
    halo(img, (980, 760), 460, (255, 200, 120), 90)
    scene(img, "comets", glow=1.4)
    two_lines(img, TEXTS["comets"][lang], 60, 170, (170, 170), (CYAN, YELLOW), 900)
    return img


def thumb_pets(lang):
    img = base((255, 210, 100), (120, 35, 135), 6, [(255, 120, 60), (255, 230, 120), (190, 90, 255)])
    rays(img, (1150, 640), (255, 250, 200), count=20, alpha=90)
    halo(img, (1150, 640), 360, (255, 245, 200), 170)
    scene(img, "pets", glow=1.0)
    two_lines(img, TEXTS["pets"][lang], 60, 150, (170, 170), (PINK, GOLD), 820)
    return img


def thumb_planets(lang):
    img = base((70, 120, 255), (12, 8, 55), 7, [(255, 120, 200), (90, 200, 255), (160, 100, 255)], nstars=360)
    halo(img, (1010, 120), 380, (220, 150, 255), 120)
    scene(img, "planets", glow=1.0)
    two_lines(img, TEXTS["planets"][lang], 60, 160, (160, 120), (YELLOW, WHITE), 880)
    return img


def thumb_friends(lang):
    img = base((110, 225, 255), (30, 70, 200), 8, [(255, 255, 255), (255, 160, 220), (150, 255, 200)], nstars=150)
    halo(img, (960, 700), 520, (255, 255, 220), 110)
    scene(img, "friends")
    a, b = TEXTS["friends"][lang]
    title(img, a, (960, 130), 210, YELLOW, max_w=900, angle=-3)
    title(img, b, (960, 320), 130, WHITE, max_w=1500, angle=-3)
    return img


THUMBS = [("1_build", thumb_build), ("2_levels", thumb_levels), ("3_rare", thumb_rare), ("4_comets", thumb_comets),
          ("5_pets", thumb_pets), ("6_planets", thumb_planets), ("7_friends", thumb_friends)]


def finish(img):
    img = img.convert("RGB")
    vig = radial(img.size, (255, 255, 255), (150, 150, 170), power=2.2)
    img = ImageChops.multiply(img, vig)
    img = ImageEnhance.Color(img).enhance(1.12)
    return ImageEnhance.Contrast(img).enhance(1.05)


def icons():
    S = 1024
    specs = [("icon_planet", (110, 190, 255), (25, 30, 120), (255, 190, 90)),
             ("icon_hold", (255, 150, 230), (70, 25, 140), (255, 255, 255)),
             ("icon_nexus", (255, 140, 225), (60, 20, 130), (255, 230, 255))]
    (OUT / "icons").mkdir(parents=True, exist_ok=True)
    for k, (name, inner, outer, glow) in enumerate(specs):
        rng = random.Random(30 + k)
        img = radial((S, S), inner, outer).convert("RGBA")
        nebula(img, rng, [(255, 200, 255), (120, 220, 255)], 4)
        stars(img, rng, 160)
        if name == "icon_hold":
            rays(img, (512, 300), (255, 255, 255), count=16, alpha=70, rainbow=True)
        halo(img, (512, 560), 330, glow, 120)
        scene(img, name, glow=1.1)
        finish(img).resize((512, 512), Image.LANCZOS).save(OUT / "icons" / f"{name}.png")


def main():
    for lang in ("en", "fr"):
        (OUT / lang).mkdir(parents=True, exist_ok=True)
        for name, make in THUMBS:
            finish(make(lang)).save(OUT / lang / f"{name}.jpg", quality=92)
    icons()
    print("miniatures et icônes écrites dans", OUT)


if __name__ == "__main__":
    main()
