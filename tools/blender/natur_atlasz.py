# -*- coding: utf-8 -*-
# A render_natur.py képeit EGY képlapra rakja (a játék így egyetlen textúrából
# rajzolja az összes fát és sziklát — a Godot ezeket egy rajzhívásba fogja).
#   python natur_atlasz.py <render mappa> <játék gyökere>
# Kimenet:
#   assets/art3d/natur/natur.png  + natur.json  {kulcs: [x, y, w, h, ox, oy]}, "s": PPU
#   assets/art3d/ikonok/ikon_<nyersanyag>.png   (az ikonok külön képek)
import json, os, sys
from PIL import Image

src, gyoker = sys.argv[1], sys.argv[2]
ki = os.path.join(gyoker, "assets", "art3d", "natur")
ik = os.path.join(gyoker, "assets", "art3d", "ikonok")
os.makedirs(ki, exist_ok=True)
os.makedirs(ik, exist_ok=True)

elemek = []
s = 2.0
for f in sorted(os.listdir(src)):
    if not f.endswith(".json"):
        continue
    kulcs = f[:-5]
    info = json.load(open(os.path.join(src, f), encoding="utf-8"))[kulcs]
    png = os.path.join(src, kulcs + ".png")
    if kulcs.startswith("ikon_"):
        # A felső sávban ~26 px: előre kicsinyítjük (Lanczos), így a játéknak
        # nem kell mipmap, és nem is recézik.
        ik_kep = Image.open(png).convert("RGBA")
        ik_kep.thumbnail((52, 52), Image.LANCZOS)
        ik_kep.save(os.path.join(ik, kulcs + ".png"))
        continue
    s = info["s"]
    elemek.append((kulcs, Image.open(png).convert("RGBA"), info["ox"], info["oy"]))

# Egyszerű polcos pakolás, magasság szerint csökkenő sorrendben.
elemek.sort(key=lambda e: -e[1].size[1])
SZEL = 512
x = y = sor_h = 0
hely = {}
for kulcs, im, ox, oy in elemek:
    w, h = im.size
    if x + w + 2 > SZEL:
        x, y, sor_h = 0, y + sor_h + 2, 0
    hely[kulcs] = (x, y, w, h, ox, oy)
    x += w + 2
    sor_h = max(sor_h, h)
mag = 1
while mag < y + sor_h:
    mag *= 2
lap = Image.new("RGBA", (SZEL, mag), (0, 0, 0, 0))
for kulcs, im, ox, oy in elemek:
    lap.paste(im, hely[kulcs][:2])
lap.save(os.path.join(ki, "natur.png"))
json.dump({"s": s, "elemek": {k: list(v) for k, v in sorted(hely.items())}},
          open(os.path.join(ki, "natur.json"), "w", encoding="utf-8"), indent=0)
print(f"natur.png {SZEL}x{mag}, {len(elemek)} elem; ikonok: {ik}")
