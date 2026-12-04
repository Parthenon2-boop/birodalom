# -*- coding: utf-8 -*-
# BIRODALOM — A TERMÉSZET 3D-S MODELLJEI (fák, sziklák, lelőhelyek) ÉS A
# NYERSANYAG-IKONOK, eljárással (bpy).
#
# A méretek világképpontban: egy katona ~20, egy fa ~40–50 magas. A fény
# és a kamera ugyanaz, mint az egységeknél és az épületeknél (bir_common),
# így a renderelt képek beleillenek a játék képébe.
#
# Évszak = a játék korszaka: 0 tavasz, 1 nyár, 2 ősz, 3 tél.
# Minden modell seed szerint változik: ugyanabból a kulcsból mindig ugyanaz.

import math, random
import bpy, bmesh
from mathutils import Vector
import bir_common as C

EVSZAK = ["tavasz", "nyar", "osz", "tel"]

LOMB = {   # (sötét, világos) — a lombhullató fák levele évszakonként
    0: ("#5e8f34", "#86b44a"),
    1: ("#2f5e24", "#4a7f34"),
    2: ("#b0661c", "#d49a2c"),
}
FENYO = {0: ("#2c5530", "#3d6c3c"), 1: ("#244a2a", "#335e36"), 2: ("#2a4a2c", "#3a5c36"),
         3: ("#2a4630", "#38563a")}


def _m(key, kind, c1, c2, scale=1.0, rough=0.85, metal=0.0):
    return C.mat(key, kind=kind, col=c1, col2=c2, scale=scale, rough=rough, metal=metal)


def m_lomb(ev, v=0):
    c1, c2 = LOMB[ev]
    return _m(f"lomb{ev}_{v}", 'noise', c1, c2, scale=0.9, rough=0.9)


def m_fenyo(ev):
    c1, c2 = FENYO[ev]
    return _m(f"fenyo{ev}", 'noise', c1, c2, scale=1.2, rough=0.9)


def m_kereg():
    return _m("kereg", 'wood', '#4a3424', '#5e4430', scale=1.6, rough=0.95)


def m_ho():
    return _m("ho", 'noise', '#e8eef4', '#ffffff', scale=0.8, rough=0.6)


def m_ko(v=0):
    return _m(f"ko{v}", 'noise', ['#77777a', '#7d7466', '#6f7378'][v % 3],
              ['#a2a2a6', '#a69c8c', '#9aa0a6'][v % 3], scale=0.5, rough=0.9)


def m_arany():
    return _m("arany_rog", 'plain', '#f0c24a', '#f0c24a', rough=0.42, metal=0.8)


# ---------------------------------------------------------------- segédek

_tex_n = [0]


def blob(name, r, loc, material, seed, strength=0.35, size=0.55, subdiv=2, scale=(1, 1, 1)):
    """Göröngyös gömb: ikoszféra + elmozdítás felhőzajjal (lombkorona, szikla)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    ob = C._link(me, name, material, None, loc)
    for p in ob.data.polygons:
        p.use_smooth = True
    _tex_n[0] += 1
    tx = bpy.data.textures.new(f"zaj{_tex_n[0]}", 'CLOUDS')
    tx.noise_scale = size * r
    tx.noise_depth = 2
    md = ob.modifiers.new("D", 'DISPLACE')
    md.texture = tx
    md.strength = strength * r
    md.mid_level = 0.5
    md.texture_coords = 'OBJECT'
    # a seed a zaj eltolásával hat: minden blob más
    rnd = random.Random(seed)
    emp = bpy.data.objects.new(f"zajk{_tex_n[0]}", None)
    bpy.context.scene.collection.objects.link(emp)
    emp.location = (rnd.uniform(-50, 50), rnd.uniform(-50, 50), rnd.uniform(-50, 50))
    md.texture_coords_object = emp
    return ob


def ag(name, p0, p1, r0, r1, material):
    """Faág/törzsdarab két pont között."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cyl(name, r0, d.length, (0, 0, 0), material, verts=8, r2=r1)
    ob.location = p0
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


# ---------------------------------------------------------------- fák

