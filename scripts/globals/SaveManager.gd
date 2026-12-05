extends Node

# Mentés és betöltés.
#
# A világot a MAGBÓL állítjuk vissza (ugyanaz a mag ugyanazt a tájat adja),
# erre kerül rá a mentett PÁLYAÁLLÁS: minden épület és egység (fajta, gazda,
# hely, életerő, építési készültség, képzési sor, veteránság), a felderített
# terület, a kalózvilág városai és a kamera helye. Mellette megmarad a
# játszma FAJTÁJA, az oldalak állapota (készlet, korszak, fejlesztések) és a
# küldetésmérők.
#
# Régen (1.0–1.1) a pálya nem őrződött meg: a „Folytatás” üres (csak a
# kezdő bázisokat tartalmazó) pályát rakott ki. Az ilyen régi mentések
# ugyanúgy betöltenek, mint eddig — a hiányzó „palya” kulcs a régi
# viselkedést adja.
#
# BIZTONSÁGOS ÍRÁS: előbb a save.json.tmp készül el és ellenőrizzük, aztán a
# régi mentés a save.json.bak-ba kerül, és csak ezután lép a helyére az új.
# Ha a fő fájl sérült, a betöltés a .bak-ra esik vissza. A felhőbe csak
# hibátlanul visszaolvasható mentés megy fel.

const SAVE_PATH := "user://save.json"
const VERSION := "1.2"

## Felhő-mentés: a mentés a fiókhoz kötve (scripts/globals/felho_mentes.gd). A ParthLauncherből,
## belépve indított játékban a mentés másik gépen is megvan; fiók nélkül (vagy fej nélküli
## futásban: önteszt) kimarad, a helyi mentés ugyanúgy működik.
const FelhoModul := preload("res://scripts/globals/felho_mentes.gd")
var felho: Node = null
var _felho_utoljara := 0

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		felho = FelhoModul.new()
		felho.name = "FelhoMentes"
		add_child(felho)
		_felho_utoljara = Time.get_ticks_msec()
		felho.indit("birodalom", "user://", ["json"], [], [SAVE_PATH.get_file()])

## Amikor a játék ablaka újra előtérbe kerül (legfeljebb percenként): hátha másik gépen mentettek
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and felho != null and Time.get_ticks_msec() - _felho_utoljara > 60000:
		_felho_utoljara = Time.get_ticks_msec()
		felho.szinkron()

## Mentés. Igazat ad, ha a helyi fájl hibátlanul elkészült (és visszaolvasható).
func save_game() -> bool:
	var data := {
		"version": VERSION,
		"start_age": GameState.start_age,
		"nation": GameState.nation,
		"diff": GameState.diff,
		"oldalak": GameState.oldalak,
		"t": GameState.t,
		"sim_mag": GameState.sim_mag,
		"en_id": GameState.en_id,
		# A JÁTSZMA FAJTÁJA. Enélkül a folytatás más játékot indít, mint
		# amit elmentettünk.
		"pirate": GameState.pirate,
		"tutorial": GameState.tutorial,
		"world_w": GameState.WORLD_W,
		"world_h": GameState.WORLD_H,
		# A táj is kell: ugyanaz a mag más tájtípussal más pályát ad.
		"map_type": GameState.map_type,
		"fame": GameState.fame,
		# Küldetésmérők és korlátozások — a hadjárat ezekből tudja, hol tart.
		"earned": GameState.earned,
		"kills": GameState.kills,
		"banned_buildings": GameState.banned_buildings,
		"hq_trains": GameState.hq_trains,
	}
	var main := get_tree().get_first_node_in_group("main") if is_inside_tree() else null
	if main != null and not GameState.net_client:
		data["palya"] = capture_palya(main)
	var szoveg := JSON.stringify(data, "\t")
	# Visszaolvasva is ép-e? Ha nem, semmit nem írunk felül és nem töltünk fel.
	var proba: Variant = JSON.parse_string(szoveg) if szoveg != "" else null
	if not (proba is Dictionary) or not (proba as Dictionary).has("version"):
		push_warning("[mentés] a mentés nem alakítható JSON-ná, kimarad")
		return false
	if not _write_atomic(szoveg): return false
	if felho != null: felho.feltolt(SAVE_PATH.get_file())
	return true

