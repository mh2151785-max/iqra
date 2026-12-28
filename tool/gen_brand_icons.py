#!/usr/bin/env python3
"""The app's own mark, in one place.

assets/brand/app_icon.png is the master. The About page draws that file
directly (lib/ui/more_page.dart), and the Android launcher's square icon at
every density is the same master downscaled - that is what this script
generates, so the two can never show different artwork.

Not derived here, on purpose:
  * ic_launcher_round.png - a separate composition (the mark sits smaller
    inside a circle); the master is the square tile.
  * ic_splash.png - a separate composition (the tile is drawn edge to edge
    with no transparent corner mask).

Usage:  python3 tool/gen_brand_icons.py --check   # compare, write nothing
        python3 tool/gen_brand_icons.py --write   # regenerate
"""
import sys, os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MASTER = os.path.join(ROOT, 'assets/brand/app_icon.png')
GOLD_MARK = os.path.join(ROOT, 'assets/brand/app_mark_gold.png')
RES = os.path.join(ROOT, 'android/app/src/main/res')
DENSITIES = [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]


def master():
    im = Image.open(MASTER).convert('RGBA')
    if im.size != (192, 192):
        im = im.resize((192, 192), Image.LANCZOS)
    return im


# The two colours the master is drawn from. Everything in the file is one of
# them or a blend of them, so a pixel's coverage is its position on the line
# between the two.
ARCH = (20.0, 23.0, 43.0)
GOLD = (200.0, 164.0, 77.0)


def gold_mark():
    """The master with the arch keyed out: gold at its own coverage, no plate.

    Each pixel is projected onto the arch-to-gold line to recover how much gold
    covers it, then un-blended back to its own gold colour, so edges stay
    smooth and the gold is exactly the master's gold. Pixels darker than the
    arch - the master carries a soft edge there - fall off the line and go
    fully transparent, which also drops any shadow.
    """
    im = master()
    axis = [g - a for g, a in zip(GOLD, ARCH)]
    den = sum(v * v for v in axis)
    src = im.load()
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    dst = out.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = src[x, y]
            if a == 0:
                continue
            d = [r - ARCH[0], g - ARCH[1], b - ARCH[2]]
            t = sum(dv * av for dv, av in zip(d, axis)) / den
            if t <= 0.02:
                continue
            t = min(t, 1.0)
            c = [ARCH[i] + d[i] / t for i in range(3)]
            c = [0 if v < 0 else (255 if v > 255 else v) for v in c]
            dst[x, y] = (int(round(c[0])), int(round(c[1])),
                         int(round(c[2])), int(round(t * 255)))
    return out


def variants():
    m = master()
    for d, s in DENSITIES:
        yield os.path.join(RES, 'mipmap-%s' % d, 'ic_launcher.png'), m.resize((s, s), Image.LANCZOS)
    yield GOLD_MARK, gold_mark()


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else '--check'
    worst, worst_at = 0, ''
    for path, img in variants():
        rel = os.path.relpath(path, ROOT)
        if mode == '--write':
            img.save(path)
            print('wrote', rel)
            continue
        if not os.path.exists(path):
            print('missing', rel)
            continue
        a = img.convert('RGBA')
        b = Image.open(path).convert('RGBA')
        d = max(abs(x - y) for x, y in zip(a.tobytes(), b.tobytes()))
        print('%-46s max channel diff %d' % (rel, d))
        if d > worst:
            worst, worst_at = d, rel
    if mode == '--check':
        print('worst:', worst, 'at', worst_at)


if __name__ == '__main__':
    main()
