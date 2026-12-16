# EduIsland: KayKit dvriin texture-iig oor ongoor budaj shine dvr gargana.
# (Shine 3D asset bish - zovhon ongo soliv. KayKit = CC0, LICENSE.txt-g har.)
# Ajilluulah: python3 tools/make_char_textures.py
import colorsys
from PIL import Image

SRC = "assets/characters/kaykit_adventurers/"
OUT = "assets/characters/eduisland_styles/"


def remap(src, out, rule):
    im = Image.open(SRC + src).convert("RGBA")
    px = im.load()
    cache = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            k = (r, g, b)
            if k not in cache:
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                res = rule(h * 360, s, v)
                cache[k] = k if res is None else tuple(int(max(0, min(1, c)) * 255) for c in colorsys.hsv_to_rgb(res[0] / 360, res[1], res[2]))
            px[x, y] = cache[k] + (a,)
    im.save(OUT + out)
    print("hiilee", out)


# --- dvrem: (hue, sat, val) -> shine (hue, sat, val) esvel None (oorchlohgvi) ---
def brown_to(hh, ss, vk):
    # hvren/ulbar shar vs (arisnii tod ongo bish) -> shine vsnii ongo
    def f(h, s, v):
        if 0 <= h <= 32 and s > 0.38 and v < 0.8:
            return (hh, ss, v * vk)
        return None
    return f


def blond_to(hh, ss, vk):
    def f(h, s, v):
        if 30 <= h <= 55 and s > 0.25 and v > 0.55:
            return (hh, ss, v * vk)
        return None
    return f


def green_to(hh, sk, vk):
    def f(h, s, v):
        if 95 <= h <= 200 and s > 0.4:
            return (hh, s * sk, v * vk)
        return None
    return f


def grey_to(hh, ss, vk):
    # Knight-iin saaral huyag -> dvremt hvrem (vsnii ongo, arisgvi)
    def f(h, s, v):
        if s < 0.2 and 0.2 < v < 0.8:
            return (hh, ss, v * vk)
        return None
    return f


# Narnaa: 2 urt gezegtei, har hvren vs, gvn nogoon-tsenher tsamts
remap("Rogue_rogue_texture.png", "narnaa_head.png", brown_to(15, 0.42, 0.32))
remap("Rogue_rogue_texture.png", "narnaa_body.png", green_to(190, 0.55, 0.62))
# Oddyn sudlaach (emegtei): har vs, nil ongo
remap("Rogue_rogue_texture.png", "star_head.png", brown_to(230, 0.15, 0.25))
remap("Rogue_rogue_texture.png", "star_body.png", green_to(258, 0.55, 0.9))
# Zaluu injener (er): har vs, tsenher hvrem
remap("Knight_knight_texture.png", "engineer_head.png", blond_to(20, 0.35, 0.3))
remap("Knight_knight_texture.png", "engineer_body.png", grey_to(205, 0.45, 0.95))
