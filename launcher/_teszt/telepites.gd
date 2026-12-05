extends "res://_teszt/_alap.gd"

# Telepítés és letöltés-ellenőrzés, hálózat nélkül:
#   – zip-slip: a célmappából kivezető bejegyzésű csomagot elutasítja, semmit nem ír ki
#   – „egyben” csere: .uj mappába bont, ellenőrzi a programot, régi → .regi, új → helyére; hiba esetén a régi marad
#   – futó játék (zárolt exe): nem frissít, érthető üzenet, a régi marad
#   – méret- és SHA-256-ellenőrzés, a SHA256SUMS.txt értelmezése, iskolai hálózat mód, szabad hely
#   – a fióktoken megújítása (401 után és lejárat előtt)
#   – asztali parancsikon (Windows): a jel csak akkor kész, ha a .lnk tényleg ott van
# Futtatás: _teszt/futtat.ps1 -csak telepites   (kapcsoló: -- --halozat-nelkul)

var L = null
var gyoker := ""

func _initialize() -> void:
	_orszem(180.0)
	_run.call_deferred()

func _zip(ut: String, fajlok: Dictionary) -> void:
	var z := ZIPPacker.new()
	z.open(ut)
	for nev in fajlok:
		z.start_file(str(nev))
		z.write_file(str(fajlok[nev]).to_utf8_buffer())
		z.close_file()
	z.close()

func _szoveg(ut: String) -> String:
	return FileAccess.get_file_as_string(ut) if FileAccess.file_exists(ut) else ""