def fa_lombos(seed, ev, meret=1.0):
    """Lombhullató fa (tölgy/bükk jelleg). Télen kopár, havas ágakkal."""
    g = random.Random(seed)
    m = meret * 1.25 * g.uniform(0.9, 1.1)
    H = 17.0 * m
    dol = Vector((g.uniform(-0.6, 0.6), g.uniform(-0.6, 0.6), 0))
    csucs = Vector((0, 0, H)) + dol
    kereg = m_kereg()
    ag("torzs", (0, 0, -0.5), csucs, 2.1 * m, 1.1 * m, kereg)
    # gyökérfő
    C.cyl("gyoker", 2.9 * m, 1.6 * m, (0, 0, -0.4), kereg, verts=8, r2=2.0 * m)
    agak = []
    nag = 5 if ev == 3 else 3
    for i in range(nag):
        a = 2 * math.pi * i / nag + g.uniform(-0.4, 0.4)
        z0 = H * g.uniform(0.55, 0.85)
        p0 = Vector((0, 0, z0)) + dol * (z0 / H)
        hossz = g.uniform(7.0, 10.0) * m * (1.35 if ev == 3 else 1.0)
        p1 = p0 + Vector((math.cos(a) * hossz * 0.8, math.sin(a) * hossz * 0.8, hossz * 0.75))
        ag(f"ag{i}", p0, p1, 0.9 * m, 0.35 * m, kereg)
        agak.append((p0, p1))
    korona = csucs + Vector((0, 0, 6.0 * m))
    if ev == 3:
        # kopár korona: vékony gallyak, a tetejükön hó
        ho = m_ho()
        for i, (p0, p1) in enumerate(agak + [(csucs - Vector((0, 0, 2)), csucs + Vector((0, 0, 9 * m)))]):
            for j in range(5):
                a = g.uniform(0, 2 * math.pi)
                q0 = p0.lerp(p1, g.uniform(0.45, 0.9))
                q1 = q0 + Vector((math.cos(a) * 4.5 * m, math.sin(a) * 4.5 * m, g.uniform(2.5, 5.0) * m))
                ag(f"gally{i}_{j}", q0, q1, 0.32 * m, 0.12 * m, kereg)
            hc = p0.lerp(p1, 0.7)
            C.sphere(f"ho{i}", 1.1 * m, hc + Vector((0, 0, 0.6 * m)), ho, scale=(1.3, 1.0, 0.45))
        C.sphere("hofolt", 4.5 * m, (1.5 * m, 1.0 * m, -0.05), ho, scale=(1.0, 0.8, 0.04))
        return
    mat = m_lomb(ev)
    mat2 = m_lomb(ev, 1) if False else mat
    n = g.randint(6, 8)
    for i in range(n):
        a = 2 * math.pi * i / n + g.uniform(-0.3, 0.3)
        d = g.uniform(3.0, 6.5) * m
        z = g.uniform(-2.5, 3.5) * m
        r = g.uniform(4.8, 6.8) * m
        blob(f"lomb{i}", r, korona + Vector((math.cos(a) * d, math.sin(a) * d * 0.9, z)), mat2,
             seed * 31 + i, strength=0.28, size=0.5)
    blob("lomb_k", 7.2 * m, korona + Vector((0, 0, 2.0 * m)), mat2, seed * 31 + 99, strength=0.25, size=0.5)
    if ev == 0 and seed % 3 == 0:          # tavasszal minden harmadik fa virágzik
        # tavasz: virágzó fa — fehér-rózsaszín pöttyök a korona felső felén
        vir = _m("virag", 'noise', '#f4d6e0', '#ffffff', scale=2.0)
        for i in range(26):
            a = g.uniform(0, 2 * math.pi)
            el = g.uniform(0.0, 1.2)
            rr = 10.5 * m
            p = korona + Vector((math.cos(a) * math.cos(el) * rr * 0.85, math.sin(a) * math.cos(el) * rr * 0.8,
                                 math.sin(el) * rr * 0.8 + 2.0 * m))
            C.sphere(f"vir{i}", 0.75 * m, p, vir, seg=6, rings=4)