# --- Biztonságos írás ---

const TMP_PATH := SAVE_PATH + ".tmp"
const BAK_PATH := SAVE_PATH + ".bak"

func _write_atomic(szoveg: String) -> bool:
	var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null: return false
	f.store_string(szoveg)
	f.close()
	# Az ideiglenes fájlt visszaolvassuk: csak ép mentés léphet a régi helyére.
	if not (_read_json(TMP_PATH) is Dictionary):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
		return false
	var fo := ProjectSettings.globalize_path(SAVE_PATH)
	var tmp := ProjectSettings.globalize_path(TMP_PATH)
	var bak := ProjectSettings.globalize_path(BAK_PATH)
	# Az előző (ép) mentés a .bak-ba kerül. MÁSOLAT, nem áthelyezés: így a fő
	# fájl egy pillanatra sem hiányzik.
	if FileAccess.file_exists(SAVE_PATH) and _read_json(SAVE_PATH) is Dictionary:
		DirAccess.copy_absolute(fo, bak)
	var err := DirAccess.rename_absolute(tmp, fo)
	if err != OK:
		# Windowson az átnevezés nem mindig írja felül a meglévő fájlt.
		DirAccess.remove_absolute(fo)
		err = DirAccess.rename_absolute(tmp, fo)
	if err != OK:
		push_warning("[mentés] az átnevezés nem sikerült: %d" % err)
		return false
	return true

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return null
	var szoveg := f.get_as_text()
	f.close()
	# Példányon át: a sérült fájl nem szemetel hibaüzenetet a naplóba.
	var j := JSON.new()
	if j.parse(szoveg) != OK: return null
	return j.data

# A betöltéskor talált pályaállás: a Main._start_world veszi át (egyszer).
var pending_palya: Dictionary = {}

func take_pending_palya() -> Dictionary:
	var p := pending_palya
	pending_palya = {}
	return p

func load_game() -> bool:
	var data: Variant = _read_json(SAVE_PATH)
	if not (data is Dictionary):
		# Sérült vagy hiányzó fő fájl: az előző mentés.
		data = _read_json(BAK_PATH)
	if not (data is Dictionary): return false
	var d: Dictionary = data
	GameState.start_age = int(d.get("start_age", 0))
	GameState.nation    = str(d.get("nation", "hu"))
	GameState.diff      = int(d.get("diff", 0))
	GameState.t         = float(d.get("t", 0.0))
	GameState.sim_mag   = int(d.get("sim_mag", 0))
	GameState.pirate    = bool(d.get("pirate", false))
	GameState.tutorial  = bool(d.get("tutorial", false))
	GameState.fame      = float(d.get("fame", 0.0))
	GameState.kills     = int(d.get("kills", 0))
	GameState.earned    = _to_floats(d.get("earned", {}))
	GameState.banned_buildings = d.get("banned_buildings", [])
	GameState.hq_trains        = d.get("hq_trains", [])
	GameState.net_client = false
	GameState.replay_path = ""
	if d.has("map_type"):
		GameState.map_type = str(d["map_type"])
	elif GameState.pirate:
		GameState.map_type = "karib"
	# A pályaméret a fajtából következik. A régi (1.0-s) mentésekben nincs
	# benne, ezért onnan a kalóz-jelölőből számoljuk ki.
	var alap := GameState.WORLD_PIRATE if GameState.pirate else GameState.WORLD_BASE
	GameState.set_world_size(int(d.get("world_w", alap.x)),
		int(d.get("world_h", alap.y)))
	# A JSON sima Array-t ad vissza; a GameState.oldalak Array[Dictionary],
	# ezért elemenként kell átmásolni, különben típushiba lesz.
	GameState.oldalak.clear()
	for entry in d.get("oldalak", []):
		if entry is Dictionary:
			GameState.oldalak.append(_normalize_side(entry))
	GameState.en_id = clampi(int(d.get("en_id", 0)), 0,
		maxi(GameState.oldalak.size() - 1, 0))
	# Hálózati játszmából készült mentésnél a többi ember nincs itt: az ő
	# oldalukat a gép viszi tovább.
	for i in GameState.oldalak.size():
		var o: Dictionary = GameState.oldalak[i]
		o["helyi"] = i == GameState.en_id
		if i != GameState.en_id and str(o.get("tipus", "bot")) == "ember":
			o["tipus"] = "bot"
	var p: Variant = d.get("palya", {})
	pending_palya = p if p is Dictionary else {}
	return true

