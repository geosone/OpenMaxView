#!/usr/bin/env python3
# Size of the DISPEROR window (red, attribute 4Bh) in a 720x400 text screen
# dump:  "WIDTHxHEIGHT" in cells (80x25 grid), "0x0" if there is none.
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB')
w, h = im.size
sx, sy = w / 80, h / 25
rows = {}
for r in range(25):
    y = int(r * sy + sy / 2)
    xs = [x for x in range(w) if (lambda p: p[0] > 140 and p[1] < 40 and p[2] < 40)(im.getpixel((x, y)))]
    if xs:
        rows[r] = round((xs[-1] - xs[0] + 1) / sx)
print("%dx%d" % (max(rows.values()) if rows else 0, len(rows)))