def fa_fenyo(seed, ev, meret=1.0):
    """Lucfenyő: egymásra rakott tűlevél-kúpok. Ősszel is zöld, télen havas."""
    g = random.Random(seed)
    m = meret * 1.2 * g.uniform(0.9, 1.12)
    kereg = m_kereg()
    C.cyl("torzs", 1.5 * m, 9.0 * m, (0, 0, -0.5), kereg, verts=8, r2=1.0 * m)
    mat = m_fenyo(ev)
    ho = m_ho() if ev == 3 else None
    szint = 5
    z = 4.5 * m
    for i in range(szint):
        k = 1.0 - i / szint
        r = (3.0 + 7.2 * k) * m * g.uniform(0.93, 1.07)
        h = (8.0 + 2.0 * k) * m
        me_ob = C.cone(f"tu{i}", r, h, (g.uniform(-0.3, 0.3), g.uniform(-0.3, 0.3), z), mat, verts=12)
        # a kúp alja fodros legyen: enyhe elmozdítás
        _tex_n[0] += 1
        tx = bpy.data.textures.new(f"fzaj{_tex_n[0]}", 'CLOUDS')
        tx.noise_scale = 1.6 * m
        md = me_ob.modifiers.new("S", 'SUBSURF'); md.levels = 1; md.render_levels = 1
        md2 = me_ob.modifiers.new("D", 'DISPLACE'); md2.texture = tx; md2.strength = 0.9 * m
        if ho is not None:
            hc = C.cone(f"ho{i}", r * 0.55, h * 0.36, (0, 0, z + h * 0.66), ho, verts=12)
        z += h * 0.52
    if ho is not None:
        C.sphere("hofolt", 9.0 * m, (2.0 * m, 1.0 * m, -0.05), ho, scale=(1.0, 0.8, 0.04))


# ---------------------------------------------------------------- kő, érc, bokor

def sziklacsoport(seed, ev, meret=1.0, db=(2, 4), szort=4.0, anyag=None):
    g = random.Random(seed)
    n = g.randint(*db)
    mat = anyag or m_ko(seed)
    ho = m_ho() if ev == 3 else None
    for i in range(n):
        r = g.uniform(2.6, 4.4) * meret * (1.25 if i == 0 else 1.0)
        a = g.uniform(0, 2 * math.pi)
        d = 0.0 if i == 0 else g.uniform(0.5, 1.0) * szort * meret
        p = Vector((math.cos(a) * d, math.sin(a) * d * 0.8, r * 0.25))
        blob(f"ko{i}", r, p, mat, seed * 17 + i, strength=0.55, size=0.7, subdiv=2,
             scale=(g.uniform(1.0, 1.35), g.uniform(0.85, 1.15), g.uniform(0.6, 0.8)))
        if ho is not None:
            C.sphere(f"hosapka{i}", r * 0.75, p + Vector((0, 0, r * 0.42)), ho, scale=(1.1, 1.0, 0.32))


def kofejto(seed, ev):
    """Kőlelőhely: nagy sziklák, mellettük kifejtett, szögletes kőtömbök."""
    g = random.Random(seed)
    sziklacsoport(seed, ev, meret=1.45, db=(4, 5), szort=8.5)
    kt = _m("kotomb", 'noise', '#a9a397', '#c4beb2', scale=0.6)
    for i in range(g.randint(3, 5)):
        a = g.uniform(0, 2 * math.pi)
        d = g.uniform(12.0, 17.0)
        s = g.uniform(2.6, 3.6)
        C.box(f"tomb{i}", (s * 1.4, s, s * 0.8), (math.cos(a) * d, math.sin(a) * d * 0.8, 0), kt,
              bevel=0.3, rot=(0, 0, g.uniform(0, 3.14)))


def aranyer(seed, ev):
    """Arany-lelőhely: sötét, ércerezett sziklák, a tövükben aranyrögök."""
    g = random.Random(seed)
    erc = C.mat("erc", kind='noise', col='#4a443c', col2='#7e6c4c', scale=2.2, rough=0.6, metal=0.35)
    sziklacsoport(seed, ev, meret=1.4, db=(4, 5), szort=8.0, anyag=erc)
    au = m_arany()
    for i in range(g.randint(9, 12)):
        a = g.uniform(0, 2 * math.pi)
        d = g.uniform(3.0, 14.0)
        blob(f"rog{i}", g.uniform(1.4, 2.2), (math.cos(a) * d, math.sin(a) * d * 0.8, g.uniform(0.6, 3.0)), au,
             seed * 7 + i, strength=0.5, size=0.8, subdiv=1)


