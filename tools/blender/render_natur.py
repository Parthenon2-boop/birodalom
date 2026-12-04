# -*- coding: utf-8 -*-
# A természet (fák, sziklák, lelőhelyek) és a nyersanyag-ikonok renderelése.
#   blender --background --python render_natur.py -- <kimeneti mappa> [kulcs ...] [--ikonok]
# Kulcsonként egy kép (<kulcs>.png) és egy <kulcs>.json (talppont: ox, oy; felbontás: s).
# Utána: python natur_atlasz.py <kimeneti mappa> <játék gyökere>  -> egyetlen képlap.
import os, sys, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bir_common as C
import bir_natur as N

a = C.args()
out = a[0]
os.makedirs(out, exist_ok=True)
ikonok = "--ikonok" in a
kat = N.katalogus()
nevek = [x for x in a[1:] if not x.startswith("--")]

if ikonok:
    C.PPU = 6.0          # az ikon kicsi a képernyőn, de élesnek kell lennie
    for nev in (nevek or list(N.IKONOK)):
        t0 = time.time()
        C.reset_mats(); C.reset_scene()
        N.IKONOK[nev]()
        ox, oy = C.frame_auto(pad=3, with_shadow=False)
        C.render_sprite(os.path.join(out, "ikon_" + nev), outline=True, mask=False)
        sc = C.bpy.context.scene
        json.dump({"ikon_" + nev: {"ox": ox, "oy": oy, "s": C.PPU}},
                  open(os.path.join(out, "ikon_" + nev + ".json"), "w", encoding="utf-8"))
        print(f"[natur] ikon_{nev}: {sc.render.resolution_x}x{sc.render.resolution_y} {time.time() - t0:.1f} mp", flush=True)
else:
    for nev in (nevek or list(kat)):
        t0 = time.time()
        epito, r = kat[nev]
        C.reset_mats(); C.reset_scene()
        C.shadow_disc(r)
        epito()
        ox, oy = C.frame_auto(pad=3)
        C.render_sprite(os.path.join(out, nev), outline=True, mask=False)
        sc = C.bpy.context.scene
        json.dump({nev: {"ox": ox, "oy": oy, "s": C.PPU}},
                  open(os.path.join(out, nev + ".json"), "w", encoding="utf-8"))
        print(f"[natur] {nev}: {sc.render.resolution_x}x{sc.render.resolution_y} {time.time() - t0:.1f} mp", flush=True)