# A JSON minden számot float-ként olvas vissza, az indexeket int-té alakítjuk.
func _normalize_side(entry: Dictionary) -> Dictionary:
	var o := entry.duplicate(true)
	for key in ["i", "csapat", "age", "wave"]:
		if o.has(key): o[key] = int(o[key])
	for key in ["waveT", "rate"]:
		if o.has(key): o[key] = float(o[key])
	# A fejlesztések: a régi mentésekben csak három kulcs volt, azóta több
	# van. A hiányzókat nullára pótoljuk, hogy a régi mentés is betöltsön.
	var upg: Dictionary = Upgrades.fresh()
	if o.has("upg") and o["upg"] is Dictionary:
		for key in o["upg"]:
			upg[key] = int(o["upg"][key])
	o["upg"] = upg
	if o.has("res") and o["res"] is Dictionary:
		for key in o["res"]:
			o["res"][key] = float(o["res"][key])
	return o

func _to_floats(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in v: out[k] = float(v[k])
	return out

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BAK_PATH)

func delete_save() -> void:
	for p in [SAVE_PATH, BAK_PATH, TMP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if felho != null: felho.torol(SAVE_PATH.get_file())

# --- A PÁLYAÁLLÁS (1.2-től) ---
#
# Minden épület és egység egy-egy kis szótár. A helyreállítás a Main
# rendes spawn_building / spawn_unit útján megy, így az új bábu pontosan
# úgy jön létre, mint játék közben (csoportok, színek, hálózati azonosító).

func capture_palya(main: Node) -> Dictionary:
	var tree := main.get_tree()
	var epuletek: Array = []
	for b in tree.get_nodes_in_group("buildings"):
		if not is_instance_valid(b) or b.is_queued_for_deletion(): continue
		if not (b is Building) or b.hp <= 0.0: continue
		var e := {"t": b.tipus, "o": int(b.owner_id), "a": int(b.age),
			"x": b.global_position.x, "y": b.global_position.y,
			"hp": b.hp, "p": b.prog}
		if b.prog < 1.0: e["bt"] = b.build_time
		if b.maga_epul: e["me"] = true
		if not b.train_queue.is_empty(): e["q"] = b.train_queue.duplicate()
		epuletek.append(e)
	var egysegek: Array = []
	for u in tree.get_nodes_in_group("units"):
		if not is_instance_valid(u) or u.is_queued_for_deletion(): continue
		if not (u is Unit) or u.hp <= 0.0: continue
		var d := {"r": u.role, "o": int(u.owner_id), "a": int(u.age),
			"x": u.global_position.x, "y": u.global_position.y,
			"hp": u.hp, "n": int(u.nid)}
		if u.kills > 0: d["k"] = int(u.kills)
		if u.stance != Unit.STANCE_AGGRO: d["st"] = u.stance
		if u.aboard(): d["c"] = int(u.carrier.nid)
		egysegek.append(d)
	var p := {"epuletek": epuletek, "egysegek": egysegek}
	# A felderített terület: cellánként egy bájt, tömörítve.
	if main.fog != null and main.fog.has_method("explored_bytes"):
		var nyers: PackedByteArray = main.fog.explored_bytes()
		if not nyers.is_empty():
			p["kod"] = Marshalls.raw_to_base64(
				nyers.compress(FileAccess.COMPRESSION_DEFLATE))
			p["kod_n"] = nyers.size()
	if main.cities != null and is_instance_valid(main.cities):
		p["varosok"] = main.cities.varosok.duplicate(true)
	if main.camera != null:
		p["kamera"] = [main.camera.position.x, main.camera.position.y]
	return p

## A mentett bábuk kirakása a frissen generált világra. Igazat ad, ha volt
## mit kirakni (ilyenkor a kezdő bázis és a kezdősereg elmarad).
func restore_units(main: Node, p: Dictionary) -> bool:
	var epuletek: Array = p.get("epuletek", []) if p.get("epuletek") is Array else []
	var egysegek: Array = p.get("egysegek", []) if p.get("egysegek") is Array else []
	if epuletek.is_empty() and egysegek.is_empty(): return false
	var felek := GameState.oldalak.size()
	for e in epuletek:
		if not (e is Dictionary): continue
		var tipus := str(e.get("t", ""))
		var o := int(e.get("o", -1))
		if not (tipus in Building.TIPUS_ORDER) or o < 0 or o >= felek: continue
		var prog := clampf(float(e.get("p", 1.0)), 0.0, 1.0)
		var b: Node = main.spawn_building(tipus, o,
			Vector2(float(e.get("x", 0.0)), float(e.get("y", 0.0))), prog >= 1.0)
		if b == null: continue
		var kor := int(e.get("a", b.age))
		if kor != int(b.age):
			b.age = kor
			b.refresh_stats()
			b.refresh_art()
		if prog < 1.0:
			b.prog = prog
			b.build_time = float(e.get("bt", b.build_time))
		b.maga_epul = bool(e.get("me", false))
		b.hp = clampf(float(e.get("hp", b.max_hp)), 1.0, b.max_hp)
		var q: Variant = e.get("q", [])
		if q is Array and not (q as Array).is_empty():
			for role in q: b.train_queue.append(str(role))
			b.prod_tmr.wait_time = Building.train_time(o, str(b.train_queue[0]))
			b.prod_tmr.start()
		b.queue_redraw()
	var by_nid := {}
	var beszallok: Array = []
	for d in egysegek:
		if not (d is Dictionary): continue
		var role := str(d.get("r", ""))
		var o := int(d.get("o", -1))
		if not (role in Unit.ROLE_ORDER) or o < 0 or o >= felek: continue
		var u: Node = main.spawn_unit(role, o,
			Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0))),
			int(d.get("a", GameState.get_age(o))))
		if u == null: continue
		# Veteránság: az ölésszámból következik, csendben (üzenet nélkül).
		u.kills = int(d.get("k", 0))
		var rang: int = u.vet_rank()
		if rang != u.vet:
			u.vet = rang
			u._apply_stats()
		u.hp = clampf(float(d.get("hp", u.max_hp)), 1.0, u.max_hp)
		var st := str(d.get("st", Unit.STANCE_AGGRO))
		if st in Unit.STANCES: u.stance = st
		by_nid[int(d.get("n", 0))] = u
		if d.has("c"): beszallok.append([u, int(d["c"])])
		u.queue_redraw()
	# A hajó fedélzetén utazók visszaszállnak a hajójukra.
	for par in beszallok:
		var hajo: Node = by_nid.get(int(par[1]))
		if hajo != null and is_instance_valid(hajo):
			(par[0] as Node).board(hajo)
	return true

