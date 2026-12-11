# KayKit atlas texture-uudiig lab bvriin ongond tohiruulj shine PNG uusgene.
# Eh texture-iig OORCHLOHGUI - shine file-uudiig assets/science/recolored/ ruu bichne.
# Ajilluulah: python3 scripts/tools/recolor_atlas.py  (tosliin root-oos)
import numpy as np
from PIL import Image
import os

SRC = "assets/science/"
OUT = "assets/science/recolored/"
os.makedirs(OUT, exist_ok=True)


def rgb_to_hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rr = m & (mx == r)
    gg = m & (mx == g) & ~rr
    bb = m & ~rr & ~gg
    h[rr] = ((g - b)[rr] / d[rr]) % 6
    h[gg] = ((b - r)[gg] / d[gg]) + 2
    h[bb] = ((r - g)[bb] / d[bb]) + 4
    h = h / 6.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return np.stack([h, s, mx], -1)


def hsv_to_rgb(hsv):
    h, s, v = hsv[..., 0] * 6, hsv[..., 1], hsv[..., 2]
    i = np.floor(h).astype(int) % 6
    f = h - np.floor(h)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    out = np.zeros(hsv.shape)
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        sel = i == k
        out[..., 0][sel] = a[sel]
        out[..., 1][sel] = b[sel]
        out[..., 2][sel] = c[sel]
    return out


def recolor(src, dst, warm_to=None, warm_sat=1.0, grey_lift=0.0, blue_to=None, blue_sat=1.0):
    im = np.asarray(Image.open(SRC + src).convert("RGBA")).astype(float) / 255.0
    rgb = im[..., :3]
    hsv = rgb_to_hsv(rgb)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    # 1) dulaan ongo (shar, ulbar shar, ulaan-shar) -> shine hue
    warm = (s > 0.35) & ((h < 0.16) | (h > 0.95))
    if warm_to is not None:
        h[warm] = warm_to
        s[warm] = np.clip(s[warm] * warm_sat, 0, 1)
    # 2) tsenher prototype grid -> zoolon ongo
    blue = (s > 0.35) & (h > 0.52) & (h < 0.70)
    if blue_to is not None:
        h[blue] = blue_to
        s[blue] = np.clip(s[blue] * blue_sat, 0, 1)
        v[blue] = np.clip(v[blue] * 1.15, 0, 1)
    # 3) saaral -> tsagaan ruu oirtuulah (tsever lab haragdah)
    grey = s < 0.12
    v[grey] = np.clip(v[grey] + (1 - v[grey]) * grey_lift, 0, 1)
    out = hsv_to_rgb(np.stack([h, s, v], -1))
    res = np.concatenate([out, im[..., 3:]], -1)
    Image.fromarray((res * 255).astype(np.uint8)).save(OUT + dst)
    print("saved", dst)


# Space Base: ulbar shar -> tsenher/ner (Physics), nil yagaan (Math)
recolor("kaykit_space_base/spacebits_texture.png", "spacebits_physics_cyan.png", warm_to=0.53, warm_sat=0.85, grey_lift=0.25)
recolor("kaykit_space_base/spacebits_texture.png", "spacebits_math_purple.png", warm_to=0.76, warm_sat=0.7, grey_lift=0.25)
# Prototype: saaral -> tsagaan, shar -> lab bvriin ongo, grid -> zoolon
recolor("kaykit_prototype/prototypebits_texture.png", "proto_thermal.png", warm_to=0.52, warm_sat=0.75, grey_lift=0.55, blue_to=0.53, blue_sat=0.35)
recolor("kaykit_prototype/prototypebits_texture.png", "proto_electric.png", warm_to=0.58, warm_sat=0.9, grey_lift=0.45, blue_to=0.58, blue_sat=0.5)
recolor("kaykit_prototype/prototypebits_texture.png", "proto_math.png", warm_to=0.77, warm_sat=0.7, grey_lift=0.55, blue_to=0.75, blue_sat=0.35)
recolor("kaykit_prototype/prototypebits_texture.png", "proto_park.png", warm_to=0.12, warm_sat=0.25, grey_lift=0.2, blue_to=0.55, blue_sat=0.7)
# Restaurant: lab-iin tsagaan/tsenher (zuuh, hörgögch)
recolor("kaykit_restaurant/restaurantbits_texture.png", "restaurant_lab.png", warm_to=0.53, warm_sat=0.6, grey_lift=0.35)
# Kenney racing finish arch: ulaan -> tsenher (Physics ongo)
recolor("kenney_racing/Textures/colormap.png", "kenney_racing_cyan.png", warm_to=0.53, warm_sat=0.8, grey_lift=0.3)