def bogyos_bokor(seed, ev):
    """Élelem-lelőhely: bogyós bokrok piros terméssel (télen havasak)."""
    g = random.Random(seed)
    lev = m_lomb(1 if ev in (1, 3) else ev)
    bogyo = _m("bogyo", 'plain', '#c0202a', '#c0202a', rough=0.3)
    ho = m_ho() if ev == 3 else None
    for b in range(3):
        a = 2 * math.pi * b / 3 + g.uniform(-0.4, 0.4)
        d = 0 if b == 0 else g.uniform(8.0, 11.0)
        c = Vector((math.cos(a) * d, math.sin(a) * d * 0.8, 0))
        r = g.uniform(4.5, 6.0) * (1.2 if b == 0 else 1.0)
        blob(f"bokor{b}", r, c + Vector((0, 0, r * 0.7)), lev, seed * 13 + b, strength=0.3, size=0.5,
             scale=(1.15, 1.0, 0.85))
        for i in range(12):
            u = g.uniform(0, 2 * math.pi)
            v = g.uniform(0.1, 1.2)
            p = c + Vector((math.cos(u) * math.cos(v) * r, math.sin(u) * math.cos(v) * r * 0.95,
                            r * 0.7 + math.sin(v) * r * 0.8))
            C.sphere(f"b{b}_{i}", 0.75, p, bogyo, seg=6, rings=4)
        if ho is not None:
            C.sphere(f"hob{b}", r * 0.8, c + Vector((0, 0, r * 1.35)), ho, scale=(1.1, 1.0, 0.35))


# ---------------------------------------------------------------- ikonok

def ikon_fa():
    """Farakás: egymásra rakott rönkök, a végükkel felénk."""
    kereg = m_kereg()
    bel = _m("bel", 'noise', '#c8955a', '#e0b27a', scale=4.0)
    for i, (x, z) in enumerate([(-3.2, 1.6), (0.0, 1.6), (3.2, 1.6), (-1.6, 4.4), (1.6, 4.4), (0.0, 7.2)]):
        ob = C.cyl(f"ronk{i}", 1.6, 5.0, (x, 2.5, z), kereg, verts=12)
        ob.rotation_euler = (math.radians(90), 0, 0)
        v = C.cyl(f"bel{i}", 1.3, 0.3, (x, -2.55, z), bel, verts=12)
        v.rotation_euler = (math.radians(90), 0, 0)


def ikon_ko():
    kt = _m("kotomb", 'noise', '#a9a397', '#c4beb2', scale=0.6)
    for i, (x, y, z, r) in enumerate([(-3.0, 0, 0, 0.4), (3.0, 0.5, 0, -0.3), (0.2, 0.2, 3.6, 0.2)]):
        C.box(f"t{i}", (5.4, 4.2, 3.6), (x, y, z), kt, bevel=0.45, rot=(0, 0, r))


def ikon_arany():
    au = m_arany()
    for i, (x, y, z) in enumerate([(-2.6, 0, 0), (2.6, 0, 0), (0, 0, 2.2)]):
        ob = C.box(f"rud{i}", (4.4, 8.0, 2.2), (x, y, z), au, bevel=0.5)
        ob.rotation_euler = (0, 0, math.radians(8))


def ikon_elelem():
    """Cipó és mellette búzakalászok."""
    cipo = _m("cipo", 'noise', '#b8742e', '#d89a48', scale=1.5, rough=0.6)
    ob = C.sphere("cipo", 5.0, (0, 0, 2.6), cipo, scale=(1.35, 0.95, 0.62), seg=24, rings=14)
    hasit = _m("hasitek", 'plain', '#e8c890', '#e8c890')
    for i in range(3):
        C.box(f"vagas{i}", (0.5, 5.0, 0.5), (-3.0 + i * 3.0, 0, 5.4), hasit, bevel=0.2,
              rot=(0, 0, math.radians(35)))
    buza = _m("buza", 'noise', '#c9a04a', '#e6c46a', scale=3.0)
    for i in range(3):
        a = math.radians(-20 + i * 20)
        ag("szar%d" % i, (6.0, 3.0, 0), (6.0 + math.sin(a) * 9, 3.0, math.cos(a) * 9), 0.22, 0.18, buza)
        C.sphere(f"kalasz{i}", 1.0, (6.0 + math.sin(a) * 10, 3.0, math.cos(a) * 10), buza,
                 scale=(0.7, 0.7, 2.0))