## A világ többi része: köd, városok, kamera. A rendszerek létrejötte UTÁN.
func restore_world(main: Node, p: Dictionary) -> void:
	if p.has("kod") and main.fog != null and main.fog.has_method("restore_explored"):
		var tomor := Marshalls.base64_to_raw(str(p["kod"]))
		var nyers := tomor.decompress(int(p.get("kod_n", 0)),
			FileAccess.COMPRESSION_DEFLATE)
		main.fog.restore_explored(nyers)
	var v: Variant = p.get("varosok", {})
	if v is Dictionary and main.cities != null and is_instance_valid(main.cities):
		var varosok: Dictionary = main.cities.varosok
		for kulcs in v:
			if not varosok.has(kulcs) or not (v[kulcs] is Dictionary): continue
			var cel: Dictionary = varosok[kulcs]
			for k in v[kulcs]:
				if not cel.has(k): continue
				var ertek: Variant = v[kulcs][k]
				# A JSON minden számot float-ként ad vissza.
				if cel[k] is int: cel[k] = int(ertek)
				elif cel[k] is bool: cel[k] = bool(ertek)
				else: cel[k] = ertek
	var kam: Variant = p.get("kamera", [])
	if kam is Array and (kam as Array).size() == 2 and main.camera != null:
		main.camera.position = Vector2(float(kam[0]), float(kam[1]))
		main.camera.reset_smoothing()
