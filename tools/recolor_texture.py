"""KayKit palet dokusunda belli bir renk tonunu başka bir tona çevirir (deri ve diğer renkler korunur).

KayKit karakterleri tek bir renk paleti dokusu kullanır; kıyafet renk varyantları (kırmızı/mavi/yeşil
kaftan gibi) bu araçla üretilir.

Kullanım (Blender'ın bpy modülüyle, numpy için):
  python tools/recolor_texture.py -- <girdi.png> <cikis.png> \
      --from-hue 255 --hue-range 30 --to-hue 0 [--sat 1.2] [--val 0.9] [--min-sat 0.2]
Birden fazla dönüşüm için --rule "kaynak,aralık,hedef,doygunluk,parlaklık" tekrarlanabilir.
"""
import argparse
import sys

import bpy
import numpy as np


def rgb_to_hsv(rgb: np.ndarray) -> np.ndarray:
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    nz = d > 1e-6
    rm = nz & (mx == r)
    gm = nz & (mx == g) & ~rm
    bm = nz & ~rm & ~gm
    h[rm] = ((g - b)[rm] / d[rm]) % 6
    h[gm] = (b - r)[gm] / d[gm] + 2
    h[bm] = (r - g)[bm] / d[bm] + 4
    h = h * 60.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return np.stack([h, s, mx], -1)


def hsv_to_rgb(hsv: np.ndarray) -> np.ndarray:
    h, s, v = hsv[..., 0] / 60.0, hsv[..., 1], hsv[..., 2]
    i = np.floor(h).astype(int) % 6
    f = h - np.floor(h)
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    out = np.zeros(hsv.shape)
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        m = i == k
        out[..., 0][m], out[..., 1][m], out[..., 2][m] = a[m], b[m], c[m]
    return out


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("out")
    p.add_argument("--rule", action="append", default=[],
                   help="kaynak_ton,aralık,hedef_ton,doygunluk_çarpanı,parlaklık_çarpanı")
    p.add_argument("--min-sat", type=float, default=0.18, help="Bundan soluk renklere dokunma")
    args = p.parse_args(sys.argv[sys.argv.index("--") + 1:])

    img = bpy.data.images.load(args.src)
    w, h = img.size
    px = np.array(img.pixels[:]).reshape(h, w, 4)
    hsv = rgb_to_hsv(px[..., :3])
    for rule in args.rule:
        src, rng, dst, sat, val = (float(x) for x in rule.split(","))
        dh = (hsv[..., 0] - src + 180) % 360 - 180
        mask = (np.abs(dh) <= rng) & (hsv[..., 1] >= args.min_sat)
        hsv[..., 0][mask] = (dst + dh[mask] * 0.3) % 360
        hsv[..., 1][mask] = np.clip(hsv[..., 1][mask] * sat, 0, 1)
        hsv[..., 2][mask] = np.clip(hsv[..., 2][mask] * val, 0, 1)
        print(f"kural {rule}: {int(mask.sum())} piksel")
    px[..., :3] = hsv_to_rgb(hsv)
    out = bpy.data.images.new("out", w, h, alpha=True)
    out.pixels = px.ravel()
    out.filepath_raw = args.out
    out.file_format = "PNG"
    out.save()


if __name__ == "__main__":
    main()