func _run() -> void:
	if not _homokozo_rendben():
		_vege()
		return
	gyoker = ProjectSettings.globalize_path("user://telepites_proba")
	if DirAccess.dir_exists_absolute(gyoker): L_rm(gyoker)
	DirAccess.make_dir_recursive_absolute(gyoker)
	L = load("res://_teszt/_mock_keres.gd").new()
	L.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(L)
	await _kockak(5)

	_fej("1. Zip-slip: kivezető bejegyzések")
	var cel := gyoker.path_join("kibont")
	var gonosz := {"../kint.txt": "x", "a/../../kint2.txt": "x", "/abszolut.txt": "x", "C:/meghajto.txt": "x", "a\\..\\..\\kint3.txt": "x"}
	for nev in gonosz:
		var z := gyoker.path_join("gonosz.zip")
		_zip(z, {"jo/rendes.txt": "ok", nev: "rossz"})
		var zr := ZIPReader.new()
		zr.open(z)
		var bent := str(nev) in Array(zr.get_files())
		zr.close()
		var hiba: String = L._extract_zip(z, cel)
		_ell(hiba.contains("szabálytalan fájlnév") and not DirAccess.dir_exists_absolute(cel)
			and not FileAccess.file_exists(gyoker.path_join("kint.txt")) and not FileAccess.file_exists(gyoker.path_join("kint2.txt")),
			"„%s” (a zipben így: %s) → elutasítva, semmi nem íródott ki" % [nev, "igen" if bent else "NEM"])
	_ell(L._zip_cel("C:/a/b", "x/../y.txt", "y.txt") == "", "a levágott előtagban lévő „..” is elutasítás")
	_ell(L._zip_cel("C:/a/b", "pre/sub/y.txt", "sub/y.txt") == "C:/a/b/sub/y.txt", "rendes bejegyzés: a célmappán belül")
	var jo_zip := gyoker.path_join("jo.zip")
	_zip(jo_zip, {"jatek-v1/jatek.exe": "v1", "jatek-v1/adat/a.txt": "a"})
	_ell(L._extract_zip(jo_zip, cel) == "" and _szoveg(cel.path_join("adat/a.txt")) == "a", "rendes csomag: kibontva, a közös előtag levágva")
	L_rm(cel)

	_fej("2. Telepítés „egyben” (.uj → helyére, a régi .regi-n át)")
	L._load_game(0)                                  # Birodalom (marker: birodalom_launcher.marker)
	var marker: String = str(L.game()["marker"])
	L.install_dir = gyoker.path_join("Jatek")
	var dir: String = L.install_dir
	var h := ""
	var v1 := gyoker.path_join("v1.zip")
	_zip(v1, {"Jatek/jatek.exe": "v1", "Jatek/csak_v1.txt": "régi", "Jatek/adat.pck": "1"})
	h = L._install(v1)
	_ell(h == "" and _szoveg(dir.path_join("jatek.exe")) == "v1" and FileAccess.file_exists(dir.path_join(marker)),
		"első telepítés: a helyén, marker is van („%s”)" % h)
	var v2 := gyoker.path_join("v2.zip")
	_zip(v2, {"Jatek/jatek.exe": "v2", "Jatek/adat.pck": "2"})
	_ell(L._install(v2) == "" and _szoveg(dir.path_join("jatek.exe")) == "v2" and not FileAccess.file_exists(dir.path_join("csak_v1.txt"))
		and FileAccess.file_exists(dir.path_join(marker)), "frissítés: az új a helyén, a régi fájljai eltűntek")
	_ell(not DirAccess.dir_exists_absolute(dir + ".uj") and not DirAccess.dir_exists_absolute(dir + ".regi"), "nem maradt .uj / .regi mappa")
	var ures := gyoker.path_join("ures.zip")
	_zip(ures, {"Jatek/olvass.txt": "nincs program"})
	h = L._install(ures)
	_ell(h.contains("nincs meg a játék programja") and _szoveg(dir.path_join("jatek.exe")) == "v2" and not DirAccess.dir_exists_absolute(dir + ".uj"),
		"program nélküli csomag: elutasítva, a régi marad („%s”)" % h.left(60))
	var rossz := gyoker.path_join("rossz.zip")
	_zip(rossz, {"Jatek/jatek.exe": "v3", "Jatek/../../kint.txt": "x"})
	h = L._install(rossz)
	_ell(h.contains("szabálytalan") and _szoveg(dir.path_join("jatek.exe")) == "v2" and not DirAccess.dir_exists_absolute(dir + ".uj"),
		"zip-slip csomag: elutasítva, a régi marad")
	var nemzip := gyoker.path_join("nemzip.zip")
	var f := FileAccess.open(nemzip, FileAccess.WRITE)
	f.store_string("ez nem zip")
	f.close()
	_ell(L._install(nemzip) != "" and _szoveg(dir.path_join("jatek.exe")) == "v2", "sérült csomag: a régi marad")
	# félbeszakadt csere: a régi már .regi-n van, a helyén semmi → visszakerül, és a telepítés megy tovább
	DirAccess.rename_absolute(dir, dir + ".regi")
	_ell(L._install(v1) == "" and _szoveg(dir.path_join("jatek.exe")) == "v1" and not DirAccess.dir_exists_absolute(dir + ".regi"),
		"félbeszakadt csere maradványa: helyreállítva, majd frissítve")
	# idegen, nem üres mappa: nem nyúl hozzá
	var idegen := gyoker.path_join("Idegen")
	DirAccess.make_dir_recursive_absolute(idegen)
	f = FileAccess.open(idegen.path_join("sajat.txt"), FileAccess.WRITE)
	f.store_string("a játékos fájlja")
	f.close()
	L.install_dir = idegen
	_ell(L._install(v2).contains("nem az indító hozta létre") and _szoveg(idegen.path_join("sajat.txt")) == "a játékos fájlja",
		"idegen mappa: nem írja felül")
	L.install_dir = dir

	if OS.get_name() == "Windows":
		_fej("3. Fut a játék (zárolt exe): nem frissít")
		# egy valódi, futó program a telepítési mappából: a ping.exe másolata, néhány másodpercig fut
		var ping := OS.get_environment("SystemRoot").path_join("System32/PING.EXE")
		var exe := dir.path_join("jatek.exe")
		DirAccess.copy_absolute(ping, exe)
		var pid := OS.create_process(exe, ["-n", "15", "127.0.0.1"])
		await create_timer(0.8).timeout
		h = L._install(v2)
		_ell(h.contains("használatban") and FileAccess.file_exists(exe) and not DirAccess.dir_exists_absolute(dir + ".uj")
			and not DirAccess.dir_exists_absolute(dir + ".regi"), "érthető üzenet, a régi érintetlen: „%s”" % h.left(70))
		OS.kill(pid)
		await create_timer(0.8).timeout
		_ell(L._install(v2) == "" and _szoveg(exe) == "v2", "a játék bezárása után már frissít")

	_fej("4. Letöltés ellenőrzése: méret, SHA-256 (darabonként)")
	var nagy := gyoker.path_join("nagy.bin")
	var adat := PackedByteArray()
	adat.resize(3 * 1048576 + 12345)
	for i in range(0, adat.size(), 997): adat[i] = i % 251
	f = FileAccess.open(nagy, FileAccess.WRITE)
	f.store_buffer(adat)
	f.close()
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(adat)
	var sha := hc.finish().hex_encode()
	_ell(await L._letoltes_hiba(nagy, adat.size(), sha) == "", "jó méret, jó SHA-256: rendben")
	_ell(await L._letoltes_hiba(nagy, 0, sha.to_upper()) == "", "nagybetűs hash, ismeretlen méret: rendben")
	_ell(str(await L._letoltes_hiba(nagy, adat.size() + 1, "")).contains("hiányos"), "eltérő méret: hiba")
	_ell(str(await L._letoltes_hiba(nagy, adat.size(), "0".repeat(64))).contains("nem egyezik"), "eltérő SHA-256: hiba")
	_ell(await L._letoltes_hiba(nagy, 0, "") == "", "se méret, se hash: nincs mit nézni")
	var lista := "%s  Birodalom-windows.zip\n%s *mappa/ParthLauncher-windows.zip\nrossz sor\n" % [sha, "ab".repeat(32)]
	_ell(L._sha_a_listabol(lista, "Birodalom-windows.zip") == sha and L._sha_a_listabol(lista, "ParthLauncher-windows.zip") == "ab".repeat(32)
		and L._sha_a_listabol(lista, "nincs.zip") == "", "SHA256SUMS.txt: sorok, „*” jel, mappa, hiányzó név")
	_ell(L._sums_url([{"name": "x.zip"}, {"name": "SHA256SUMS.txt", "browser_download_url": "https://pelda/s"}]) == "https://pelda/s"
		and L._sums_url([{"name": "x.zip"}]) == "", "a melléklet megtalálása a kiadásban")

	_fej("5. Iskolai hálózat mód és szabad hely")
	L.insecure_tls = false
	var e: Dictionary = await L._letoltes_elokeszit("", "x.zip", 1000, [gyoker])
	_ell(str(e["hiba"]) == "" and str(e["sha"]) == "", "SHA256SUMS nélkül, normál módban: mehet, hash nélkül")
	L.insecure_tls = true
	e = await L._letoltes_elokeszit("", "x.zip", 1000, [gyoker])
	_ell(str(e["hiba"]) == "" and e.get("igazolatlan", false), "iskolai módban hash nélkül (régi kiadás): méret-ellenőrzéssel mehet, figyelmeztetéssel")
	e = await L._letoltes_elokeszit("", "x.zip", 1000, [gyoker], sha)
	_ell(str(e["hiba"]) == "" and str(e["sha"]) == sha, "iskolai módban ismert hash-sel: mehet")
	L.insecure_tls = false
	e = await L._letoltes_elokeszit("", "x.zip", 1 << 52, [gyoker])
	_ell(str(e["hiba"]).begins_with("Nincs elég szabad hely"), "óriási csomag: „%s”" % str(e["hiba"]).left(60))
	_ell(L._szabad_hely(gyoker.path_join("meg/nincs/ilyen")) > 0, "nem létező mappánál a szülő meghajtóját nézi")
	_ell(L._ido_szoveg(42.2) == "43 mp" and L._ido_szoveg(130) == "2 perc 10 mp" and L._ido_szoveg(3725) == "1 óra 2 perc",
		"hátralévő idő: %s / %s / %s" % [L._ido_szoveg(42.2), L._ido_szoveg(130), L._ido_szoveg(3725)])

	_fej("6. Fióktoken megújítása")
	L.acc_token = "AT-regi"
	L.acc_refresh_mem = "RT-1"
	L.acc_lejar = 0
	L.hivasok.clear()
	L.valaszok = [["dlc-access", 401, {"msg": "JWT expired"}],
		["grant_type=refresh_token", 200, {"access_token": "AT-uj", "refresh_token": "RT-2", "expires_in": 3600}],
		["dlc-access", 200, {"ok": true}]]
	var r: Array = await L._acc_call(HTTPClient.METHOD_POST, "/functions/v1/dlc-access", {}, L.acc_token)
	_ell(int(r[0]) == 200 and L.acc_token == "AT-uj" and L.hivasok.size() == 3 and str(L.hivasok[2]["token"]) == "AT-uj"
		and (L.hivasok[1]["body"] as Dictionary).get("refresh_token") == "RT-1", "401 → megújítás → újrapróbálás az új tokennel")
	_ell(L.acc_lejar > int(Time.get_unix_time_from_system()) + 3000, "a lejárat megjegyezve")
	L.hivasok.clear()
	L.acc_lejar = int(Time.get_unix_time_from_system()) + 10
	L.valaszok = [["grant_type=refresh_token", 200, {"access_token": "AT-3", "refresh_token": "RT-3", "expires_at": int(Time.get_unix_time_from_system()) + 3600}],
		["jatek-access", 200, {"games": {}}]]
	r = await L._acc_call(HTTPClient.METHOD_POST, "/functions/v1/jatek-access", {}, L.acc_token)
	_ell(int(r[0]) == 200 and str(L.hivasok[0]["path"]).contains("refresh_token") and str(L.hivasok[1]["token"]) == "AT-3",
		"lejárat előtt: előbb megújít, aztán az új tokennel kérdez")
	L.hivasok.clear()
	L.valaszok = [["jelenlet", 401, {}], ["grant_type=refresh_token", 400, {"error": "invalid_grant"}]]
	r = await L._acc_call(HTTPClient.METHOD_POST, "/functions/v1/jelenlet", {}, L.acc_token)
	_ell(int(r[0]) == 401 and L.hivasok.size() == 2, "sikertelen megújításnál a 401 marad, nincs végtelen próbálkozás")
	L.hivasok.clear()
	L.valaszok = [["login-nev", 401, {}]]
	r = await L._acc_call(HTTPClient.METHOD_POST, "/functions/v1/login-nev", {"nev": "x"})
	_ell(int(r[0]) == 401 and L.hivasok.size() == 1, "token nélküli kérésnél (belépés) nincs megújítás")
	_ell(L.varatlan.is_empty(), "minden kérésre volt előre megírt válasz (%s)" % str(L.varatlan))
	L.acc_token = ""
	L.acc_refresh_mem = ""
	L.cfg.set_value("account", "refresh_token", "")

	if OS.get_name() == "Windows":
		_fej("7. Asztali parancsikon (próba-asztalon)")
		var asztal := gyoker.path_join("Asztal")
		DirAccess.make_dir_recursive_absolute(asztal)
		L.proba_asztal = asztal.replace("/", "\\")
		L.installed_mode = "release"
		L.installed_version = "v1"
		var lnk := asztal.path_join("Birodalom.lnk")
		var kulcs := "parancsikon_birodalom"
		if L.cfg.has_section_key("state", kulcs): L.cfg.erase_section_key("state", kulcs)
		_ell(L._asztali_parancsikon("telepites") and FileAccess.file_exists(lnk) and str(L.cfg.get_value("state", kulcs, "")) == "2",
			"telepítéskor elkészül, a jel „2” (ellenőrizve)")
		DirAccess.remove_absolute(lnk)
		L._asztali_parancsikon("indulas")
		L._asztali_parancsikon("telepites")
		_ell(not FileAccess.file_exists(lnk), "a játékos által törölt parancsikont nem teszi vissza")
		L.cfg.set_value("state", kulcs, true)          # régebbi indító: ellenőrzés nélkül „kész”
		L._asztali_parancsikon("indulas")              # induláskor ezt hívja minden telepített játékra
		_ell(FileAccess.file_exists(lnk) and str(L.cfg.get_value("state", kulcs, "")) == "2", "a régi, ellenőrizetlen jelnél egyszer újra megpróbálja")
		DirAccess.remove_absolute(lnk)
		_ell(L._asztali_parancsikon("kezi") and FileAccess.file_exists(lnk), "a gombbal akkor is elkészül, ha törölték")
		L.proba_asztal = asztal.path_join("nincs_ilyen_mappa").replace("/", "\\")
		L.cfg.erase_section_key("state", kulcs)
		_ell(not L._asztali_parancsikon("telepites") and str(L.cfg.get_value("state", kulcs, "")) == "1", "ha nem sikerül, nem „kész” a jel (1 = megpróbálta)")
		_ell(L._parancsikon_feladat("indulas").is_empty() and not L._parancsikon_feladat("telepites").is_empty(),
			"sikertelen próba után induláskor nem erőlteti, telepítéskor újra próbálja")
		L.proba_asztal = ""

	L_rm(gyoker)
	_vege()

func L_rm(ut: String) -> void:
	if L != null: L._rm_tree_biztos(ut)
	else: _torol(ut)

func _torol(ut: String) -> void:
	var d := DirAccess.open(ut)
	if d == null: return
	for x in d.get_files(): DirAccess.remove_absolute(ut.path_join(x))
	for x in d.get_directories(): _torol(ut.path_join(x))
	DirAccess.remove_absolute(ut)
