class_name NaturArt
extends RefCounted

# A természet Blenderben renderelt 3D-s képei (fák, sziklák, lelőhelyek):
# EGYETLEN képlapon (assets/art3d/natur/natur.png), hogy a sok fa és szikla
# egy textúrából, összefogott rajzhívásokkal kerüljön a képre.
# A képlapot a tools/blender/render_natur.py + natur_atlasz.py készíti.
#
# Elem: [x, y, w, h, ox, oy] képpontban; (ox, oy) a talppont a képen belül.
# A render "s" képpont / világképpont felbontású, ezért rajzoláskor 1/s-sel
# kicsinyítünk.

const LAP := "res://assets/art3d/natur/natur.png"
const ADAT := "res://assets/art3d/natur/natur.json"

static var _tex: Texture2D = null
static var _elemek: Dictionary = {}
static var _s: float = 2.0
static var _kesz := false

static func _betolt() -> void:
	if _kesz: return
	_kesz = true
	if not ResourceLoader.exists(LAP): return
	_tex = load(LAP) as Texture2D
	var f := FileAccess.open(ADAT, FileAccess.READ)
	if f == null:
		_tex = null
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		_s = float(d.get("s", 2.0))
		_elemek = d.get("elemek", {})
	if _elemek.is_empty(): _tex = null

static func van() -> bool:
	_betolt()
	return _tex != null

static func van_elem(kulcs: String) -> bool:
	_betolt()
	return _tex != null and _elemek.has(kulcs)

# Egy elem kirajzolása: a talppontja a p pontra kerül, m-szeres méretben.
static func rajzol(ci: CanvasItem, kulcs: String, p: Vector2, m: float = 1.0,
		szin: Color = Color.WHITE) -> void:
	_betolt()
	var e: Array = _elemek.get(kulcs, [])
	if _tex == null or e.size() < 6: return
	var k := m / _s
	var meret := Vector2(e[2], e[3]) * k
	var bal_fent := p - Vector2(e[4], e[5]) * k
	ci.draw_texture_rect_region(_tex, Rect2(bal_fent, meret),
		Rect2(e[0], e[1], e[2], e[3]), szin)

# Az évszakhoz (korszakhoz) illő változat. A tavasz és a tél sziklái,
# lelőhelyei külön készültek; nyáron és ősszel a tavaszit használjuk.
static func kulcs(fajta: String, kor: int, valtozat: int) -> String:
	var k := clampi(kor, 0, 3)
	var db := 2
	match fajta:
		"fa": db = 3
		"szikla":
			db = 4
			k = 3 if k == 3 else 0
		"kofejto", "aranyer":
			k = 3 if k == 3 else 0
	return "%s_%d_%d" % [fajta, k, posmod(valtozat, db)]
