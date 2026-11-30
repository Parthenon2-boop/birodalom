extends Node
## JÁTÉKIDŐ – a fiók játékideje (az admin felület mutatja). Autoload: Jatekido.
## Minden változatban mér (asztali, böngészős, telefonos), KIVÉVE ha a ParthLauncher indította: azt a launcher rejtett
## figyelője méri, és a „--launcher-meri” kapcsolóval jelzi – így semmi nem számít kétszer.
## Csak belépett fióknál: a szerver (`jelenlet` függvény) a fiók tokenjével nyit munkamenetet, és ad hozzá egy véletlen
## kulcsot; utána kb. percenként „beat”, háttérbe tételkor / kilépéskor „stop”. Ha SZUNET_MP-nél tovább nem jött jelzés
## (háttérbe tett lap / app, alvó gép), a szerver a munkamenetet a legutolsó jelzésnél lezárja, és újat nyit.
## A fiók: a játék saját Fiok autoloadja (ha van), a böngészős Heptarchiában a Net.fiok, különben a launcher által
## a játék adatmappájába írt fiok.json (ilyenkor a lejárt tokent itt újítjuk meg, és visszaírjuk).
## Ugyanez a fájl van minden Parthenon-játékban – csak a JATEK más.

const JATEK: = "birodalom"
const URL: = "https://gxvepswtairfqvosdcpb.supabase.co"
const ANON: = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imd4dmVwc3d0YWlyZnF2b3NkY3BiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODk4MzQyMzYsImV4cCI6MjEwNTQxMDIzNn0.9A86POfj49aRynE3rerz4nMbfds7xny6GLuRePpgSSI"
const FIOK: = "user://fiok.json"
const JELZES_MP: = 65.0     # a szerver 60 mp-en belüli ismétlést nem ír
const SZUNET_MP: = 180      # ennél hosszabb csend = a játék nem futott

var _sid: = 0
var _kulcs: = ""
var _t: = JELZES_MP - 5.0   # az első jelzés pár másodperccel indulás után
var _fut: = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _mer():
		set_process(false)


static func _mer() -> bool:
	if OS.has_feature("editor"):
		return false
	if OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios"):
		return true
	return not ("--launcher-meri" in OS.get_cmdline_user_args() or "--launcher-meri" in OS.get_cmdline_args())


func _token() -> String:
	var fiok: = get_node_or_null("/root/Fiok")
	if fiok != null and "token" in fiok:
		return str(fiok.get("token"))
	var net: = get_node_or_null("/root/Net")
	if OS.has_feature("web") and net != null and "fiok" in net:
		var wf: Variant = net.get("fiok")
		if wf is Object and wf.has_method("belepve") and wf.belepve():
			return str(wf.get("token"))
		return ""
	return str(_fiok_json().get("access_token", ""))


func _fiok_json() -> Dictionary:
	if not FileAccess.file_exists(FIOK):
		return { }
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIOK))
	return d if d is Dictionary else { }


func _process(delta: float) -> void:
	_t += delta
	if _t < JELZES_MP or _fut:
		return
	_t = 0.0
	if _sid > 0:
		_kuld({ "action": "beat", "sid": _sid, "key": _kulcs, "max_gap": SZUNET_MP }, "")
	else:
		var tok: = _token()
		if tok != "":
			_kuld({ "action": "start", "game": JATEK, "machine": OS.get_name() }, tok)


func _notification(what: int) -> void:
	if not is_processing():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _sid > 0:
			_kuld({ "action": "stop", "sid": _sid, "key": _kulcs, "max_gap": SZUNET_MP }, "")
		_sid = 0
		_kulcs = ""
		_t = JELZES_MP - 5.0    # visszatéréskor hamar új munkamenet


func _kuld(test: Dictionary, tok: String) -> void:
	var akcio: = str(test["action"])
	var r: = HTTPRequest.new()
	r.timeout = 20.0
	add_child(r)
	var fejek: = PackedStringArray(["apikey: " + ANON, "Content-Type: application/json"])
	if tok != "":
		fejek.append("Authorization: Bearer " + tok)
	if akcio != "stop":
		_fut = true
	r.request_completed.connect(func(_e: int, kod: int, _h: PackedStringArray, valasz: PackedByteArray) -> void:
		r.queue_free()
		if akcio == "stop":
			return
		_fut = false
		if akcio == "start" and kod == 401:
			_ujit()
			return
		var j: Variant = JSON.parse_string(valasz.get_string_from_utf8()) if valasz.size() > 0 else null
		if not (j is Dictionary):
			return
		if akcio == "start":
			if kod == 200 and int(j.get("sid", 0)) > 0 and str(j.get("key", "")) != "":
				_sid = int(j["sid"])
				_kulcs = str(j["key"])
		elif kod == 404 or j.get("ok", true) == false:
			_sid = 0     # lezárt / ismeretlen munkamenet: a következő körben újat nyitunk
			_kulcs = ""
		elif int(j.get("sid", 0)) > 0:
			_sid = int(j["sid"]))    # alvás után a szerver új munkamenetet adhat
	if r.request(URL + "/functions/v1/jelenlet", fejek, HTTPClient.METHOD_POST, JSON.stringify(test)) != OK:
		r.queue_free()
		if akcio != "stop":
			_fut = false


## Lejárt token a fiok.json-ban (ha a játéknak nincs saját Fiok autoloadja, ami megújítaná). A kiszolgáló minden
## megújításkor új frissítő kulcsot ad, ezért a frissítettet visszaírjuk, hogy a launcher és a játék többi része is lássa.
func _ujit() -> void:
	if get_node_or_null("/root/Fiok") != null or OS.has_feature("web"):
		return
	var d: = _fiok_json()
	var frissito: = str(d.get("refresh_token", ""))
	if frissito == "":
		return
	_fut = true
	var r: = HTTPRequest.new()
	r.timeout = 20.0
	add_child(r)
	r.request_completed.connect(func(_e: int, kod: int, _h: PackedStringArray, valasz: PackedByteArray) -> void:
		r.queue_free()
		_fut = false
		var j: Variant = JSON.parse_string(valasz.get_string_from_utf8()) if kod == 200 else null
		if not (j is Dictionary) or str(j.get("access_token", "")) == "":
			return
		var most: = _fiok_json()
		if str(most.get("refresh_token", "")) != frissito:
			return     # közben valaki más (launcher, felhő-mentés) már megújította
		most["access_token"] = str(j["access_token"])
		if str(j.get("refresh_token", "")) != "":
			most["refresh_token"] = str(j["refresh_token"])
		most["mentve"] = int(Time.get_unix_time_from_system())
		var f: = FileAccess.open(FIOK, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(most))
			f.close()
		_t = JELZES_MP - 2.0)
	if r.request(URL + "/auth/v1/token?grant_type=refresh_token",
			PackedStringArray(["apikey: " + ANON, "Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify({ "refresh_token": frissito })) != OK:
		r.queue_free()
		_fut = false