def ikon_szen():
    sz = C.mat("szen", kind='noise', col='#1e1e22', col2='#3a3a40', scale=2.0, rough=0.35, metal=0.3)
    g = random.Random(5)
    for i in range(6):
        a = 2 * math.pi * i / 6
        d = 0 if i == 0 else 3.2
        blob(f"szen{i}", g.uniform(1.8, 2.5), (math.cos(a) * d, math.sin(a) * d, 1.6 + (1.6 if i == 0 else 0)),
             sz, 40 + i, strength=0.6, size=0.9, subdiv=1)


def ikon_sereg():
    """A hadsereg jele: kerek pajzs két keresztbe tett kard előtt — a kamera felé fordítva."""
    lap = C.empty("lap", (0, 0, 0))
    lap.rotation_euler = (math.radians(90.0 - C.ELEV), 0, 0)   # helyi Z = a kamera felé
    acel = C.M('steel')
    for s in (-1, 1):
        p = C.box(f"penge{s}", (1.1, 17.0, 0.4), (0, 0, -1.0), acel, bevel=0.15, parent=lap)
        p.rotation_euler = (0, 0, math.radians(40 * s))
        k = C.box(f"kv{s}", (4.6, 0.9, 0.8), (0, 0, -1.0), C.M('brass'), bevel=0.2, parent=lap)
        k.rotation_euler = (0, 0, math.radians(40 * s))
        k.location = (math.sin(math.radians(40 * s)) * 5.5, -math.cos(math.radians(40 * s)) * 5.5, -1.0)
    fa = C.cyl("pajzs", 6.2, 1.0, (0, 0, 0), C.M('wood'), verts=32, parent=lap)
    C.cyl("perem", 6.6, 0.8, (0, 0, -0.1), C.M('iron'), verts=32, parent=lap)
    C.cyl("festes", 4.6, 0.3, (0, 0, 0.95), C.mat("vorosp", kind='noise', col='#a8282a', col2='#c23a34', scale=1.0), verts=32, parent=lap)
    C.sphere("dudor", 1.8, (0, 0, 1.2), C.M('brass'), scale=(1, 1, 0.6), parent=lap)

IKONOK = {"wood": ikon_fa, "stone": ikon_ko, "gold": ikon_arany, "food": ikon_elelem,
          "coal": ikon_szen, "army": ikon_sereg}


# ---------------------------------------------------------------- katalógus
# kulcs -> (építő, árnyékfogó sugara). Fákból évszakonként 3 lombos + 2 fenyő.
def katalogus():
    k = {}
    for ev in range(4):
        for v in range(3):
            k[f"fa_{ev}_{v}"] = (lambda s=100 + v, e=ev: fa_lombos(s, e), 22)
        for v in range(2):
            k[f"fenyo_{ev}_{v}"] = (lambda s=200 + v, e=ev: fa_fenyo(s, e), 20)
    for ev in (0, 3):
        for v in range(4):
            k[f"szikla_{ev}_{v}"] = (lambda s=300 + v, e=ev: sziklacsoport(s, e), 12)
        for v in range(2):
            k[f"kofejto_{ev}_{v}"] = (lambda s=400 + v, e=ev: kofejto(s, e), 30)
            k[f"aranyer_{ev}_{v}"] = (lambda s=500 + v, e=ev: aranyer(s, e), 26)
            k[f"bokor_{ev}_{v}"] = (lambda s=600 + v, e=ev: bogyos_bokor(s, e), 24)
    for ev in (1, 2):
        for v in range(2):
            k[f"bokor_{ev}_{v}"] = (lambda s=600 + v, e=ev: bogyos_bokor(s, e), 24)
    return k
