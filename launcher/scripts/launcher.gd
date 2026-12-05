extends Control

# ParthLauncher  —  Birodalom és Heptarchia egy programban
#
# Mindkét játékot a GitHubról szedi, mindig a legfrissebb változatot, majd elindítja.
# A két játék KÜLÖN tárolóból jön, külön mappába telepszik, és külön változatszáma van;
# a fenti két gombbal lehet köztük váltani.
#
# Két üzemmódot ismer, és magától választ közülük:
#   „release”  – ha a tárolóban van kiadás (Release) .zip melléklettel: az exportált játékot
#                tölti le, és a benne lévő .exe-t indítja. Ilyenkor nem kell Godot a gépre.
#   „source”   – ha nincs kiadás: a megadott ág legfrissebb állapotát tölti le (forrás),
#                és a helyben telepített Godot szerkesztővel indítja.
#
# Beállítások: user://ParthLauncher.cfg (mappák, proxy; a tárolók be vannak égetve).

const S := preload("res://scripts/style.gd")
const Backdrop := preload("res://scripts/backdrop.gd")

# ── A KÉT JÁTÉK ───────────────────────────────────────────────────
# Ide van „beégetve”, honnan tölt az indító: a többi gépen semmit nem kell
# beállítani, és bejelentkezni sem kell (nyilvános tárolóból, névtelenül).
# Felülírható az indító mellé tett repo.txt fájllal, soronként:
#     birodalom=felhasznalonev/tarolonev
#     heptarchia=felhasznalonev/tarolonev@ag
const GAMES := [
	{
		"key": "birodalom",
		"name": "BIRODALOM",
		"sub": "Valós idejű stratégia,  1400 – 1945",
		"owner": "Parthenon2-boop",
		"repo": "birodalom",
		"branch": "main",
		"dir": "Birodalom",
		"marker": "birodalom_launcher.marker",
		# Maga az indító EBBŐL a tárolóból frissíti önmagát (itt a forrása).
		"home": true,
	},
	{
		"key": "heptarchia",
		"name": "HEPTARCHIA",
		"sub": "Angolszász nagystratégia,  790-től",
		"owner": "Parthenon2-boop",
		"repo": "heptarchia",
		"branch": "main",
		"dir": "Heptarchia",
		"marker": "heptarchia_launcher.marker",
		"home": false,
	},
	{
		"key": "kard_es_magia",
		"name": "KARD ÉS MÁGIA",
		"label": "Kard és Mágia",           # a listában és a feliratokban így jelenik meg
		"sub": "Roguelike kaland  ·  Katakombák rejtelmei",
		"owner": "Parthenon2-boop",
		"repo": "kard-es-magia",
		"branch": "main",
		"dir": "KardEsMagia",
		"marker": "kard_es_magia_launcher.marker",
		"home": false,
	},
	{
		"key": "tollas_vegzet",
		"name": "ÁLLATI BALHÉ",
		"label": "Állati Balhé",
		"sub": "Állatos kártyacsata  ·  2–4 játékos, online is",
		"owner": "Parthenon2-boop",
		"repo": "tollas-vegzet",
		"branch": "main",
		"dir": "AllatiBalhe",
		"regi_dir": "TollasVegzet",       # a régi név: az ott lévő telepítést induláskor átnevezzük (_regi_mappa_atnevez)
		"marker": "tollas_vegzet_launcher.marker",
		"home": false,
	},
	{
		"key": "ebenkarika",
		"name": "ÉBENKARIKA",
		"label": "Ébenkarika",
		"sub": "Rejtett árulós kártyajáték  ·  4–7 játékos, online is",
		"owner": "Parthenon2-boop",
		"repo": "ebenkarika",
		"branch": "main",
		"dir": "Ebenkarika",
		"marker": "ebenkarika_launcher.marker",
		"home": false,
	},	{
		"key": "rumos_kocka",
		"name": "RUMOS KOCKA",
		"label": "Rumos Kocka",
		"sub": "Kalózos kockajáték  ·  2–6 játékos, online is",
		"owner": "Parthenon2-boop",
		"repo": "rumos-kocka",
		"branch": "main",
		"dir": "RumosKocka",
		"marker": "rumos_kocka_launcher.marker",
		"home": false,
	},
	{
		"key": "rubicon",
		"name": "RUBICON",
		"label": "Rubicon",
		"sub": "Rejtett szerepes politikai játék  ·  5–10 játékos, online is",
		"owner": "Parthenon2-boop",
		"repo": "rubicon",
		"branch": "main",
		"dir": "Rubicon",
		"marker": "rubicon_launcher.marker",
		"home": false,
	},
	{
		"key": "egi_fosztogatok",
		"name": "ÉGI FOSZTOGATÓK",
		"label": "Égi Fosztogatók",
		"sub": "Űrkalóz-rablós lapjáték  ·  2–6 játékos, online is",
		"owner": "Parthenon2-boop",
		"repo": "egi-fosztogatok",
		"branch": "main",
		"dir": "EgiFosztogatok",
		"marker": "egi_fosztogatok_launcher.marker",
		"home": false,
	},
	{
		"key": "merjuk_meg",
		"name": "MÉRJÜK MEG!",
		"label": "Mérjük Meg!",
		"sub": "Becslős kvízműsor  ·  3–8 játékos, online is",
		"owner": "Parthenon2-boop",
		"repo": "merjuk-meg",
		"branch": "main",
		"dir": "MerjukMeg",
		"marker": "merjuk_meg_launcher.marker",
		"home": false,
	},
	# ── Fejlesztés alatt álló, TITKOS játékok ──
	# Csak admin fióknak látszanak: a listát és a letöltési linket a jatek-access szerverfüggvény adja
	# (a tárolójuk privát, a GitHubról névtelenül nem tölthetők le). Windowsra és macOS-re is készülnek.
	{
		"key": "antiquitas",
		"name": "ANTIQUITAS",
		"sub": "Ókori nagystratégia,  i.e. 3000 – i.sz. 793  ·  fejlesztés alatt",
		"owner": "Parthenon2-boop",
		"repo": "antiquitas",
		"branch": "main",
		"dir": "Antiquitas",
		"marker": "antiquitas_launcher.marker",
		"home": false,
		"titkos": true,
	},
	{
		"key": "saecula",
		"name": "SAECULA",
		"sub": "Világtörténeti nagystratégia,  1066 – 1989  ·  fejlesztés alatt",
		"owner": "Parthenon2-boop",
		"repo": "saecula",
		"branch": "main",
		"dir": "Saecula",
		"marker": "saecula_launcher.marker",
		"home": false,
		"titkos": true,
	},
	{
		"key": "templomos",
		"name": "TEMPLOMOS",
		"label": "Templomos",
		"sub": "Akciójáték: a rend a Vaskorona ellen  ·  fejlesztés alatt",
		"owner": "Parthenon2-boop",
		"repo": "templomos",
		"branch": "main",
		"dir": "Templomos",
		"marker": "templomos_launcher.marker",
		"home": false,
		"titkos": true,
	},
	{
		"key": "parthai",
		"name": "PARTHAI",
		"label": "ParthAI",
		"sub": "Saját mesterséges intelligencia a gépen  ·  csevegés, házi feladat, programozás",
		"owner": "Parthenon2-boop",
		"repo": "parthai",
		"branch": "main",
		"dir": "ParthAI",
		"marker": "parthai_launcher.marker",
		"home": false,
		"titkos": true,
	},
]

# A játék megjelenő neve (pl. „Kard és Mágia”, nem „Kard És Mágia”)
static func _label_of(g: Dictionary) -> String:
	return str(g.get("label", str(g["name"]).capitalize()))

# ── MEGVÁSÁROLHATÓ KIEGÉSZÍTŐK (DLC) ─────────────────────────────
# Játékonként (a GAMES kulcsa szerint). A vevő a Gumroadon fizet, e-mailben licenckulcsot kap,
# azt itt a fiókjához köti (claim-license). A csomagok egy PRIVÁT tárolóban vannak: a letöltési
# linket és a játéknak szóló aláírt igazolást a dlc-access szerverfüggvény adja (lásd _acc_dlc_access);
# a csomag (<key>.zip) a játék saját adatmappájába kerül (…/app_userdata/<user_dir>/dlc/), a játék
# induláskor onnan tölti be – így a játék frissítése (a telepítési mappa cseréje) nem törli.
#   gumroad_product_id – a Gumroad termék azonosítója (a termék oldalán: Content → License key)
#   store_url          – a vásárlási oldal (pl. https://valaki.gumroad.com/l/skandinavia)
#   game_id            – a játék saját beállításfájljában ([dlc] szakasz) ezzel a névvel kapcsolható ki-be
# A legújabb kiadás címkéjét is a szerver adja (ParthLauncher.cfg [dlc:<key>] version: a letöltötté).
const DLCS := {
	"heptarchia": [
		{
			"key": "skandinavia",
			"name": "Skandinávia",
			"desc": "Dánia, Norvégia, Svédek, Izland és Grönland – öt új nép, kibővített térkép, saját események.",
			"price": "4 $",
			"user_dir": "Heptarchia",
			"game_id": "scandinavia",      # a kiegészítő azonosítója a játékban (settings.cfg [dlc])
			"gumroad_product_id": "bpMjj0INnbiEv1kf1hglPg==",
			"store_url": "https://parthenon62.gumroad.com/l/ltsalt",
		},
		{
			"key": "vikingek",
			"name": "A vikingek kora",
			"desc": "Vezesd a nagy portyákat: Lindisfarne, Dorestad, Sevilla, Párizs feldúlása – egészen Normandia megszerzéséig.",
			"price": "3 $",
			"user_dir": "Heptarchia",
			"game_id": "vikings",
			"gumroad_product_id": "3q90_eqTWf2lvTKEkkEr8Q==",
			"store_url": "https://parthenon62.gumroad.com/l/fxtisw",
		},
		{
			"key": "vallas",
			"name": "Hit és egyház",
			"desc": "Minden népnek saját vallása és tanfája: Canterbury, Szent Dávid, Columba, Patrik egyháza, Odin, Thor és Frey hite.",
			"price": "3 $",
			"user_dir": "Heptarchia",
			"game_id": "religion",
			"gumroad_product_id": "DzryuhWncOHx3Pq0IRIP8g==",
			"store_url": "https://parthenon62.gumroad.com/l/iwqkt",
		},
		{
			"key": "varegok",
			"name": "A varégok útja",
			"desc": "Keletre kibővített térkép: Novgorod, Kijev, Miklagarðr. A Rusz és Bizánc, expedíciók a Volgán és a Dnyeperen, a Varangi Gárda.",
			"price": "5 $",
			"user_dir": "Heptarchia",
			"game_id": "varangians",
			"gumroad_product_id": "lKinUakqfvjYPDG8EnuTbA==",
			"store_url": "https://parthenon62.gumroad.com/l/jrzwus",
		},
	],
}
const GUMROAD_VERIFY := "https://api.gumroad.com/v2/licenses/verify"

# ── Fiókok (Supabase) ─────────────────────────────────────────────
# Ha be van állítva, a megvásárolt kiegészítők a fiókhoz kötődnek: regisztráció / belépés után bármelyik gépen
# megjelennek. A Gumroad minden vásárlásnál értesíti a szervert (a vevő e-mail-címével), a „Van kulcsom” pedig
# a kulcsot a bejelentkezett fiókhoz köti. A szerver kódja: server/supabase (séma és két függvény).
# Üresen hagyva a launcher a régi, gépenkénti licenckulcsos módon működik.
const ACCOUNT_URL := "https://gxvepswtairfqvosdcpb.supabase.co"          # a Supabase-projekt címe, pl. https://abcdefgh.supabase.co
const ACCOUNT_ANON_KEY := "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imd4dmVwc3d0YWlyZnF2b3NkY3BiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODk4MzQyMzYsImV4cCI6MjEwNTQxMDIzNn0.9A86POfj49aRynE3rerz4nMbfds7xny6GLuRePpgSSI"     # a projekt nyilvános (anon / publishable) kulcsa – nem titok
const ACCOUNT_RESET_PAGE := "https://parthlauncher.hu/fiok.html"   # itt adható meg az új jelszó
const ACC_LICENSE := "account"  # a fiókból jövő jogosultság jele a ParthLauncher.cfg-ben

# Az indító saját változata. Ha a „home” tárolóban lévő launcher/VERSION.txt ennél
# nagyobb, az indító letölti és kicseréli önmagát, majd újraindul.
# Ha az indítón változtatsz: növeld itt is és a launcher/VERSION.txt fájlban is!
const LAUNCHER_BUILD := 67
const VERSION_FILE := "launcher/VERSION.txt"

const CFG_PATH := "user://ParthLauncher.cfg"
const LAUNCHER_ZIP_TMP := "user://indito_update.zip"
const LAUNCHER_STAGE := "user://uj_indito"       # ide csomagoljuk ki az új indítót
const API := "https://api.github.com"
const HEADERS := ["User-Agent: ParthLauncher", "Accept: application/vnd.github+json"]

var cfg := ConfigFile.new()
var game_idx: int = 0                # melyik játék van kiválasztva
var repo_owner: String = ""          # a KIVÁLASZTOTT játék tárolója
var repo: String = ""
var branch: String = "main"
var install_dir: String = ""
var installed_version: String = ""
var installed_mode: String = ""
var godot_exe: String = ""           # közös: forrás módhoz
var auto_update: bool = true         # induláskor magától letölti az újat
var auto_play: bool = false          # frissítés után magától el is indítja a játékot
# Iskolai / céges hálózatokhoz: proxy és a tanúsítvány-ellenőrzés kikapcsolása
var proxy_host: String = ""
var proxy_port: int = 0
var insecure_tls: bool = false

var remote := {}          # {"mode", "version", "url", "notes", "date", "size"}
var busy := false
# CSAK a „home” (Birodalom) kiadásából való indító-csomag kerülhet ide: az
# indító sosem cserélheti ki magát a másik játék saját indítójával.
var home_launcher_asset := {}
var launcher_update := 0             # az elérhető újabb indító-változat (0 = nincs)
var _home_check_running := false

# MINDKÉT JÁTÉK ELÉRHETŐ VÁLTOZATA — hogy a fülön mindig lássad, hol tart a
# másik játék is, ne csak az, amelyiket épp nézed. Induláskor a legutóbb
# látott számot mutatjuk (a beállításfájlból), és a háttérben frissítjük.
# A telepítettet is itt tartjuk számon, hogy a fülön kiderüljön, van-e újabb.
var latest_ver := {}                 # játékkulcs -> a GitHubon lévő változat
var _sweep_sor: Array = []           # a még lekérdezendő játékok kulcsai
var http_info: HTTPRequest           # a fülek verzióihoz (a letöltéstől külön)

var http: HTTPRequest
var _ui: Control                     # a bőrváltáskor újraépülő felület
var _import_thread: Thread
var _repo_file := {}                 # a repo.txt felülírásai: kulcs -> {owner, repo, branch}
var game_btns: Array[Button] = []
var lbl_game: Label
var lbl_installed: Label
var lbl_latest: Label
var lbl_status: Label
var txt_notes: RichTextLabel
var bar: ProgressBar
var lbl_bar: Label
var btn_check: Button
var btn_main: Button
var btn_torol: Button                # „Játék törlése”: csak ha van mit törölni
var btn_ikon: Button                 # „Parancsikon az asztalra”: Windowson, telepített játéknál
var settings: PopupPanel
var set_fields := {}
var chk_auto: CheckBox
var chk_play: CheckBox
# Kiegészítők
var dlc_box: VBoxContainer           # a kiválasztott játék kiegészítő-kártyái (a „Kiegészítők” ablakban)
var dlc_scroll: ScrollContainer      # csak akkor görget, ha a kártyák nem férnek ki az ablakban
var dlc_popup: PopupPanel            # a „Kiegészítők” ablak (a fejléc gombjáról)
var dlc_pop_title: Label
var dlc_pop_status: Label            # a kiegészítő-műveletek visszajelzése az ablakon belül
var btn_dlc: Button                  # fejléc: „Kiegészítők (1/4)”
var btn_code: Button                 # fejléc: „Kód beváltása”
var lic_found := {}                  # a kódbeváltás talált kiegészítője
var http_dlc: HTTPRequest            # licencellenőrzés és a csomag letöltése (a játék letöltésétől külön)
var dlc_busy := false
var license_popup: PopupPanel
var lic_edit: LineEdit
var lic_status: Label
var lic_title: Label
var lic_dlc := {}                    # melyik kiegészítő kulcsát váltják be
# Újdonságok (a kiegészítők fölött): a kiválasztott játék legutóbbi frissítései röviden
const NEWS_FILE := "docs/hirek.json"  # a „home” tárolóban; ugyanez a weboldal hírfolyama
const NEWS_MAX := 5                  # ennyi bejegyzés látszik (a kiegészítők saját ablakban vannak, van hely)
var news_box: VBoxContainer
var _main_box: VBoxContainer         # a felület fő oszlopa: ebből látszik, mennyi hely maradt
var _news: Array = []                # a legutóbb letöltött hírek (a beállításfájlban is)
var _news_seen := {}                 # játékkulcs -> a legutóbbi indításkor már látott legfrissebb dátum

# MacBookon (Retina-kijelzőn) az 1100×720-as ablak túl kicsi: 2,5-szeresére nagyítjuk. A tartalom az
# ablakkal együtt nyúlik (stretch: canvas_items), így minden arányosan nagyobb lesz. Ha a képernyő
# ennyit nem enged, akkora, amekkora kifér (a képernyő 94%-a), és középre kerül. Kis kijelzőn
# (bármely rendszeren) ugyanígy kicsinyítjük, hogy az ablak ne lógjon ki a képernyőről.
const MAC_NAGYITAS := 2.5

func _mac_nagyitas() -> void:
	if DisplayServer.get_name() == "headless": return
	# (--mac-proba: más gépen is kipróbálható)
	var mac := OS.get_name() == "macOS" or "--mac-proba" in OS.get_cmdline_user_args()
	var w := get_window()
	var alap := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 1100),
		ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	var hely := Vector2(DisplayServer.screen_get_usable_rect(w.current_screen).size)
	var kifer := minf(hely.x * 0.94 / alap.x, hely.y * 0.94 / alap.y)
	# Macen nagyítunk; máshol csak akkor nyúlunk hozzá, ha az ablak nem fér ki (pl. 1024×768-as kijelző):
	# ilyenkor arányosan kisebb lesz, a tartalom vele együtt zsugorodik
	var k := minf(MAC_NAGYITAS, kifer) if mac else minf(1.0, kifer)
	if is_equal_approx(k, 1.0) or (mac and k < 1.0): return
	w.size = Vector2i((alap * k).round())
	w.move_to_center()

# Középkori egérmutató (mint a Heptarchiában): bronz-arany nyíl, kattintható helyen kard.
func _kurzor_beallit() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mag: int = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()).y
	var meret: int = 64 if mag >= 2000 else (48 if mag >= 1400 else 32)
	var hot := Vector2(meret / 32.0, meret / 32.0)
	Input.set_custom_mouse_cursor(load("res://assets/kurzor/nyil_%d.png" % meret), Input.CURSOR_ARROW, hot)
	Input.set_custom_mouse_cursor(load("res://assets/kurzor/kard_%d.png" % meret), Input.CURSOR_POINTING_HAND, hot)

func _ready() -> void:
	if _relaunch_without_console(): return
	_mac_nagyitas()
	_kurzor_beallit()
	_repo_file = _read_repo_file()
	cfg.load(CFG_PATH)
	_load_common()
	game_idx = clampi(int(cfg.get_value("state", "game", 0)), 0, GAMES.size() - 1)
	# titkos játékkal nem indulunk: az csak akkor jelenik meg, ha a szerver admin fióknak ismeri el
	if bool(GAMES[game_idx].get("titkos", false)): game_idx = 0
	_parancsikonok_a_telepitettekhez()
	_load_game(game_idx)
	_apply_skin()                 # a kiválasztott játék stílusa + felület
	http = HTTPRequest.new()
	# nincs teljes időkorlát: egy 130 MB-os játék lassú hálózaton percekig is jöhet. Helyette a
	# _process figyeli, és csak akkor szakítja meg, ha LETOLTES_ELAKAD másodpercig nem jön adat.
	http.timeout = 0.0
	add_child(http)
	http_info = HTTPRequest.new()
	http_info.timeout = 30.0
	add_child(http_info)
	http_dlc = HTTPRequest.new()
	http_dlc.timeout = 120.0
	add_child(http_dlc)
	_apply_net_settings()
	_dlc_egyeztet()               # hálózat nélkül is: a telepített csomagok a legutóbb ismert jogokhoz igazodnak
	_refresh_dlc()
	# képkészítéshez: hálózat nélkül (nem keres frissítést, nem tölt le semmit)
	if "--halozat-nelkul" in OS.get_cmdline_user_args():
		_refresh_labels()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shot="): _capture_after(a.substr(7))
			if a == "--dlc-ablak": get_tree().create_timer(1.5).timeout.connect(_open_dlc_popup)
			if a == "--kod-ablak": get_tree().create_timer(1.5).timeout.connect(func(): _open_license({}))
			if a.begins_with("--fiok-ablak"): get_tree().create_timer(1.5).timeout.connect(func():
				_open_account()
				if a.contains("="):
					# képhez: a kijelentkezett nézet a megadott állapotban (a belépést nem érinti)
					acc_login_box.visible = true
					acc_out_box.visible = false
					_acc_mod_valt(a.get_slice("=", 1))
					acc_popup.reset_size())
		return
	# ellenőrzéshez: --jatek=<kulcs> (pl. rumos_kocka) – ezt a játékot választja ki induláskor
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--jatek="):
			for i in GAMES.size():
				if str(GAMES[i]["key"]) == a.get_slice("=", 1):
					_switch_game(i)
	_restore_owned_dlcs()
	if _acc_enabled(): _acc_refresh()
	_refresh_labels()
	_show_notes(str(game()["key"]))   # a legutóbb látott leírás azonnal
	check_latest()
	_sweep_versions()             # mindkét játék változata a fülre
	_fetch_news()                 # az újdonságok a kiegészítők fölé
	# Ellenőrzéshez:  ParthLauncher -- --shot=<utvonal.png>
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): _capture_after(a.substr(7))
		# a képhez a Kiegészítők / Kód beváltása ablak is megnyitható
		if a == "--dlc-ablak": get_tree().create_timer(1.5).timeout.connect(_open_dlc_popup)
		if a == "--kod-ablak": get_tree().create_timer(1.5).timeout.connect(func(): _open_license({}))

# Ha az indító parancssorból indult – főleg egy régebbi frissítő szkriptből, amely „start”-tal futott, ezért
# az ablaka a szkript után is nyitva marad –, a játék kimenete is oda kerülne. Ilyenkor bezárjuk a
# frissítő ablakát, és az Intézővel újraindítjuk magunkat ablak nélkül.
# (Jelek: a frissítő szkript még megvan, vagy a parancssor PROMPT változója öröklődött.)
func _relaunch_without_console() -> bool:
	if OS.get_name() != "Windows" or OS.has_feature("editor"): return false
	var swap_bat := ProjectSettings.globalize_path("user://frissites.bat").replace("/", "\\")
	# A régi frissítő parancssora (cmd /K) magától sosem zárulna be, és a szkriptfájl addigra már törölve
	# lehet – ezért MINDEN indításkor megkeressük a parancssorát (benne van a „frissites.bat” név), és
	# rejtve leállítjuk. Kódolva adjuk át (UTF-16LE, base64), így az idézőjelek nem sérülnek.
	var ps := "Start-Sleep -Seconds 1; Get-CimInstance Win32_Process -Filter \"Name='cmd.exe'\" | " \
		+ "Where-Object { $_.CommandLine -like '*frissites.bat*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; " \
		+ "Remove-Item -LiteralPath '" + swap_bat + "' -Force -ErrorAction SilentlyContinue"
	var encoded := Marshalls.raw_to_base64(ps.to_utf16_buffer())
	OS.create_process("powershell.exe", ["-NoProfile", "-WindowStyle", "Hidden", "-EncodedCommand", encoded], false)
	if not OS.has_environment("PROMPT"): return false
	if "--no-relaunch" in OS.get_cmdline_user_args(): return false
	# biztosíték: ha az imént már újraindultunk (és a PROMPT mégis megvan), nem próbáljuk újra
	var mark := "user://ujraindulas.txt"
	var now := int(Time.get_unix_time_from_system())
	if FileAccess.file_exists(mark) and now - int(FileAccess.get_file_as_string(mark)) < 20:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(mark))
		return false
	_write_text(mark, str(now))
	OS.create_process("explorer.exe", [OS.get_executable_path().replace("/", "\\")])
	get_tree().quit()
	return true

func _capture_after(path: String) -> void:
	for _i in range(180):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("képernyőkép:", path)
	get_tree().quit()
	# Az indító a saját frissítését a játéktól függetlenül nézi meg, hogy
	# akkor is naprakész legyen, ha épp a másik játék fülén állunk.
	_check_home_launcher()

# A felület a KIVÁLASZTOTT JÁTÉK stílusát veszi föl: a Birodalom sötétbarna-
# arany felületét, a Heptarchia pergamen-bőr indítóját. A bőr színei és betűi
# a témába és a rajzolt háttérbe is beépülnek, ezért váltáskor a felületet
# újra kell építeni.
func _apply_skin() -> void:
	S.set_skin(str(game()["key"]))
	theme = S.build_theme()
	if _ui != null and is_instance_valid(_ui):
		_ui.queue_free()
		_ui = null
	_build_ui()

func game() -> Dictionary:
	return GAMES[clampi(game_idx, 0, GAMES.size() - 1)]

# ── Beállítások ───────────────────────────────────────────────

func _load_common() -> void:
	# A legutóbb LÁTOTT változatok: így a fülön rögtön ott a szám, még mielőtt
	# a GitHub válaszolna (és akkor is, ha épp nincs hálózat).
	latest_ver.clear()
	for g in GAMES:
		var k := str(g["key"])
		var v := str(cfg.get_value("latest", k, ""))
		if v != "": latest_ver[k] = v
	auto_update = bool(cfg.get_value("state", "auto_update", true))
	auto_play = bool(cfg.get_value("state", "auto_play", false))
	insecure_tls = bool(cfg.get_value("net", "insecure_tls", false))
	var proxy := str(cfg.get_value("net", "proxy", ""))
	if proxy == "": proxy = _detect_system_proxy()
	_set_proxy(proxy)
	godot_exe = str(cfg.get_value("paths", "godot_exe", ""))
	if godot_exe == "" or not FileAccess.file_exists(godot_exe):
		godot_exe = _find_godot()

# Egy játék tárolója: 1. beégetett alapérték, 2. repo.txt, 3. mentett beállítás.
func _repo_of(g: Dictionary) -> Array:
	var key := str(g["key"])
	var built_in := {"owner": str(g["owner"]), "repo": str(g["repo"]), "branch": str(g["branch"])}
	if _repo_file.has(key):
		built_in.merge(_repo_file[key] as Dictionary, true)
	return [
		str(cfg.get_value("repo:" + key, "owner", built_in["owner"])),
		str(cfg.get_value("repo:" + key, "name", built_in["repo"])),
		str(cfg.get_value("repo:" + key, "branch", built_in["branch"])),
	]

# A kiválasztott játék saját adatai (tároló, mappa, telepített változat).
func _load_game(idx: int) -> void:
	game_idx = clampi(idx, 0, GAMES.size() - 1)
	var g := game()
	var key := str(g["key"])
	var rr := _repo_of(g)
	repo_owner = str(rr[0])
	repo = str(rr[1])
	branch = str(rr[2])
	install_dir = str(cfg.get_value("paths:" + key, "install_dir", _default_install_dir()))
	_regi_mappa_atnevez(g, key)
	installed_version = str(cfg.get_value("state:" + key, "version", ""))
	installed_mode = str(cfg.get_value("state:" + key, "mode", ""))
	remote = {}
	# A launcher_update NEM nullázódik: az indító frissítése a játéktól
	# független, és váltás után is érvényes marad.

func _save_cfg() -> void:
	var key := str(game()["key"])
	cfg.set_value("state", "game", game_idx)
	cfg.set_value("repo:" + key, "owner", repo_owner)
	cfg.set_value("repo:" + key, "name", repo)
	cfg.set_value("repo:" + key, "branch", branch)
	cfg.set_value("paths:" + key, "install_dir", install_dir)
	cfg.set_value("state:" + key, "version", installed_version)
	cfg.set_value("state:" + key, "mode", installed_mode)
	cfg.set_value("paths", "godot_exe", godot_exe)
	cfg.set_value("state", "auto_update", auto_update)
	cfg.set_value("state", "auto_play", auto_play)
	cfg.set_value("net", "proxy", proxy_text())
	cfg.set_value("net", "insecure_tls", insecure_tls)
	for k in latest_ver:
		cfg.set_value("latest", str(k), str(latest_ver[k]))
	cfg.save(CFG_PATH)

# ── Hálózati beállítások (proxy, tanúsítvány) ─────────────────

func proxy_text() -> String:
	return "%s:%d" % [proxy_host, proxy_port] if proxy_host != "" else ""

func _set_proxy(text: String) -> void:
	proxy_host = ""
	proxy_port = 0
	var t := text.strip_edges().trim_prefix("http://").trim_prefix("https://").trim_suffix("/")
	if t == "": return
	var parts := t.split(":")
	proxy_host = parts[0]
	proxy_port = int(parts[1]) if parts.size() > 1 else 8080

# A Windows / a környezeti változók proxybeállítása (iskolai hálózatokon gyakori)
func _detect_system_proxy() -> String:
	for env_name in ["HTTPS_PROXY", "https_proxy", "HTTP_PROXY", "http_proxy"]:
		var v := OS.get_environment(env_name)
		if v.strip_edges() != "": return v
	var out: Array = []
	var code := OS.execute("reg", ["query", "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings",
		"/v", "ProxyServer"], out, true)
	if code == 0 and not out.is_empty():
		var text: String = str(out[0])
		var idx := text.find("REG_SZ")
		if idx >= 0:
			var value := text.substr(idx + 6).strip_edges().split("\n")[0].strip_edges()
			# lehet "gép:port" vagy "http=gép:port;https=gép:port"
			if value.contains("https="):
				value = value.split("https=")[1].split(";")[0]
			elif value.contains("="):
				value = value.split("=")[1].split(";")[0]
			return value.strip_edges()
	return ""

func _apply_net_settings() -> void:
	if http == null: return
	http.set_https_proxy(proxy_host, proxy_port)
	http.set_http_proxy(proxy_host, proxy_port)
	# a GitHub-letöltések (játék, indító) iskolai hálózat módban ellenőrzés nélkül mennek – ilyenkor
	# viszont csak SHA-256-tal igazolt csomagot fogadunk el (lásd _letoltes_elokeszit)
	http.set_tls_options(_github_tls())
	if http_dlc != null:
		http_dlc.set_https_proxy(proxy_host, proxy_port)
		http_dlc.set_http_proxy(proxy_host, proxy_port)
		# a kiegészítők csatornája mindig ellenőrzött: csak a már ismert SHA-256-ú csomag letöltése lazít rajta
		http_dlc.set_tls_options(TLSOptions.client())

# A GitHubra menő kérések tanúsítvány-beállítása. A fiókszerverhez (Supabase) SOHA nem ezt használjuk:
# ott a jelszó és a belépés kulcsa utazik, azt csak ellenőrzött kapcsolaton küldjük.
func _github_tls() -> TLSOptions:
	return TLSOptions.client_unsafe() if insecure_tls else TLSOptions.client()

# Az indító melletti repo.txt. Soronként:
#     birodalom=felhasznalonev/tarolonev[@ag]
# Egyetlen, kulcs nélküli "felhasznalonev/tarolonev" sor az ELSŐ játékra vonatkozik.
func _read_repo_file() -> Dictionary:
	var out := {}
	var places: Array[String] = [OS.get_executable_path().get_base_dir(),
		ProjectSettings.globalize_path("res://")]
	for dir_path in places:
		var path: String = dir_path.path_join("repo.txt")
		if not FileAccess.file_exists(path): continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null: continue
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line == "" or line.begins_with("#"): continue
			var key := str(GAMES[0]["key"])
			if line.contains("="):
				var kv := line.split("=", true, 1)
				key = str(kv[0]).strip_edges().to_lower()
				line = str(kv[1]).strip_edges()
			var at := line.split("@")
			var parts: PackedStringArray = at[0].split("/")
			if parts.size() >= 2:
				out[key] = {"owner": parts[0].strip_edges(), "repo": parts[1].strip_edges(),
					"branch": at[1].strip_edges() if at.size() > 1 else "main"}
		if not out.is_empty(): return out
	return out

# Átnevezett játék (pl. Tollas Végzet → Állati Balhé): ha a telepítés még a régi alapértelmezett mappában van,
# átnevezzük az újra (a marker-fájl és a beállított út is vele megy). Ha a felhasználó saját mappát adott meg,
# azt nem bántjuk. Ha az átnevezés nem sikerül (pl. épp fut a játék), a régi helyen marad, és később újra próbáljuk.
func _regi_mappa_atnevez(g: Dictionary, key: String) -> void:
	if not g.has("regi_dir"): return
	var uj := _default_install_dir()
	var regi := uj.get_base_dir().path_join(str(g["regi_dir"]))
	if install_dir.simplify_path() != regi.simplify_path(): return
	if DirAccess.dir_exists_absolute(regi) and not DirAccess.dir_exists_absolute(uj):
		if DirAccess.rename_absolute(regi, uj) != OK: return
	elif DirAccess.dir_exists_absolute(regi):
		return     # mindkettő megvan: nem keverjük össze őket
	install_dir = uj
	cfg.set_value("paths:" + key, "install_dir", install_dir)
	cfg.save(CFG_PATH)

func _default_install_dir() -> String:
	var folder := str(game()["dir"])
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("user://").path_join(folder)
	if _is_mac():
		# Macen a program egy .app csomagban van, abba nem telepítünk: a felhasználó mappájába tesszük
		var home := OS.get_environment("HOME")
		return (home if home != "" else ProjectSettings.globalize_path("user://")).path_join(folder)
	return OS.get_executable_path().get_base_dir().path_join(folder)

# Godot szerkesztő keresése a szokásos helyeken (forrás módban ezzel indul a játék)
func _find_godot() -> String:
	if _is_mac():
		for p in ["/Applications/Godot.app/Contents/MacOS/Godot",
				OS.get_environment("HOME").path_join("Applications/Godot.app/Contents/MacOS/Godot")]:
			if FileAccess.file_exists(p): return p
		return ""
	var roots: Array = [OS.get_executable_path().get_base_dir(),
		OS.get_environment("USERPROFILE").path_join("Downloads"),
		OS.get_environment("USERPROFILE").path_join("Desktop"),
		"C:/Program Files/Godot"]
	for root in roots:
		var found := _scan_for_godot(root, 2)
		if found != "": return found
	return ""

func _scan_for_godot(dir_path: String, depth: int) -> String:
	var d := DirAccess.open(dir_path)
	if d == null: return ""
	for f in d.get_files():
		if f.to_lower().begins_with("godot") and f.ends_with(".exe") and not f.to_lower().contains("console"):
			return dir_path.path_join(f)
	if depth <= 0: return ""
	for sub in d.get_directories():
		if not sub.to_lower().contains("godot"): continue
		var found := _scan_for_godot(dir_path.path_join(sub), depth - 1)
		if found != "": return found
	return ""

# ── Felület ───────────────────────────────────────────────────
# Felépítés (a régi Birodalom-indító mintájára, a ParthLauncher saját stílusában):
#   fent        – a cím, jobbra a fiók (Bejelentkezés / Regisztráció)
#   bal oldalt  – a játékok listája (és a minijáték)
#   középen     – a kiválasztott játék képe, alatta a kiegészítők és az állapot
#   jobb alul   – a nagy gomb: Frissítés vagy Indítás

const SIDEBAR_W := 236.0
const COVER_DIR := "res://assets/covers/"
# A festett borítók (960×720) fókuszpontja: a széles keretbe vágáskor és a lista kis négyzetes képén a kép ezen
# arányos pontja körül marad meg a lényeg (0 = bal / felső széle, 1 = jobb / alsó széle). Középről vágva a
# Heptarchia borítóján a király feje lelógott a keret tetejéről – ezért a vágás ott a kép tetejéhez igazodik.
const COVER_FOCUS := {
	"birodalom": Vector2(0.5, 0.35),
	"heptarchia": Vector2(0.1, 0.12),
	"kard_es_magia": Vector2(0.2, 0.4),
	"tollas_vegzet": Vector2(0.5, 0.45),
	"ebenkarika": Vector2(0.75, 0.4),
	"rumos_kocka": Vector2(0.5, 0.45),
	"rubicon": Vector2(0.3, 0.4),
	"egi_fosztogatok": Vector2(0.5, 0.5),
	"merjuk_meg": Vector2(0.5, 0.45),
	"antiquitas": Vector2(0.15, 0.42),
	"saecula": Vector2(0.5, 0.4),
	"templomos": Vector2(0.5, 0.45),
	"parthai": Vector2(0.5, 0.4),
}
var cover_focus := Vector2(0.5, 0.5)
var cover: Control
var cover_tex: Texture2D
var cover_caption: Control
var cover_title: Label
var cover_sub: Label
var acc_top_btn: Button
var _thumbs := {}                    # kulcs -> a lista kis képe

func _build_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)

	var bg := Backdrop.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.add_child(bg)

	var box := VBoxContainer.new()
	_main_box = box
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.offset_left = 44; box.offset_right = -44; box.offset_top = 32; box.offset_bottom = -34
	box.add_theme_constant_override("separation", 8)
	_ui.add_child(box)

	# ── fejléc: cím balra, fiók jobbra ──
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -4)
	title_box.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title_box)
	if S.skin == "heptarchia":
		var runes := Label.new()
		runes.text = "ᚻᛖᛈᛏᚪᚱᚳᚻᛁᚪ"
		var rf := S.font_runes()
		if rf != null: runes.add_theme_font_override("font", rf)
		runes.add_theme_font_size_override("font_size", 14)
		runes.add_theme_color_override("font_color", Color(S.BORDER, 0.9))
		title_box.add_child(runes)
	var title := S.make_title("ParthLauncher", 30, S.RED if S.skin == "heptarchia" else S.GOLD_LIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_box.add_child(title)
	title_box.size_flags_horizontal = SIZE_SHRINK_BEGIN
	# A név mellett: a kiegészítők listája és a kódbeváltás saját ablakban nyílik –
	# így a főoldalon nem kell görgetni a kártyák között.
	btn_dlc = _button(head, "Kiegészítők", _open_dlc_popup)
	btn_dlc.custom_minimum_size = Vector2(150, 38)
	btn_dlc.size_flags_vertical = SIZE_SHRINK_CENTER
	btn_dlc.add_theme_font_size_override("font_size", 15)
	btn_dlc.tooltip_text = "A kiválasztott játék kiegészítői: vásárlás, letöltés, ki- és bekapcsolás."
	btn_code = _button(head, "Kód beváltása", func(): _open_license({}))
	btn_code.custom_minimum_size = Vector2(150, 38)
	btn_code.size_flags_vertical = SIZE_SHRINK_CENTER
	btn_code.add_theme_font_size_override("font_size", 15)
	btn_code.tooltip_text = "Bármelyik kiegészítő licenckulcsa: az indító felismeri, melyikhez tartozik, és aktiválja."
	var head_space := Control.new()
	head_space.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(head_space)
	acc_top_btn = _button(head, "Bejelentkezés / Regisztráció", _open_account)
	acc_top_btn.custom_minimum_size = Vector2(260, 38)
	acc_top_btn.size_flags_vertical = SIZE_SHRINK_CENTER
	acc_top_btn.add_theme_font_size_override("font_size", 15)
	acc_top_btn.clip_text = true
	acc_top_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	acc_top_btn.tooltip_text = "Egy fiók mindkét játékhoz: a megvásárolt kiegészítők bármelyik gépen megjelennek."
	acc_top_btn.visible = _acc_enabled()
	box.add_child(_divider())

	# ── törzs: balra a lista, középen a kiválasztott játék ──
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(body)

	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDEBAR_W
	side.add_theme_constant_override("separation", 6)
	body.add_child(side)
	side.add_child(_section_label("JÁTÉKAIM"))
	# a játékok listája görgethető: ha nem fér ki az ablakban, görgetősáv jelenik meg, és semmi nem lóg ki
	# (a lenti gombok – Frissítés keresése, Beállítások, Kilépés – mindig látszanak)
	var lista_gorget := ScrollContainer.new()
	lista_gorget.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista_gorget.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	lista_gorget.size_flags_vertical = SIZE_EXPAND_FILL
	lista_gorget.custom_minimum_size.y = 120
	side.add_child(lista_gorget)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	lista.size_flags_horizontal = SIZE_EXPAND_FILL
	lista_gorget.add_child(lista)
	game_btns.clear()
	for i in GAMES.size():
		var idx := i
		game_btns.append(_game_row(lista, str(GAMES[i]["key"]), func(): _switch_game(idx)))
	_titkos_lathatosag()
	btn_check = _button(side, "Frissítés keresése", check_latest)
	_button(side, "Beállítások", func(): _open_settings())
	_button(side, "Kilépés", func(): get_tree().quit())

	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 6)
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(mid)

	# a borítókép, alján a játék nevével
	cover = Control.new()
	cover.size_flags_vertical = SIZE_EXPAND_FILL
	cover.custom_minimum_size = Vector2(0, 110)
	cover.clip_contents = true
	cover.draw.connect(_draw_cover.bind(cover))
	cover.resized.connect(cover.queue_redraw)
	mid.add_child(cover)
	var cap := VBoxContainer.new()
	cap.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	cap.offset_left = 20; cap.offset_right = -20; cap.offset_top = -80; cap.offset_bottom = -12
	cap.alignment = BoxContainer.ALIGNMENT_END
	cap.add_theme_constant_override("separation", 0)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(cap)
	cover_caption = cap
	cover_title = S.make_title("", 34, Color("f3dc8e"))
	cover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cover_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	cover_title.add_theme_constant_override("shadow_offset_x", 2)
	cover_title.add_theme_constant_override("shadow_offset_y", 2)
	cover_title.clip_text = true
	cap.add_child(cover_title)
	cover_sub = Label.new()
	var itf := S.font_italic()
	if itf != null: cover_sub.add_theme_font_override("font", itf)
	cover_sub.add_theme_font_size_override("font_size", 16)
	cover_sub.add_theme_color_override("font_color", Color("e4d3a8"))
	cover_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	cover_sub.clip_text = true
	cap.add_child(cover_sub)

	# A kiadási jegyzetek panelje nincs a felületen (a felhasználó kérésére): a szövegét a kód továbbra is
	# kitöltheti, de rejtve marad.
	txt_notes = RichTextLabel.new()
	txt_notes.bbcode_enabled = true
	txt_notes.visible = false
	_ui.add_child(txt_notes)

	# Újdonságok: mit hozott a kiválasztott játék legutóbbi néhány frissítése
	news_box = VBoxContainer.new()
	news_box.add_theme_constant_override("separation", 1)
	mid.add_child(news_box)

	lbl_installed = _info_label(mid)
	lbl_installed.add_theme_font_size_override("font_size", 16)
	lbl_latest = _info_label(mid)
	lbl_latest.add_theme_font_size_override("font_size", 18)
	lbl_status = _info_label(mid)
	lbl_status.add_theme_font_size_override("font_size", 16)
	# lbl_game: a borító alcíme (a régi kód is írja)
	lbl_game = cover_sub

	# ── alsó sáv: haladás balra, a nagy gomb jobbra ──
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	mid.add_child(foot)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 10)
	bar_row.size_flags_horizontal = SIZE_EXPAND_FILL
	bar_row.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(bar_row)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 20)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.value = 0
	bar_row.add_child(bar)
	lbl_bar = Label.new()
	lbl_bar.custom_minimum_size = Vector2(118, 0)
	lbl_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_bar.add_theme_font_size_override("font_size", 15)
	bar_row.add_child(lbl_bar)
	# a kiválasztott játék teljes eltávolítása a gépről (megerősítés után)
	btn_torol = _button(foot, "Játék törlése", _torles_kerdes)
	btn_torol.custom_minimum_size = Vector2(150, 54)
	btn_torol.add_theme_font_size_override("font_size", 16)
	btn_torol.add_theme_color_override("font_color", S.RED)
	btn_torol.tooltip_text = "A játék minden fájlját törli a gépről: a telepítést, a mentéseket és az asztali parancsikont"
	# az asztali parancsikon (újra)készítése – pl. ha korábban törölték
	btn_ikon = _button(foot, "Parancsikon az asztalra", _parancsikon_gomb)
	btn_ikon.custom_minimum_size = Vector2(0, 54)
	btn_ikon.add_theme_font_size_override("font_size", 15)
	btn_ikon.tooltip_text = "Parancsikont tesz az asztalra, amellyel a játék a launcher nélkül is indítható"
	# Egyetlen nagy gomb: „Frissítés”, majd ha naprakész, „Indítás”
	btn_main = _button(foot, "Indítás", _on_main_button)
	btn_main.custom_minimum_size = Vector2(230, 54)
	btn_main.add_theme_font_size_override("font_size", 22)
	btn_main.add_theme_color_override("font_color", S.GOLD_LIGHT)

	_build_settings()
	_build_license_popup()
	_build_dlc_popup()

func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", S.TEXT_DIM)
	return l

# A lista egy sora: kis kép, a játék neve, alatta az állapota
func _game_row(parent: Node, key: String, action: Callable) -> Button:
	var b := _button(parent, "", action)
	b.custom_minimum_size = Vector2(0, 60)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_constant_override("h_separation", 10)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.icon = _thumb(key)
	b.expand_icon = false
	return b

func _cover_of(key: String) -> Texture2D:
	var path := COVER_DIR + key + ".jpg"
	return load(path) if ResourceLoader.exists(path) else null

func _thumb(key: String) -> Texture2D:
	if _thumbs.has(key): return _thumbs[key]
	var tex := _cover_of(key)
	if tex == null: return null
	var img := tex.get_image()
	if img == null: return null
	if img.is_compressed(): img.decompress()
	var side := mini(img.get_width(), img.get_height())
	var f: Vector2 = COVER_FOCUS.get(key, Vector2(0.5, 0.5))
	img = img.get_region(Rect2i(roundi((img.get_width() - side) * f.x), roundi((img.get_height() - side) * f.y), side, side))
	img.resize(42, 42, Image.INTERPOLATE_LANCZOS)
	var t := ImageTexture.create_from_image(img)
	_thumbs[key] = t
	return t

# A borító: a kép kitölti a keretet (a játék fókuszpontja körül vágva, lásd COVER_FOCUS), az alja elsötétül,
# hogy a felirat olvasható legyen
func _draw_cover(cv: Control) -> void:
	var r := Rect2(Vector2.ZERO, cv.size)
	cv.draw_rect(r, Color(0.05, 0.04, 0.03))
	if cover_tex != null:
		var ts := cover_tex.get_size()
		var k := maxf(r.size.x / ts.x, r.size.y / ts.y)
		var src_size := (r.size / k).min(ts)
		var src := Rect2((ts - src_size) * cover_focus, src_size)
		cv.draw_texture_rect_region(cover_tex, r, src)
	if cover_caption != null and cover_caption.visible:
		var top := r.size.y * 0.45
		cv.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(r.size.x, top), r.size, Vector2(0, r.size.y)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.03, 0.02, 0.01, 0.85), Color(0.03, 0.02, 0.01, 0.85)]))
	cv.draw_rect(r, S.BORDER, false, 3.0)
	cv.draw_rect(r.grow(-5), Color(S.GOLD, 0.55), false, 1.0)

# A borító és a lista kijelölése a kiválasztott elem szerint
func _refresh_cover() -> void:
	if cover == null or not is_instance_valid(cover): return
	var g := game()
	cover_tex = _cover_of(str(g["key"]))
	cover_focus = COVER_FOCUS.get(str(g["key"]), Vector2(0.5, 0.5))
	cover_title.text = str(g["name"])
	cover_sub.text = str(g["sub"])
	cover_caption.visible = not bool(g.get("cover_has_title", false))
	cover.queue_redraw()

# A fiók gombja jobb felül: belépés előtt „Bejelentkezés / Regisztráció”, utána az e-mail-cím
func _refresh_acc_btn() -> void:
	if acc_top_btn == null or not is_instance_valid(acc_top_btn): return
	acc_top_btn.visible = _acc_enabled()
	acc_top_btn.text = ("👤  " + _acc_nev()) if _acc_logged_in() else "Bejelentkezés / Regisztráció"

# Váltás a két játék között: a mostani állapotot elmentjük, a másikét betöltjük.
func _switch_game(idx: int) -> void:
	if idx == game_idx: return
	if busy:
		http.cancel_request()
		http.download_file = ""
		set_process(false)
		busy = false
	_save_cfg()
	_load_game(idx)
	cfg.set_value("state", "game", game_idx)
	cfg.save(CFG_PATH)
	# A felület a másik játék stílusát veszi föl (szín, betű, háttér).
	_apply_skin()
	_progress(0, "")
	_status("")
	_refresh_labels()
	_refresh_dlc()
	_show_notes(str(game()["key"]))   # a másik játék leírása azonnal látszik
	check_latest()

func _divider() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 12)
	c.draw.connect(_draw_divider.bind(c))
	return c

func _draw_divider(c: Control) -> void:
	var w := c.size.x
	var y := 6.0
	c.draw_line(Vector2(0, y), Vector2(w, y), Color(S.BORDER, 0.7), 1.0)
	c.draw_circle(Vector2(w * 0.5, y), 3.5, S.GOLD)
	c.draw_circle(Vector2(w * 0.5 - 14.0, y), 2.0, Color(S.GOLD, 0.7))
	c.draw_circle(Vector2(w * 0.5 + 14.0, y), 2.0, Color(S.GOLD, 0.7))

func _info_label(parent: Node) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

# A nagy gomb: ha van frissítés, letölti; ha nincs, indítja a játékot
func _on_main_button() -> void:
	if launcher_update > 0:
		start_launcher_update()
	elif _needs_download():
		start_update()
	else:
		play()

# Akkor is tölteni kell, ha a változatszám stimmel, de a játék hiányzik
# (pl. félbemaradt vagy hibás korábbi telepítés után).
func _needs_download() -> bool:
	var latest: String = str(remote.get("version", ""))
	if latest == "": return false
	return _ujabb(latest, installed_version) or not _game_installed()

# Az "a" változat újabb-e, mint "b" ("v1.66" > "v1.9", mert számonként hasonlítunk). Ha a telepített
# újabb a kiadottnál (pl. fejlesztői vagy visszavont kiadás), nem ajánlunk fel "frissítést" egy régebbire.
static func _ujabb(a: String, b: String) -> bool:
	if b == "": return a != ""
	# A forrásból telepített változat jele nem verziószám, hanem azonosító (pl. „dc15fe6”): számként olvasva
	# (156) minden kiadásnál újabbnak látszott, és a launcher soha nem ajánlotta föl a frissítést. Ha bármelyik
	# oldal nem verziószám, az eltérő jel számít újabbnak.
	if not _verzioszam(a) or not _verzioszam(b): return a != b
	var x := a.trim_prefix("v").split(".")
	var y := b.trim_prefix("v").split(".")
	for i in maxi(x.size(), y.size()):
		var p := x[i].to_int() if i < x.size() else 0
		var q := y[i].to_int() if i < y.size() else 0
		if p != q: return p > q
	return false

## Verziószám-e (v1.95, 0.11.2 …), nem pedig egy változat azonosítója
static func _verzioszam(s: String) -> bool:
	var r := s.trim_prefix("v")
	if r == "": return false
	for resz in r.split("."):
		if not resz.is_valid_int() or resz.begins_with("-") or resz.begins_with("+"): return false
	return true

func _checkbox(parent: Node, text: String, value: bool, action: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 15)
	c.toggled.connect(action)
	parent.add_child(c)
	return c

# A felugró ablakok (sötét hátterén) olvasható szövegszín: a Heptarchia pergamen-tintája ott nem látszana
func _popup_text() -> Color:
	return S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT

func _set_auto_update(value: bool) -> void:
	auto_update = value
	_save_cfg()

func _set_auto_play(value: bool) -> void:
	auto_play = value
	_save_cfg()

func _build_settings() -> void:
	settings = PopupPanel.new()
	add_child(settings)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(580, 0)
	v.add_theme_constant_override("separation", 8)
	settings.add_child(v)
	v.add_child(S.make_title("Beállítások", 26, S.GOLD_LIGHT))
	# A letöltés forrása szándékosan nem jelenik meg: az indítóba van építve
	# (szükség esetén a program mellé tett repo.txt fájllal írható felül).
	var fields := [
		["install", "A kiválasztott játék telepítési mappája", ""],
		["godot", "Godot szerkesztő (.exe) – forrás módhoz", ""],
		["proxy", "Proxy (gép:port) – csak ha a hálózat megköveteli", ""]
	]
	for f in fields:
		var l := Label.new()
		l.text = f[1]
		l.add_theme_color_override("font_color", _popup_text())
		l.add_theme_font_size_override("font_size", 15)
		v.add_child(l)
		var e := LineEdit.new()
		e.custom_minimum_size = Vector2(0, 34)
		v.add_child(e)
		set_fields[f[0]] = e
	var chk := CheckBox.new()
	chk.text = "Iskolai / céges hálózat: tanúsítvány-ellenőrzés kikapcsolása"
	chk.add_theme_color_override("font_color", _popup_text())
	chk.add_theme_font_size_override("font_size", 15)
	chk.tooltip_text = "Csak a játékletöltésekre vonatkozik, és ilyenkor csak ellenőrzőösszeggel (SHA-256) igazolt csomag " \
		+ "települ. A fiókhoz (belépés, kiegészítők) mindig ellenőrzött kapcsolat kell."
	v.add_child(chk)
	set_fields["insecure"] = chk
	# a frissítés beállításai (korábban a főablak alján voltak)
	chk_play = _checkbox(v, "Frissítés után a játék induljon automatikusan", auto_play, _set_auto_play)
	chk_play.add_theme_color_override("font_color", _popup_text())
	chk_auto = _checkbox(v, "Frissítés keresése induláskor", auto_update, _set_auto_update)
	chk_auto.add_theme_color_override("font_color", _popup_text())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_button(row, "Mentés", _apply_settings).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row, "Hálózati vizsgálat", _diagnostics_from_settings).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row, "Mégse", func(): settings.hide()).size_flags_horizontal = SIZE_EXPAND_FILL

func _open_settings() -> void:
	set_fields["install"].text = install_dir
	set_fields["godot"].text = godot_exe
	set_fields["proxy"].text = proxy_text()
	set_fields["insecure"].button_pressed = insecure_tls
	settings.popup_centered()

func _diagnostics_from_settings() -> void:
	settings.hide()
	run_diagnostics()

func _apply_settings() -> void:
	# ha épp fut egy lekérdezés a régi beállításokkal, azt eldobjuk
	if busy:
		http.cancel_request()
		http.download_file = ""
		set_process(false)
		busy = false
	install_dir = set_fields["install"].text.strip_edges()
	godot_exe = set_fields["godot"].text.strip_edges()
	_set_proxy(set_fields["proxy"].text)
	insecure_tls = set_fields["insecure"].button_pressed
	if branch == "": branch = "main"
	_apply_net_settings()
	_save_cfg()
	settings.hide()
	_refresh_labels()
	check_latest()

func _refresh_labels() -> void:
	var g := game()
	_refresh_cover()
	for i in game_btns.size():
		var b := game_btns[i]
		var sel := i == game_idx
		b.flat = not sel
		b.add_theme_color_override("font_color", S.GOLD_LIGHT if sel else S.TEXT)
		# A fülön MINDIG ott a szám: mi van fent a GitHubon, és — ha más —
		# mi van telepítve. Így a másik játékról is látszik, van-e újabb.
		var k := str(GAMES[i]["key"])
		var fent := str(latest_ver.get(k, ""))
		var itt := _installed_of(k)
		var also := ""
		if fent == "" and itt == "":
			also = "változat: ?"
		elif fent == "" :
			also = "telepítve: %s" % itt
		elif itt == "" :
			also = "%s – letölthető" % fent
		elif not _ujabb(fent, itt):
			also = "%s – naprakész" % itt
		else:
			also = "%s → %s" % [itt, fent]
		b.text = "%s\n%s" % [_label_of(GAMES[i]), also]
	# Csak a változatokat mutatjuk – sem a tároló, sem a letöltési cím nem látszik
	lbl_installed.text = "%s – telepített változat: %s" % [_label_of(g),
		installed_version if installed_version != "" else "még nincs telepítve"]
	var latest: String = str(remote.get("version", ""))
	var up_to_date: bool = latest != "" and not _ujabb(latest, installed_version)
	if remote.is_empty():
		lbl_latest.text = ""
	elif up_to_date:
		lbl_latest.text = "Naprakész (%s)" % latest
	else:
		lbl_latest.text = "Elérhető frissítés: %s" % latest
	lbl_latest.add_theme_color_override("font_color", S.GREEN if up_to_date else S.GOLD_LIGHT)
	var installed: bool = _game_installed()
	var can_update: bool = _needs_download()
	# Egyetlen nagy gomb: előbb frissít, utána indít
	btn_main.disabled = busy or (launcher_update == 0 and not can_update and not installed)
	if launcher_update > 0:
		btn_main.text = "Indító frissítése"
		btn_main.tooltip_text = "Lecseréli az indítót az újabb változatra, és újraindul"
	elif can_update:
		btn_main.text = "Újratöltés" if up_to_date else "Frissítés"
		btn_main.tooltip_text = "Letölti a legújabb változatot"
	else:
		btn_main.text = "Indítás"
		btn_main.tooltip_text = "Elindítja a játékot"
		_login_button_text()
	btn_check.disabled = busy
	if btn_torol != null and is_instance_valid(btn_torol):
		btn_torol.visible = _van_mit_torolni()
		btn_torol.disabled = busy
	if btn_ikon != null and is_instance_valid(btn_ikon):
		# letöltés közben elrejtjük: a haladásjelzőnek kell a hely
		btn_ikon.visible = OS.get_name() == "Windows" and installed_mode != "source" and installed_version != "" and installed and not busy
		btn_ikon.disabled = busy

# Belépés nélkül a játék helyett a bejelentkezésre hív a nagy gomb (a letöltés, frissítés belépés nélkül is megy)
func _login_button_text() -> void:
	if _acc_enabled() and not _acc_logged_in():
		btn_main.disabled = false
		btn_main.text = "Bejelentkezés"
		btn_main.tooltip_text = "A játékhoz jelentkezz be vagy regisztrálj"

func _status(text: String, color: Color = S.TEXT) -> void:
	# ablak nélküli futásnál (próbák, hibakeresés) a konzolra is
	if DisplayServer.get_name() == "headless": print("[állapot] ", text)
	lbl_status.text = text
	lbl_status.add_theme_color_override("font_color", color)
	# a nyitott Kiegészítők ablakban is látszódjon (különben a főoldalon, az ablak mögött maradna)
	if dlc_popup != null and is_instance_valid(dlc_popup) and dlc_popup.visible:
		dlc_pop_status.text = text
		dlc_pop_status.add_theme_color_override("font_color", color)

func _progress(value: float, text: String) -> void:
	bar.value = clampf(value, 0.0, 100.0)
	lbl_bar.text = text

# ── Kiegészítők (DLC): vásárlás, kulcs beváltása, letöltés ────────

func _dlcs() -> Array:
	return DLCS.get(str(game()["key"]), [])

func _dlc_license(d: Dictionary) -> String:
	return str(cfg.get_value("dlc:" + str(d["key"]), "license", ""))

# A játék saját adatmappája (Godot: …/app_userdata/<név>), ide kerül a kiegészítő csomagja
func _dlc_zip_path(d: Dictionary) -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(str(d["user_dir"])).path_join("dlc").path_join(str(d["key"]) + ".zip")

func _dlc_installed(d: Dictionary) -> bool:
	return FileAccess.file_exists(_dlc_zip_path(d))

# A telepített csomag csak akkor maradhat a játék DLC-mappájában, ha a belépett fióknak (vagy
# egy ezen a gépen beváltott kulcsnak) joga van hozzá. A játék mindent betölt, ami abban a
# mappában van – ezért ha fiókot váltanak vagy kijelentkeznek, a jogosulatlan csomagot
# félretesszük a <user_dir>/dlc_zarolt mappába (a játék azt nem olvassa). Ha újra olyan fiók
# lép be, amelyiknek megvan, visszakerül a helyére, újraletöltés nélkül.
func _dlc_zarolt_path(d: Dictionary) -> String:
	return _dlc_zip_path(d).get_base_dir().get_base_dir().path_join("dlc_zarolt").path_join(str(d["key"]) + ".zip")

func _dlc_egyeztet() -> void:
	var valtozott := false
	for game_key in DLCS:
		for d in DLCS[game_key]:
			var hely := _dlc_zip_path(d)
			var zar := _dlc_zarolt_path(d)
			if _dlc_license(d) == "":
				if FileAccess.file_exists(hely):
					DirAccess.make_dir_recursive_absolute(zar.get_base_dir())
					DirAccess.remove_absolute(zar)
					# ha az áthelyezés nem sikerül, inkább töröljük: jogosulatlanul nem maradhat ott
					if DirAccess.rename_absolute(hely, zar) != OK: DirAccess.remove_absolute(hely)
					valtozott = true
			elif not FileAccess.file_exists(hely) and FileAccess.file_exists(zar):
				DirAccess.make_dir_recursive_absolute(hely.get_base_dir())
				if DirAccess.rename_absolute(zar, hely) == OK: valtozott = true
	if valtozott: _refresh_dlc()

# Ki- és bekapcsolás: ugyanaz a beállítás, amit a játék Beállítások → Kiegészítők füle ír
# (…/app_userdata/<user_dir>/settings.cfg, [dlc] <game_id> = true/false; alapból bekapcsolva)
func _game_settings_path(d: Dictionary) -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(str(d["user_dir"])).path_join("settings.cfg")

func _dlc_enabled(d: Dictionary) -> bool:
	var gc := ConfigFile.new()
	gc.load(_game_settings_path(d))
	return bool(gc.get_value("dlc", str(d["game_id"]), true))

func _set_dlc_enabled(d: Dictionary, on: bool) -> void:
	var gc := ConfigFile.new()
	gc.load(_game_settings_path(d))
	gc.set_value("dlc", str(d["game_id"]), on)
	DirAccess.make_dir_recursive_absolute(_game_settings_path(d).get_base_dir())
	gc.save(_game_settings_path(d))
	_status("A(z) %s %s. A játék következő indításakor érvényes." % [str(d["name"]), "bekapcsolva" if on else "kikapcsolva"],
		S.GREEN if on else S.TEXT)

# A kártyák újraépítése: név, leírás, és lakat + „Megvásárlás” vagy pipa + állapot
func _refresh_dlc() -> void:
	if dlc_box == null or not is_instance_valid(dlc_box): return
	for c in dlc_box.get_children():
		dlc_box.remove_child(c)
		c.queue_free()
	# a fiók gombja jobb felül van: minden játéknál látszik, egy fiók mindkét játékhoz
	_refresh_acc_btn()
	_show_news()
	var list := _dlcs()
	# a fejléc gombja: hány kiegészítő van, és ebből mennyi a tiéd
	if btn_dlc != null and is_instance_valid(btn_dlc):
		var megvan := 0
		for d in list:
			if _dlc_license(d) != "": megvan += 1
		btn_dlc.visible = not list.is_empty()
		btn_dlc.text = "Kiegészítők  %d/%d" % [megvan, list.size()]
	if btn_code != null and is_instance_valid(btn_code): btn_code.visible = not _all_dlcs().is_empty()
	if dlc_pop_title != null and is_instance_valid(dlc_pop_title):
		dlc_pop_title.text = "Kiegészítők – %s" % _label_of(game())
	for d in list:
		dlc_box.add_child(_dlc_card(d))
	if list.is_empty() and dlc_popup != null and dlc_popup.visible: dlc_popup.hide()
	_fit_dlc.call_deferred()

# Az ablak akkora, mint a kártyák; csak ha a képernyőre sem férnének ki, akkor görget
func _fit_dlc() -> void:
	if dlc_scroll == null or not is_instance_valid(dlc_scroll): return
	var max_h := maxf(get_viewport().get_visible_rect().size.y * 0.72, 200.0)
	var h := minf(dlc_box.get_combined_minimum_size().y, max_h)
	if not is_equal_approx(dlc_scroll.custom_minimum_size.y, h):
		dlc_scroll.custom_minimum_size.y = h
		if dlc_popup != null and dlc_popup.visible:
			dlc_popup.reset_size()
			dlc_popup.popup_centered()

# Minden játék minden kiegészítője (a kódbeváltás ezek közül keresi meg, melyiké a kulcs)
func _all_dlcs() -> Array:
	var r: Array = []
	for g in GAMES:
		for d in DLCS.get(str(g["key"]), []):
			var dd: Dictionary = d.duplicate()
			dd["_game"] = _label_of(g)
			r.append(dd)
	return r

func _build_dlc_popup() -> void:
	if dlc_popup != null and is_instance_valid(dlc_popup): dlc_popup.queue_free()
	dlc_popup = PopupPanel.new()
	add_child(dlc_popup)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(820, 0)
	v.add_theme_constant_override("separation", 8)
	dlc_popup.add_child(v)
	dlc_pop_title = S.make_title("Kiegészítők", 24, S.GOLD_LIGHT)
	v.add_child(dlc_pop_title)
	dlc_scroll = ScrollContainer.new()
	dlc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(dlc_scroll)
	dlc_box = VBoxContainer.new()
	dlc_box.size_flags_horizontal = SIZE_EXPAND_FILL
	dlc_box.add_theme_constant_override("separation", 6)
	dlc_scroll.add_child(dlc_box)
	dlc_pop_status = Label.new()
	dlc_pop_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlc_pop_status.custom_minimum_size.x = 820
	dlc_pop_status.add_theme_font_size_override("font_size", 15)
	v.add_child(dlc_pop_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_button(row, "Kód beváltása", func(): _open_license({})).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row, "Bezárás", func(): dlc_popup.hide()).size_flags_horizontal = SIZE_EXPAND_FILL

func _open_dlc_popup() -> void:
	if _dlcs().is_empty(): return
	dlc_pop_status.text = ""
	_refresh_dlc()
	await get_tree().process_frame
	_fit_dlc()
	dlc_popup.reset_size()
	dlc_popup.popup_centered()

# ── Újdonságok ────────────────────────────────────────────────
#
# A kiegészítők fölött röviden: mit hozott a kiválasztott játék legutóbbi néhány
# frissítése. A forrás a „home” tároló docs/hirek.json fájlja (a weboldal hírei);
# a legutóbb letöltött változatot eltesszük, így hálózat nélkül is látszik.
# Ami a legutóbbi indítás óta jelent meg, „ÚJ” jelet kap.

func _fetch_news() -> void:
	var home := {}
	for g in GAMES:
		if bool(g.get("home", false)): home = g
	if home.is_empty(): return
	var rr := _repo_of(home)
	var text := await _fetch_text("https://raw.githubusercontent.com/%s/%s/%s/%s" % [rr[0], rr[1], rr[2], NEWS_FILE])
	var data = JSON.parse_string(text) if text != "" else null
	if typeof(data) != TYPE_ARRAY: return
	_news = data
	cfg.set_value("news", "json", text)
	cfg.save(CFG_PATH)
	_show_news()

# A hír ehhez a játékhoz tartozik-e (a Heptarchiához a kiegészítőinek hírei is)
func _news_of_game(h: Dictionary, g: Dictionary) -> bool:
	var cimke := str(h.get("cimke", ""))
	if cimke.begins_with(_label_of(g)): return true
	for d in DLCS.get(str(g["key"]), []):
		if cimke == str(d["name"]): return true
	return false

# A hír első mondata (legfeljebb ~170 betű): ennyi fér el egy-két sorban
static func _news_excerpt(szoveg: String) -> String:
	var s := szoveg.get_slice("\n", 0).strip_edges()
	var vege := s.find(". ")
	if vege > 0 and vege < 170: return s.substr(0, vege + 1)
	return s if s.length() <= 170 else s.substr(0, 167).strip_edges() + "…"

func _show_news() -> void:
	if news_box == null or not is_instance_valid(news_box): return
	for c in news_box.get_children():
		news_box.remove_child(c)
		c.queue_free()
	var mentett_szoveg := str(cfg.get_value("news", "json", ""))
	if _news.is_empty() and mentett_szoveg != "":
		var mentett = JSON.parse_string(mentett_szoveg)
		if typeof(mentett) == TYPE_ARRAY: _news = mentett
	var g := game()
	var key := str(g["key"])
	var list: Array = []
	for h in _news:
		if typeof(h) == TYPE_DICTIONARY and _news_of_game(h, g): list.append(h)
	list.sort_custom(func(a, b): return str(a.get("datum", "")) > str(b.get("datum", "")))
	news_box.visible = not list.is_empty()
	if list.is_empty(): return
	# Az „ÚJ” jel az indításkor még nem látott híreknek jár; ugyanabban a munkamenetben megmarad.
	if not _news_seen.has(key):
		_news_seen[key] = str(cfg.get_value("news_seen", key, ""))
		cfg.set_value("news_seen", key, str(list[0].get("datum", "")))
		cfg.save(CFG_PATH)
	var latott: String = _news_seen[key]

	var head := Label.new()
	head.text = "Újdonságok"
	var tf := S.font_title()
	if tf != null: head.add_theme_font_override("font", tf)
	head.add_theme_font_size_override("font_size", 18)
	head.add_theme_color_override("font_color", S.RED if S.skin == "heptarchia" else S.GOLD_LIGHT)
	news_box.add_child(head)

	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = S.NOTES_BG
	sb.border_color = Color(S.BORDER, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10; sb.content_margin_right = 10
	sb.content_margin_top = 5; sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)
	news_box.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	card.add_child(v)
	for i in mini(list.size(), NEWS_MAX):
		var h: Dictionary = list[i]
		var datum := str(h.get("datum", ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var d := Label.new()
		d.text = datum.substr(5).replace("-", ". ") + "."    # „09. 23.”
		d.custom_minimum_size.x = 52
		d.add_theme_font_size_override("font_size", 14)
		d.add_theme_color_override("font_color", S.TEXT_DIM)
		row.add_child(d)
		var t := Label.new()
		t.text = str(h.get("cim", ""))
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.add_theme_font_size_override("font_size", 15)
		t.tooltip_text = _news_excerpt(str(h.get("szoveg", "")))
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(t)
		if latott != "" and datum > latott:
			var uj := Label.new()
			uj.text = "ÚJ"
			uj.add_theme_font_size_override("font_size", 13)
			uj.add_theme_color_override("font_color", S.GREEN)
			row.add_child(uj)
		# a legfrissebbnél egy rövid kivonat is: mi a lényege
		if i == 0:
			var ex := Label.new()
			ex.text = _news_excerpt(str(h.get("szoveg", "")))
			ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ex.max_lines_visible = 2
			ex.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var itf := S.font_italic()
			if itf != null: ex.add_theme_font_override("font", itf)
			ex.add_theme_font_size_override("font_size", 13)
			ex.add_theme_color_override("font_color", S.TEXT_DIM)
			v.add_child(ex)
	_fit_dlc.call_deferred()

func _dlc_card(d: Dictionary) -> Control:
	var owned := _dlc_license(d) != ""
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = S.NOTES_BG
	sb.border_color = S.GOLD if owned else Color(S.BORDER, 0.9)
	sb.set_border_width_all(2 if owned else 1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	# lakat (nincs meg) vagy pecsét pipával (megvásárolva)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(34, 38)
	icon.draw.connect(_draw_dlc_icon.bind(icon, owned))
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var name_l := Label.new()
	name_l.text = "%s  –  %s" % [str(d["name"]), "megvásárolva" if owned else str(d["price"])]
	name_l.add_theme_font_size_override("font_size", 17)
	name_l.add_theme_color_override("font_color", S.GREEN if owned else S.TEXT)
	texts.add_child(name_l)
	var desc := Label.new()
	desc.text = str(d["desc"])
	# egy sorban (több kiegészítő is elférjen); a teljes leírás a kártya súgójában
	desc.clip_text = true
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.add_theme_font_size_override("font_size", 13)
	card.tooltip_text = str(d["desc"])
	desc.mouse_filter = Control.MOUSE_FILTER_PASS
	desc.add_theme_color_override("font_color", S.TEXT_DIM)
	texts.add_child(desc)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(btns)
	# A változat sora: mi van telepítve, és van-e újabb. Eddig a kiegészítők
	# csendben frissültek – most látszik, melyik hol tart.
	if owned:
		var ver := Label.new()
		ver.add_theme_font_size_override("font_size", 12)
		ver.text = _dlc_version_text(d)
		ver.add_theme_color_override("font_color", _dlc_version_color(d))
		ver.tooltip_text = "A kiegészítő telepített változata. Az indító magától letölti az újabbat, amikor frissítést keres."
		ver.mouse_filter = Control.MOUSE_FILTER_PASS
		texts.add_child(ver)
	if owned:
		if _dlc_installed(d):
			# ki-be kapcsoló (a játékban is ugyanez: Beállítások → Kiegészítők)
			var sw := CheckButton.new()
			sw.text = "Bekapcsolva"
			sw.button_pressed = _dlc_enabled(d)
			sw.add_theme_font_size_override("font_size", 15)
			sw.add_theme_color_override("font_color", S.TEXT)
			sw.add_theme_color_override("font_pressed_color", S.GREEN)
			sw.add_theme_color_override("font_hover_pressed_color", S.GREEN)
			sw.tooltip_text = "Ki- vagy bekapcsolja a kiegészítőt a játékban (a következő indítástól)"
			sw.toggled.connect(func(on: bool): _set_dlc_enabled(d, on))
			btns.add_child(sw)
		else:
			var state := Label.new()
			state.text = "Nincs letöltve"
			state.add_theme_color_override("font_color", S.TEXT_DIM)
			btns.add_child(state)
		var dl := _button(btns, "Újratöltés" if _dlc_installed(d) else "Letöltés", func(): _download_dlc(d))
		dl.disabled = dlc_busy
		dl.add_theme_font_size_override("font_size", 15)
	else:
		var buy := _button(btns, "Megvásárlás – %s" % str(d["price"]), func(): _buy_dlc(d))
		buy.add_theme_font_size_override("font_size", 16)
		buy.add_theme_color_override("font_color", S.GOLD_LIGHT)
		buy.tooltip_text = "Megnyitja a vásárlási oldalt. Fizetés után e-mailben kapod a licenckulcsot."
		var key_btn := _button(btns, "Van kulcsom", func(): _open_license(d))
		key_btn.add_theme_font_size_override("font_size", 14)
	return card

# „Változat: vallas-v2 · naprakész” / „…· új változat: vallas-v3”
func _dlc_version_text(d: Dictionary) -> String:
	if not _dlc_installed(d): return "Még nincs letöltve"
	var have := str(cfg.get_value("dlc:" + str(d["key"]), "version", ""))
	var sor := "Változat: " + (have if have != "" else "ismeretlen")
	var latest: Array = dlc_latest.get(str(d["key"]), [])
	if latest.is_empty(): return sor
	var ujabb := str(latest[0])
	if have == "" or have == ujabb: return sor + " · naprakész"
	return sor + " · új változat: " + ujabb

func _dlc_version_color(d: Dictionary) -> Color:
	if not _dlc_installed(d): return S.TEXT_DIM
	var have := str(cfg.get_value("dlc:" + str(d["key"]), "version", ""))
	var latest: Array = dlc_latest.get(str(d["key"]), [])
	if latest.is_empty(): return S.TEXT_DIM
	return S.GREEN if (have == "" or have == str(latest[0])) else S.GOLD_LIGHT

func _draw_dlc_icon(c: Control, owned: bool) -> void:
	var cx := c.size.x / 2.0
	if owned:
		# arany pecsét pipával
		c.draw_circle(Vector2(cx, 20), 14, S.GOLD)
		c.draw_arc(Vector2(cx, 20), 14, 0, TAU, 32, S.BORDER, 1.5, true)
		c.draw_polyline(PackedVector2Array([Vector2(cx - 7, 20), Vector2(cx - 2, 26), Vector2(cx + 8, 13)]),
			S.PANEL_LT if S.skin == "heptarchia" else S.BG, 3.0, true)
		return
	# lakat: kengyel és test kulcslyukkal
	var ink := S.GOLD
	c.draw_arc(Vector2(cx, 16), 8, PI, TAU, 16, ink, 3.5, true)
	c.draw_line(Vector2(cx - 8, 16), Vector2(cx - 8, 21), ink, 3.5)
	c.draw_line(Vector2(cx + 8, 16), Vector2(cx + 8, 21), ink, 3.5)
	c.draw_rect(Rect2(cx - 13, 20, 26, 19), ink)
	c.draw_rect(Rect2(cx - 13, 20, 26, 19), S.BORDER, false, 1.5)
	var hole := S.PANEL_LT if S.skin == "heptarchia" else S.BG
	c.draw_circle(Vector2(cx, 27), 3.2, hole)
	c.draw_rect(Rect2(cx - 1.5, 28, 3, 7), hole)

# ── Fiók: regisztráció, belépés, a jogosultságok betöltése ───────

var acc_token := ""              # a belépés rövid életű tokenje (csak memóriában)
var acc_timeout := 30.0          # a fiókszerver-kérések időkorlátja (a játékidő-mérés indítása rövidebbet kér)
var acc_popup: PopupPanel
var acc_user_edit: LineEdit
var acc_email_edit: LineEdit
var acc_pass_edit: LineEdit
var acc_status: Label
var acc_login_box: Control
var acc_out_box: Control
var acc_who: Label

func _acc_enabled() -> bool:
	return ACCOUNT_URL != "" and ACCOUNT_ANON_KEY != ""

func _acc_email() -> String:
	return str(cfg.get_value("account", "email", ""))

func _acc_user() -> String:
	return str(cfg.get_value("account", "fioknev", ""))

# Így szólítjuk meg: ha van fiókneve, azzal – különben az e-mail-címével
func _acc_nev() -> String:
	return _acc_user() if _acc_user() != "" else _acc_email()

# Fióknév: 3–20 karakter, betű / szám / aláhúzás / kötőjel (ékezet is mehet).
# Ugyanez a szabály a weboldalon és az adatbázisban is.
func _acc_user_ok(nev: String) -> bool:
	if nev.length() < 3 or nev.length() > 20: return false
	var re := RegEx.create_from_string("^[\\p{L}\\p{N}_-]+$")
	return re != null and re.search(nev) != null

func _acc_logged_in() -> bool:
	# belépve vagyunk, ha van mentett kulcs, vagy ha a mostani futásban léptünk be
	return _acc_enabled() and (acc_token != "" or str(cfg.get_value("account", "refresh_token", "")) != "")

# Egy kérés a fiókszerverhez: [HTTP-kód (0 = nem sikerült elérni), válasz (Dictionary / Array)]
# Ha a belépés tokenjével megy (token == acc_token), a token megújításáról is gondoskodik: ha lejárt
# vagy mindjárt lejár, előbb megújítja; ha a szerver mégis 401-et ad, egyszer megújítja és újrapróbálja.
# Így a hosszan nyitva hagyott launcher kérései (kiegészítő letöltése, titkos játék linkje, játékidő,
# kódbeváltás) sem buknak el csak azért, mert az egyórás token közben lejárt.
func _acc_call(method: int, path: String, body = null, token: String = "") -> Array:
	var fiok_token := token != "" and token == acc_token
	if fiok_token and acc_lejar > 0 and Time.get_unix_time_from_system() > acc_lejar - 60:
		if await _acc_token_megujit(): token = acc_token
	var r := await _acc_keres(method, path, body, token)
	if fiok_token and int(r[0]) == 401:
		if await _acc_token_megujit(): r = await _acc_keres(method, path, body, acc_token)
	return r

var acc_lejar := 0                   # a token lejárata (unix idő; 0 = nem tudjuk)
var _acc_megujitas_fut := false

# A token megújítása a munkamenet kulcsával (refresh token). Igazat ad, ha sikerült.
# Ha épp fut egy megújítás, megvárja, és annak az eredményét használja (a kulcs egyszer használható).
func _acc_token_megujit() -> bool:
	if _acc_megujitas_fut:
		var regi := acc_token
		while _acc_megujitas_fut: await get_tree().process_frame
		return acc_token != "" and acc_token != regi
	var kulcs := acc_refresh_mem if acc_refresh_mem != "" else str(cfg.get_value("account", "refresh_token", ""))
	if kulcs == "": return false
	_acc_megujitas_fut = true
	var r := await _acc_try_refresh(kulcs)
	if int(r[0]) != 200:
		# a játék közben megújíthatta (a kulcs egyszer használható): a játéknak átadott frissebbel is próbáljuk
		var masik := _game_session_refresh_token()
		if masik != "" and masik != kulcs: r = await _acc_try_refresh(masik)
	_acc_megujitas_fut = false
	if int(r[0]) == 200 and r[1] is Dictionary and str((r[1] as Dictionary).get("access_token", "")) != "":
		_acc_store_session(r[1])
		return true
	return false

# A tényleges HTTP-kérés (a tesztek ezt cserélik le). A fiókszerverhez MINDIG ellenőrzött tanúsítvánnyal
# megyünk – az iskolai hálózat mód (insecure_tls) itt nem számít: jelszó és belépési kulcs utazik rajta.
func _acc_keres(method: int, path: String, body = null, token: String = "") -> Array:
	var req := HTTPRequest.new()
	req.timeout = acc_timeout
	add_child(req)
	req.set_https_proxy(proxy_host, proxy_port)
	req.set_http_proxy(proxy_host, proxy_port)
	req.set_tls_options(TLSOptions.client())
	var headers := ["apikey: " + ACCOUNT_ANON_KEY, "Content-Type: application/json", "User-Agent: ParthLauncher"]
	if token != "": headers.append("Authorization: Bearer " + token)
	var err := req.request(ACCOUNT_URL + path, headers, method, "" if body == null else JSON.stringify(body))
	if err != OK:
		req.queue_free()
		return [0, {}]
	var res: Array = await req.request_completed
	req.queue_free()
	# üres válasznál (időtúllépés, megszakadt kapcsolat) nem elemzünk: az a naplóba hibát írna
	var szoveg := (res[3] as PackedByteArray).get_string_from_utf8()
	var data = JSON.parse_string(szoveg) if szoveg.strip_edges() != "" else null
	var code: int = int(res[1]) if int(res[0]) == HTTPRequest.RESULT_SUCCESS else 0
	return [code, data if data != null else {}]

var acc_stay: CheckBox
var acc_refresh_mem := ""        # a munkamenet kulcsa akkor is, ha nem mentjük lemezre

# „Bejelentkezve maradok” – alapból be van kapcsolva
func _acc_stay_on() -> bool:
	return bool(cfg.get_value("account", "maradjak", true))

func _acc_store_session(data: Dictionary) -> void:
	acc_token = str(data.get("access_token", ""))
	if str(data.get("refresh_token", "")) != "": acc_refresh_mem = str(data["refresh_token"])
	# a lejárat: a Supabase „expires_at”-et (unix idő) és „expires_in”-t (másodperc) is küld
	if int(data.get("expires_at", 0)) > 0: acc_lejar = int(data["expires_at"])
	elif int(data.get("expires_in", 0)) > 0: acc_lejar = int(Time.get_unix_time_from_system()) + int(data["expires_in"])
	else: acc_lejar = 0
	var user: Dictionary = data.get("user", {}) if data.get("user") is Dictionary else {}
	if not _acc_stay_on():
		# csak a mostani futásra: a kulcs nem kerül a beállításfájlba
		cfg.set_value("account", "refresh_token", "")
		_acc_store_user(user)
		_write_game_session()
		return
	cfg.set_value("account", "refresh_token", str(data.get("refresh_token", "")))
	_acc_store_user(user)
	_write_game_session()

# A belépés válaszában jön a fiók e-mail-címe és a fiókneve (user_metadata.username)
func _acc_store_user(user: Dictionary) -> void:
	# a „Bejelentkezve maradok” kapcsoló fiók nélkül is idehív: olyankor nincs mit frissíteni
	if user.is_empty():
		cfg.save(CFG_PATH)
		return
	if user.has("email"): cfg.set_value("account", "email", str(user["email"]))
	# A fióknév a fiók adatlapjáról jön. Ha nincs (régi, név nélküli fiók), a
	# korábbi név se maradjon ott – különben más fiókjának a nevét mutatnánk.
	var meta: Dictionary = user.get("user_metadata", {}) if user.get("user_metadata") is Dictionary else {}
	cfg.set_value("account", "fioknev", str(meta.get("username", "")))
	cfg.save(CFG_PATH)

# A fiókot átadjuk a játékoknak: a Kard és Mágia boltjához és érméihez, és MINDEN játék
# felhő-mentéséhez (scripts/felho_mentes.gd: a mentések a fiókhoz kötve, nem a géphez).
# A játék adatmappájába írunk egy kis fájlt; kijelentkezéskor töröljük.
# Kulcs: a játék azonosítója (GAMES); érték: a játék adatmappájának neve (a project.godot config/name-je).
const SESSION_GAMES := {"kard_es_magia": "Kard és Mágia", "tollas_vegzet": "Állati Balhé", "ebenkarika": "Ébenkarika", "rumos_kocka": "Rumos Kocka", "rubicon": "Rubicon", "egi_fosztogatok": "Égi Fosztogatók", "merjuk_meg": "Mérjük Meg!", "heptarchia": "Heptarchia", "birodalom": "Birodalom",
	"antiquitas": "Antiquitas", "saecula": "Saecula", "templomos": "Templomos", "parthai": "ParthAI"}

# Átnevezett játék régi adatmappája: amíg megvan (a régebbi játékváltozat még ezt használja), oda is írunk.
# Az új változat induláskor átveszi a régi mappa tartalmát, és törli azt.
const SESSION_REGI := {"tollas_vegzet": "Tollas Végzet"}

# A fiók.json-utak. Írni (csak_telepitett = true) csak a TELEPÍTETT játékoknak írunk – a titkosak közül is
# csak annak, amelyikhez a fióknak most is van hozzáférése –, így a nem telepített (vagy titkos) játékoknak
# nem hozunk létre adatmappát. Olvasáshoz és törléshez (csak_telepitett = false) minden meglévő mappa számít.
func _game_session_paths(csak_telepitett: bool = false) -> Array:
	var out := []
	for key in SESSION_GAMES:
		var k := str(key)
		if csak_telepitett and not _session_kap(k): continue
		var p := _game_session_path(str(SESSION_GAMES[key]))
		if csak_telepitett or DirAccess.dir_exists_absolute(p.get_base_dir()): out.append(p)
	for key in SESSION_REGI:
		var k := str(key)
		if csak_telepitett and not _session_kap(k): continue
		var p := _game_session_path(str(SESSION_REGI[key]))
		if DirAccess.dir_exists_absolute(p.get_base_dir()): out.append(p)
	return out

# Kap-e munkamenetet a játék: telepítve van (és nem törölték), titkos játéknál a fióknak hozzáférése is van
func _session_kap(key: String) -> bool:
	if _torolt(key) or _installed_of(key) == "": return false
	var g := _game_by_key(key)
	if bool(g.get("titkos", false)) and not _titkos.has(key): return false
	return true

func _game_session_path(user_dir: String) -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(user_dir).path_join("fiok.json")

func _write_game_session() -> void:
	if not _acc_logged_in(): return
	var payload := {
		"url": ACCOUNT_URL, "anon": ACCOUNT_ANON_KEY,
		"email": _acc_email(),
		"fioknev": _acc_user(),
		"access_token": acc_token,
		"refresh_token": acc_refresh_mem if acc_refresh_mem != "" else str(cfg.get_value("account", "refresh_token", "")),
		"mentve": int(Time.get_unix_time_from_system()),
	}
	for p: String in _game_session_paths(true):
		DirAccess.make_dir_recursive_absolute(p.get_base_dir())
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload))
			f.close()

func _clear_game_session() -> void:
	for p: String in _game_session_paths():
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

# Induláskor: a mentett munkamenet frissítése, és a fiók kiegészítőinek betöltése.
# A játékok ugyanazt a fiókot használják, és a kiszolgáló minden megújításkor ÚJ kulcsot ad –
# ezért ha a mi kulcsunk már elavult, megnézzük a játéknak átadott fájlban lévő frissebbet is.
func _acc_refresh() -> void:
	if not _acc_logged_in(): return
	# amíg ez fut, a többi kérés nem indít saját megújítást (a kulcs egyszer használható): megvárja ezt
	_acc_megujitas_fut = true
	var r := await _acc_try_refresh(str(cfg.get_value("account", "refresh_token", "")))
	if int(r[0]) != 200:
		var masik := _game_session_refresh_token()
		if masik != "" and masik != str(cfg.get_value("account", "refresh_token", "")):
			r = await _acc_try_refresh(masik)
	_acc_megujitas_fut = false
	if int(r[0]) == 200 and r[1] is Dictionary:
		_acc_store_session(r[1])
		await _acc_sync()
	elif int(r[0]) >= 400:
		# a belépés lejárt: a fiókot megjegyezzük, csak újra be kell jelentkezni
		acc_token = ""
		cfg.set_value("account", "refresh_token", "")
		cfg.save(CFG_PATH)
		_status("A belépésed lejárt. Jelentkezz be újra a játékhoz.", S.GOLD_LIGHT)
	_refresh_account_ui()

func _acc_try_refresh(token: String) -> Array:
	if token == "": return [0, {}]
	return await _acc_call(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token",
		{"refresh_token": token})

# A játéknak átadott fájlban lehet frissebb kulcs (a játék is megújíthatta)
# (több játék is megújíthatta: a LEGUTÓBB mentett fájl kulcsa az érvényes)
func _game_session_refresh_token() -> String:
	var legjobb := ""
	var mikor := -1.0
	for p: String in _game_session_paths():
		if not FileAccess.file_exists(p): continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and str(d.get("refresh_token", "")) != "" and float(d.get("mentve", 0)) > mikor:
			mikor = float(d.get("mentve", 0))
			legjobb = str(d["refresh_token"])
	return legjobb

# A fiók kiegészítői: ezek „megvásároltak” lesznek (a ParthLauncher.cfg-ben ACC_LICENSE jellel)
func _acc_sync() -> void:
	if acc_token == "": return
	var r := await _acc_call(HTTPClient.METHOD_GET, "/rest/v1/entitlements?select=dlc_key", null, acc_token)
	# Némán nem térünk vissza: ha nem sikerül lekérdezni a fiók kiegészítőit, a
	# játékos csak annyit látna, hogy „nincs semmim” – pedig lehet, hogy csak a
	# hálózat vagy a lejárt belépés a baj.
	if int(r[0]) == 0:
		_status("A fiókod kiegészítőit most nem sikerült lekérdezni (nincs kapcsolat). A meglévők megmaradnak.", S.GOLD_LIGHT)
		return
	if int(r[0]) == 401 or int(r[0]) == 403:
		_status("A belépésed lejárt, ezért a fiókod kiegészítői nem jelennek meg. Jelentkezz be újra.", S.GOLD_LIGHT)
		return
	if int(r[0]) != 200 or not r[1] is Array:
		_status("A fiókod kiegészítőit nem sikerült lekérdezni (hiba %d)." % int(r[0]), S.GOLD_LIGHT)
		return
	var owned := {}
	for row in r[1]:
		if row is Dictionary: owned[str(row.get("dlc_key", ""))] = true
	# A fiókrendszer előtt beváltott, GÉPHEZ kötött kulcsokat felküldjük a fiókba
	var atkerult := await _acc_migrate_local_keys(owned)
	if atkerult > 0:
		_status("%d korábban ezen a gépen beváltott kulcsot átkötöttünk a fiókodhoz (%s) – mostantól minden gépeden megjelenik."
			% [atkerult, _acc_nev()], S.GREEN)
	for game_key in DLCS:
		for d in DLCS[game_key]:
			var sect := "dlc:" + str(d["key"])
			var have := str(cfg.get_value(sect, "license", ""))
			if owned.has(str(d["key"])):
				if have == "": cfg.set_value(sect, "license", ACC_LICENSE)
			elif have == ACC_LICENSE:
				cfg.set_value(sect, "license", "")
	cfg.save(CFG_PATH)
	_dlc_egyeztet()          # a telepített csomagok a belépett fiók jogaihoz igazodnak
	await _dlc_jog_frissit()     # a játéknak szóló aláírt igazolás és a legújabb kiadások
	_refresh_dlc()
	_check_dlc_updates()
	await _titkos_frissit()      # admin fióknak a fejlesztés alatt álló játékok is

# Régi, GÉPHEZ kötött kulcsok átemelése a fiókba.
#
# A fiókrendszer (v1.24) előtt a „Van kulcsom” a kulcsot csak ebbe a gépbe írta be
# (ParthLauncher.cfg → [dlc:<kulcs>] license), a szerver nem tudott róla. Ezért aki
# akkor váltotta be a kulcsát, az másik gépen – ugyanabba a fiókba belépve is –
# hiába kereste a kiegészítőt: nem jelent meg.
#
# Ha ilyen kulcsot találunk, csendben felküldjük a claim-license függvénynek.
# Onnantól a fiókhoz tartozik, és minden gépen előjön. A `owned` szótárt is
# frissítjük, hogy a hívó rögtön megvásároltnak lássa.
func _acc_migrate_local_keys(owned: Dictionary) -> int:
	var atkerult := 0
	for game_key in DLCS:
		for d in DLCS[game_key]:
			var kulcs := str(d["key"])
			if owned.has(kulcs): continue
			var helyi := str(cfg.get_value("dlc:" + kulcs, "license", ""))
			# üres = nincs; ACC_LICENSE = már a fiókból jön, nincs mit átkötni
			if helyi == "" or helyi == ACC_LICENSE: continue
			var r := await _acc_call(HTTPClient.METHOD_POST, "/functions/v1/claim-license",
				{"dlc": kulcs, "license_key": helyi}, acc_token)
			var code := int(r[0])
			if code == 200:
				owned[kulcs] = true
				atkerult += 1
			elif code == 409:
				# a kulcs már egy MÁSIK fiókhoz tartozik: itt hagyjuk, de szólunk
				_status("A(z) %s kulcsa egy másik fiókhoz van kötve, ezért ehhez a fiókhoz nem került át." % str(d["name"]),
					S.GOLD_LIGHT)
	return atkerult

# Egy beküldés egyszerre: a kérés alatt egy újabb Enter vagy kattintás ne küldje el másodszor
# (a második regisztráció a sikeres első után hibaüzenetet írna ki, és még egy levelet kérne).
var _acc_kuldes_fut := false

func _acc_login(signup: bool) -> void:
	if _acc_kuldes_fut: return
	_acc_kuldes_fut = true
	await _acc_login_fut(signup)
	_acc_kuldes_fut = false

func _acc_login_fut(signup: bool) -> void:
	var user := acc_user_edit.text.strip_edges()
	var email := acc_email_edit.text.strip_edges()
	var pw := acc_pass_edit.text
	if signup:
		if user == "" or email == "" or pw == "":
			acc_status.text = "A regisztrációhoz mindhárom mező kell: fióknév, e-mail-cím és jelszó."
			return
		if not _acc_user_ok(user):
			acc_status.text = "A fióknév 3–20 karakter legyen, és csak betűt, számot, aláhúzást vagy kötőjelet tartalmazzon."
			return
		if not ("@" in email and "." in email):
			acc_status.text = "Az e-mail-cím nem jónak tűnik. Ide küldjük a megerősítő levelet."
			return
		if pw.length() < 8:
			acc_status.text = "A jelszó legalább 8 karakter legyen."
			return
	else:
		# Belépéshez a fióknév kell. A régi fiókoknak nincs nevük: nekik a felső
		# mezőbe az e-mail-címük is jó – ha üresen hagyják, az e-mail mezőt nézzük.
		if user == "" or pw == "":
			acc_status.text = "Add meg a fióknevedet és a jelszavadat."
			return
	if signup:
		# A nevet előbb megnézzük: a regisztráció úgyis elbukna foglalt néven,
		# de akkor a levelet is hiába küldenénk ki.
		acc_status.text = "Fióknév ellenőrzése…"
		var sz := await _acc_call(HTTPClient.METHOD_POST, "/rest/v1/rpc/fioknev_szabad", {"nev": user})
		if int(sz[0]) == 200 and sz[1] is bool and not bool(sz[1]):
			acc_status.text = "Ezt a fióknevet már valaki használja. Válassz másikat."
			return
	acc_status.text = "Regisztráció…" if signup else "Belépés…"
	var r: Array
	if signup:
		r = await _acc_call(HTTPClient.METHOD_POST, "/auth/v1/signup",
			{"email": email, "password": pw, "data": {"username": user}})
	else:
		# A fióknévhez tartozó e-mail-címet csak a szerver tudja kikeresni
		r = await _acc_call(HTTPClient.METHOD_POST, "/functions/v1/login-nev",
			{"nev": user, "password": pw})
		# Ha a fióknévvel belépő függvény még nincs telepítve a szerverre, senki
		# ne rekedjen kint: e-mail-címmel a régi úton is beengedjük.
		if int(r[0]) == 404:
			if "@" in user:
				r = await _acc_call(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password",
					{"email": user, "password": pw})
			else:
				acc_pass_edit.text = ""
				acc_status.text = "A fióknévvel belépés most nem érhető el. Írd be a fiókod e-mail-címét a felső mezőbe, és azzal lépj be."
				return
	var code := int(r[0])
	var data: Dictionary = r[1] if r[1] is Dictionary else {}
	acc_pass_edit.text = ""
	if code == 0:
		acc_status.text = "Nem sikerült elérni a szervert. Van internet?"
		return
	if code >= 400:
		var hiba := str(data.get("error", ""))
		var msg := str(data.get("msg", data.get("error_description", data.get("message", ""))))
		if hiba == "nincs_megerositve" or msg.to_lower().contains("confirm"):
			acc_status.text = "Előbb erősítsd meg az e-mail-címedet (nézd meg a leveleidet – a Spam / Levélszemét mappát is)."
		elif hiba == "felfuggesztve" or msg.to_lower().contains("banned"):
			acc_status.text = "Ezt a fiókot felfüggesztettük. Ha szerinted tévedés, írj nekünk a honlapon."
		elif msg.to_lower().contains("already"):
			acc_status.text = "Ezzel az e-mail-címmel már van fiók – lépj be (lent: „Van már fiókom – belépés”)."
		elif msg.to_lower().contains("duplicate") or msg.to_lower().contains("profiles"):
			acc_status.text = "Ezt a fióknevet már valaki használja. Válassz másikat."
		elif code == 429:
			acc_status.text = "Túl sok próbálkozás rövid időn belül. Várj egy percet, és próbáld újra."
		elif code >= 500:
			# a szerver oldali hiba nem a felhasználó hibája: ne írjuk ki, hogy rossz a jelszó
			acc_status.text = "A fiókszerver most hibát jelzett (%d). Próbáld újra pár perc múlva." % code
		elif signup:
			acc_status.text = "A regisztráció nem sikerült. Nézd meg az e-mail-címet és a jelszót, aztán próbáld újra."
		else:
			acc_status.text = "Nem sikerült: hibás fióknév vagy jelszó. Ha a jelszavadat elfelejtetted, kattints lent az „Elfelejtett jelszó” linkre."
		return
	if data.has("access_token"):
		_acc_store_session(data)
		acc_status.text = ""
		acc_popup.hide()
		_status("Belépve: %s. A fiókodhoz tartozó kiegészítők betöltése…" % _acc_nev(), S.GREEN)
		await _acc_sync()
		_refresh_account_ui()
	else:
		# regisztráció e-mail-megerősítéssel
		cfg.set_value("account", "fioknev", user)
		cfg.set_value("account", "email", email)
		cfg.save(CFG_PATH)
		_acc_mod_valt("belepes")     # a megerősítés után innen rögtön be lehet lépni
		acc_status.text = "Kész: a fiókneved „%s”. Elküldtük a megerősítő levelet a(z) %s címre – kattints a benne lévő linkre, aztán lépj be a fiókneveddel.\nHa nem látod, nézd meg a Spam / Levélszemét mappát is – a levél a ParthLaunchertől jön." % [user, email]

# Elfelejtett jelszó: a szerver levelet küld, amelynek linkje a weboldalra visz (ott adható meg az új jelszó)
func _acc_forgot() -> void:
	var email := acc_email_edit.text.strip_edges()
	if not ("@" in email and "." in email):
		acc_status.text = "Írd be a fiókod e-mail-címét, oda küldjük a levelet."
		return
	if _acc_kuldes_fut: return
	_acc_kuldes_fut = true
	acc_status.text = "Levél küldése…"
	var r := await _acc_call(HTTPClient.METHOD_POST, "/auth/v1/recover?redirect_to=" + ACCOUNT_RESET_PAGE.uri_encode(), {"email": email})
	_acc_kuldes_fut = false
	var code := int(r[0])
	if code == 0:
		acc_status.text = "Nem sikerült elérni a szervert. Van internet?"
	elif code == 429:
		acc_status.text = "Túl sok kérés rövid időn belül. Várj egy percet, és próbáld újra."
	elif code >= 400:
		acc_status.text = "Nem sikerült elküldeni a levelet. Próbáld újra később."
	else:
		acc_status.text = "Ha van fiók ezzel a címmel, elküldtük a levelet: a benne lévő gombbal új jelszót állíthatsz be.\nHa nem látod, nézd meg a Spam / Levélszemét mappát is."

func _acc_logout(silent: bool = false) -> void:
	acc_token = ""
	acc_lejar = 0
	acc_refresh_mem = ""
	cfg.set_value("account", "refresh_token", "")
	_clear_game_session()
	for game_key in DLCS:
		for d in DLCS[game_key]:
			if str(cfg.get_value("dlc:" + str(d["key"]), "license", "")) == ACC_LICENSE:
				cfg.set_value("dlc:" + str(d["key"]), "license", "")
	cfg.save(CFG_PATH)
	_dlc_egyeztet()              # a fiókból jött kiegészítők csomagja is félrekerül
	_dlc_jog_torol()             # és a játék igazolása is megszűnik
	_titkos.clear()              # a fejlesztés alatt álló játékok eltűnnek a listából
	_titkos_lathatosag()
	_refresh_dlc()
	_refresh_account_ui()
	if not silent: _status("Kijelentkeztél.", S.TEXT)

var acc_mod := "belepes"          # belepes / regisztracio / jelszo
var acc_mod_cim: Label
var acc_fo_gomb: Button
var acc_link1: Button
var acc_link2: Button

func _acc_mod_valt(mod: String) -> void:
	acc_mod = mod
	var reg := mod == "regisztracio"
	var jel := mod == "jelszo"
	acc_mod_cim.text = {"belepes": "Belépés", "regisztracio": "Új fiók", "jelszo": "Elfelejtett jelszó"}[mod]
	acc_user_edit.visible = not jel
	acc_user_edit.placeholder_text = "fióknév (3–20 karakter)" if reg else "fióknév"
	acc_email_edit.visible = reg or jel
	acc_email_edit.placeholder_text = "e-mail-cím (ide küldjük a megerősítő levelet)" if reg else "a fiókod e-mail-címe"
	acc_pass_edit.visible = not jel
	acc_pass_edit.placeholder_text = "jelszó (legalább 8 karakter)" if reg else "jelszó"
	acc_fo_gomb.text = {"belepes": "Belépés", "regisztracio": "Regisztráció", "jelszo": "Levél küldése"}[mod]
	acc_stay.visible = not jel
	acc_link1.text = "Még nincs fiókom – regisztráció" if mod == "belepes" else "Van már fiókom – belépés"
	acc_link2.visible = mod == "belepes"
	if acc_status != null: acc_status.text = ""
	if acc_popup != null and acc_popup.visible:
		_acc_ablak_igazit()
		(acc_email_edit if jel else acc_user_edit).grab_focus.call_deferred()

# Tab / Shift+Tab a fiókablakban: a látható mezők sorban, majd a fő gomb, onnan vissza az elsőre
# (a Godot magától a pipára és a linkekre is továbblépne).
func _acc_tab(ev: InputEvent, c: Control) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.keycode != KEY_TAB: return
	var sor: Array[Control] = []
	for m: Control in [acc_user_edit, acc_email_edit, acc_pass_edit, acc_fo_gomb]:
		if m.is_visible_in_tree(): sor.append(m)
	var i := sor.find(c)
	if i < 0: return
	var lep := -1 if k.shift_pressed else 1
	sor[(i + lep + sor.size()) % sor.size()].grab_focus()
	c.accept_event()

# A nagy gomb (és az Enter) az aktuális állapot műveletét végzi
func _acc_kuld() -> void:
	match acc_mod:
		"regisztracio": _acc_login(true)
		"jelszo": _acc_forgot()
		_: _acc_login(false)

func _build_account_popup() -> void:
	acc_popup = PopupPanel.new()
	add_child(acc_popup)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(520, 0)
	v.add_theme_constant_override("separation", 8)
	acc_popup.add_child(v)
	v.add_child(S.make_title("Fiók", 24, S.GOLD_LIGHT))
	var info := Label.new()
	info.text = "Egy fiók mindegyik játékhoz. Belépni a fiókneveddel és a jelszavaddal lehet. A megvásárolt kiegészítők és a boltban vett részek a fiókodhoz kötődnek: bármelyik gépen belépve megjelennek. Vásárláskor ugyanazt az e-mail-címet add meg a Gumroadon."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(520, 0)
	info.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	v.add_child(info)
	var login := VBoxContainer.new()
	login.add_theme_constant_override("separation", 6)
	v.add_child(login)
	acc_login_box = login
	# Három állapot (_acc_mod_valt): BELÉPÉS – fióknév + jelszó; REGISZTRÁCIÓ – fióknév +
	# e-mail-cím + jelszó; ELFELEJTETT JELSZÓ – csak az e-mail-cím. A régi, fióknév nélküli
	# fiókok a fióknév mezőbe az e-mail-címüket írva ugyanúgy be tudnak lépni.
	acc_mod_cim = Label.new()
	acc_mod_cim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	acc_mod_cim.add_theme_font_size_override("font_size", 18)
	acc_mod_cim.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	login.add_child(acc_mod_cim)
	acc_user_edit = LineEdit.new()
	acc_user_edit.custom_minimum_size = Vector2(0, 36)
	acc_user_edit.add_theme_color_override("font_placeholder_color", Color(0.42, 0.32, 0.22))
	acc_user_edit.text_submitted.connect(func(_t): _acc_kuld())
	login.add_child(acc_user_edit)
	acc_email_edit = LineEdit.new()
	acc_email_edit.placeholder_text = "e-mail-cím"
	acc_email_edit.custom_minimum_size = Vector2(0, 36)
	acc_email_edit.add_theme_color_override("font_placeholder_color", Color(0.42, 0.32, 0.22))
	acc_email_edit.text_submitted.connect(func(_t): _acc_kuld())
	login.add_child(acc_email_edit)
	acc_pass_edit = LineEdit.new()
	acc_pass_edit.secret = true
	acc_pass_edit.custom_minimum_size = Vector2(0, 36)
	acc_pass_edit.add_theme_color_override("font_placeholder_color", Color(0.42, 0.32, 0.22))
	acc_pass_edit.text_submitted.connect(func(_t): _acc_kuld())
	login.add_child(acc_pass_edit)
	acc_fo_gomb = _button(login, "Belépés", _acc_kuld)
	acc_fo_gomb.custom_minimum_size = Vector2(0, 40)
	for c: Control in [acc_user_edit, acc_email_edit, acc_pass_edit, acc_fo_gomb]:
		c.gui_input.connect(_acc_tab.bind(c))
	# „Bejelentkezve maradok”: a belépés a gépen marad, és induláskor magától megújul.
	acc_stay = _checkbox(login, "Bejelentkezve maradok ezen a gépen", _acc_stay_on(), func(on: bool):
		cfg.set_value("account", "maradjak", on)
		cfg.save(CFG_PATH)
		if not on:
			cfg.set_value("account", "refresh_token", "")
			cfg.save(CFG_PATH)
			_clear_game_session()
			acc_status.text = "Rendben: kilépés után újra be kell jelentkezned."
		else:
			_acc_store_session({"access_token": acc_token, "refresh_token": acc_refresh_mem})
			acc_status.text = "Rendben: legközelebb magától belépve maradsz.")
	acc_stay.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	# a másik két állapotba vivő linkek (a feliratuk állapotonként változik)
	acc_link1 = _button(login, "", func(): _acc_mod_valt("regisztracio" if acc_mod == "belepes" else "belepes"))
	acc_link2 = _button(login, "Elfelejtett jelszó", func(): _acc_mod_valt("jelszo"))
	for l in [acc_link1, acc_link2]:
		l.flat = true
		l.custom_minimum_size = Vector2(0, 28)
		l.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	_acc_mod_valt("belepes")
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", 6)
	v.add_child(out)
	acc_out_box = out
	acc_who = Label.new()
	acc_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	acc_who.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # a hosszú e-mail-cím is kiférjen
	acc_who.custom_minimum_size = Vector2(520, 0)
	acc_who.add_theme_color_override("font_color", S.GREEN)
	out.add_child(acc_who)
	# Kézi újralekérdezés: ha a fiók kiegészítői egyszer nem jöttek át (hálózat,
	# lejárt belépés), ne kelljen újraindítani a launchert.
	var ujra := _button(out, "Kiegészítők frissítése a fiókból", func():
		acc_status.text = "Lekérdezés…"
		await _acc_sync()
		acc_status.text = "Kész. Ha valamit így sem látsz, írj nekünk a fiókod e-mail-címéről.")
	ujra.tooltip_text = "Újra lekéri a fiókodhoz tartozó kiegészítőket, és a korábban ezen a gépen beváltott kulcsokat a fiókodhoz köti."
	_button(out, "Kijelentkezés", func():
		_acc_logout()
		acc_popup.hide())
	acc_status = Label.new()
	acc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acc_status.custom_minimum_size = Vector2(520, 0)
	acc_status.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	v.add_child(acc_status)
	_button(v, "Bezárás", func(): acc_popup.hide())

func _open_account() -> void:
	if acc_popup == null: _build_account_popup()
	_acc_mod_valt("belepes")
	acc_status.text = ""
	acc_user_edit.text = _acc_user()
	acc_email_edit.text = _acc_email()
	_refresh_account_ui()
	# a tartalomhoz igazodó méret (a rejtett rész ne hagyjon üres helyet)
	acc_popup.size = Vector2i(560, 0)
	acc_popup.reset_size()
	acc_popup.popup_centered()
	if not acc_status.has_meta("igazit"):
		acc_status.set_meta("igazit", true)
		acc_status.resized.connect(func(): _acc_ablak_igazit.call_deferred())
	if not _acc_logged_in(): acc_user_edit.grab_focus()

# A fiókablak a tartalmához méreteződik, és mindig a főablakon belül, középen marad (a hosszú
# üzenettől – pl. a regisztráció utáni – se lógjon le a képernyő aljáról)
func _acc_ablak_igazit() -> void:
	if acc_popup == null or not acc_popup.visible: return
	acc_popup.reset_size()
	var hely := get_viewport().get_visible_rect().size
	var m := Vector2(acc_popup.size)
	acc_popup.position = Vector2i(((hely - m) / 2.0).max(Vector2(8, 8)).round())

func _refresh_account_ui() -> void:
	if acc_popup != null:
		acc_login_box.visible = not _acc_logged_in()
		acc_out_box.visible = _acc_logged_in()
		acc_who.text = "Belépve: " + _acc_nev()
	_refresh_dlc()
	_refresh_labels()   # a nagy gomb: belépés előtt „Bejelentkezés”, utána „Indítás”

# Játszani csak bejelentkezve lehet (a két nagy játékkal és a minijátékkal is).
# Ha nincs belépve, megnyitja a fiókablakot, és igazat ad vissza.
func _need_login() -> bool:
	if not _acc_enabled() or _acc_logged_in(): return false
	_status("A játékhoz jelentkezz be vagy regisztrálj – egy fiók mindegyik játékhoz.", S.GOLD_LIGHT)
	_open_account()
	return true

func _buy_dlc(d: Dictionary) -> void:
	var url := str(d["store_url"])
	if url == "":
		_status("A(z) %s még nem kapható – a bolt hamarosan megnyílik." % str(d["name"]), S.GOLD_LIGHT)
		return
	OS.shell_open(url)
	_status("A vásárlási oldal megnyílt a böngészőben. Fizetés után add meg a kapott kulcsot („Van kulcsom”).", S.GOLD_LIGHT)

func _build_license_popup() -> void:
	if license_popup != null and is_instance_valid(license_popup): license_popup.queue_free()
	license_popup = PopupPanel.new()
	add_child(license_popup)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(560, 0)
	v.add_theme_constant_override("separation", 8)
	license_popup.add_child(v)
	lic_title = S.make_title("Licenckulcs beváltása", 24, S.GOLD_LIGHT)
	v.add_child(lic_title)
	var l := Label.new()
	l.text = "Írd be (vagy másold be) a vásárlás után e-mailben kapott licenckulcsot:"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560     # szélesség nélkül a sortörő címke túl magasnak méri magát
	l.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	v.add_child(l)
	lic_edit = LineEdit.new()
	lic_edit.placeholder_text = "XXXXXXXX-XXXXXXXX-XXXXXXXX-XXXXXXXX"
	lic_edit.custom_minimum_size = Vector2(0, 36)
	lic_edit.text_submitted.connect(func(_t): _redeem_license())
	v.add_child(lic_edit)
	lic_status = Label.new()
	lic_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lic_status.custom_minimum_size.x = 560
	lic_status.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	v.add_child(lic_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_button(row, "Beváltás", _redeem_license).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row, "Mégse", func(): license_popup.hide()).size_flags_horizontal = SIZE_EXPAND_FILL

## A kódbeváltó ablak. d: ha egy kártyáról nyílik, azzal a kiegészítővel kezdjük a próbát;
## üresen (a fejléc gombjáról) bármelyik kiegészítő kulcsa jó – az indító kitalálja, melyiké.
func _open_license(d: Dictionary) -> void:
	lic_dlc = d
	lic_title.text = "Kód beváltása" if d.is_empty() else "%s – licenckulcs" % str(d["name"])
	lic_edit.text = ""
	lic_status.text = "Bármelyik kiegészítő kulcsa beírható: az indító felismeri, melyikhez tartozik." if d.is_empty() else ""
	license_popup.reset_size()
	license_popup.popup_centered()
	lic_edit.grab_focus()

# A kipróbálandó kiegészítők sorrendje: a kártyáé (ha arról nyílt), aztán a kiválasztott játéké, aztán a többi
func _license_candidates() -> Array:
	var r: Array = []
	var mind := _all_dlcs()
	if not lic_dlc.is_empty():
		for d in mind:
			if str(d["key"]) == str(lic_dlc["key"]): r.append(d)
	for d in mind:
		if r.has(d): continue
		for x in _dlcs():
			if str(x["key"]) == str(d["key"]): r.append(d)
	for d in mind:
		if not r.has(d): r.append(d)
	return r

func _redeem_license() -> void:
	var key := lic_edit.text.strip_edges()
	if key == "" or dlc_busy: return
	dlc_busy = true
	lic_status.text = "Ellenőrzés…"
	var eredmeny: Dictionary
	if _acc_enabled(): eredmeny = await _acc_claim_any(key)
	else: eredmeny = await _gumroad_claim_any(key)
	dlc_busy = false
	var d: Dictionary = eredmeny.get("dlc", {})
	match str(eredmeny.get("status", "")):
		"ok":
			license_popup.hide()
			var hol := " (%s)" % str(d.get("_game", "")) if str(d.get("_game", "")) != "" else ""
			var fiok := " – a fiókodhoz került (%s)" % _acc_nev() if _acc_enabled() else ""
			_status("Aktiválva: %s%s%s. Köszönjük a vásárlást!" % [str(d.get("name", "")), hol, fiok], S.GREEN)
			if _acc_enabled(): await _acc_sync()
			_refresh_dlc()
			_check_dlc_updates()
		"login":
			lic_status.text = "A kulcsot a fiókodhoz kötjük: előbb jelentkezz be (vagy regisztrálj)."
			license_popup.hide()
			_open_account()
		"expired": lic_status.text = "A belépés lejárt – jelentkezz be újra."
		"taken": lic_status.text = "Ez a(z) %s kulcsa, de már egy másik fiókhoz kötötték." % str(d.get("name", ""))
		"used": lic_status.text = "Ez a(z) %s kulcsa, de már beváltották. Egy licenckulcs csak egyszer használható – ha a tiéd, és új gépre telepítesz, írj nekünk." % str(d.get("name", ""))
		"net": lic_status.text = "Nem sikerült elérni az ellenőrző szervert. Van internet?"
		_: lic_status.text = "Ez a kulcs egyik kiegészítőhöz sem érvényes. Ellenőrizd, hogy pontosan másoltad-e."

# Fiókkal: a szerver sorra ellenőrzi a kiegészítőkkel (a rossz párosítás csak „invalid_key”, nincs mellékhatása)
func _acc_claim_any(key: String) -> Dictionary:
	if not _acc_logged_in() or acc_token == "": return {"status": "login"}
	for d in _license_candidates():
		lic_status.text = "Ellenőrzés… (%s)" % str(d["name"])
		var r := await _acc_call(HTTPClient.METHOD_POST, "/functions/v1/claim-license",
			{"dlc": str(d["key"]), "license_key": key}, acc_token)
		var data: Dictionary = r[1] if r[1] is Dictionary else {}
		match int(r[0]):
			200: return {"status": "ok", "dlc": d}
			0: return {"status": "net"}
			401: return {"status": "expired"}
		match str(data.get("error", "")):
			"key_taken": return {"status": "taken", "dlc": d}
			"not_logged_in": return {"status": "expired"}
	return {"status": "invalid"}

# Fiók nélkül: a Gumroad nyilvános licenc-szolgáltatása, termékenként. Csak az érvényes
# párosítás növeli a használatszámot (egy kulcs csak egyszer váltható be).
func _gumroad_claim_any(key: String) -> Dictionary:
	for d in _license_candidates():
		var pid := str(d.get("gumroad_product_id", ""))
		if pid == "": continue
		lic_status.text = "Ellenőrzés… (%s)" % str(d["name"])
		var req := HTTPRequest.new()
		add_child(req)
		var body := "product_id=%s&license_key=%s&increment_uses_count=true" % [pid.uri_encode(), key.uri_encode()]
		if req.request(GUMROAD_VERIFY, ["User-Agent: ParthLauncher", "Content-Type: application/x-www-form-urlencoded"],
				HTTPClient.METHOD_POST, body) != OK:
			req.queue_free()
			return {"status": "net"}
		var v: Array = await req.request_completed
		req.queue_free()
		if int(v[0]) != HTTPRequest.RESULT_SUCCESS: return {"status": "net"}
		var data = JSON.parse_string((v[3] as PackedByteArray).get_string_from_utf8())
		var purchase: Dictionary = data.get("purchase", {}) if data is Dictionary else {}
		var ok: bool = data is Dictionary and bool(data.get("success", false)) and int(v[1]) < 400 \
			and not bool(purchase.get("refunded", false)) and not bool(purchase.get("chargebacked", false)) \
			and not bool(purchase.get("disputed", false))
		if not ok: continue
		# (a Gumroad próbavásárlásának kulcsa – csak az eladó saját fiókjából – is beváltható, a teszteléshez)
		if int(data.get("uses", 1)) > 1: return {"status": "used", "dlc": d}
		cfg.set_value("dlc:" + str(d["key"]), "license", key)
		cfg.save(CFG_PATH)
		return {"status": "ok", "dlc": d}
	return {"status": "invalid"}

# ── Védett kiegészítők (dlc-access szerverfüggvény) ─────────────
# A csomagok egy PRIVÁT tárolóban vannak: a letöltési linket (néhány percig érvényes) és a játéknak
# szóló, aláírt jogosultsági igazolást a szerver adja, csak a bejelentkezett, jogosult fióknak.
# Az igazolás a játék adatmappájába kerül (<user_dir>/dlc_jog.json); a játék csak az abban
# felsorolt, erre a gépre szóló, le nem járt csomagokat tölti be (lásd a játék DLC.gd-jét).
var _vedett_latest := {}          # kiegészítő -> [címke, ""] a szerver szerint (a frissítéshez)

func _dlc_game_of(d: Dictionary) -> String:
	for game_key in DLCS:
		for x in DLCS[game_key]:
			if str(x["key"]) == str(d["key"]): return str(game_key)
	return ""

func _dlc_jog_path(user_dir: String) -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(user_dir).path_join("dlc_jog.json")

# {} ha nincs belépés; {"_code": n} ha a szerver hibát adott
func _acc_dlc_access(game_key: String, download: String = "") -> Dictionary:
	if acc_token == "": return {}
	var body := {"game": game_key, "machine": OS.get_unique_id()}
	if download != "": body["download"] = download
	var r := await _acc_call(HTTPClient.METHOD_POST, "/functions/v1/dlc-access", body, acc_token)
	if int(r[0]) != 200 or not r[1] is Dictionary:
		var hiba: Dictionary = r[1] if r[1] is Dictionary else {}
		return {"_code": int(r[0]), "_error": str(hiba.get("error", "")), "_github": int(hiba.get("github", 0))}
	return r[1]

# Az igazolás megújítása minden játékhoz, amelynek vannak kiegészítői (belépéskor, induláskor)
func _dlc_jog_frissit() -> void:
	for game_key in DLCS:
		var lista: Array = DLCS[game_key]
		if lista.is_empty(): continue
		var r := await _acc_dlc_access(str(game_key))
		if not r.has("token"): continue
		var ut := _dlc_jog_path(str(lista[0]["user_dir"]))
		DirAccess.make_dir_recursive_absolute(ut.get_base_dir())
		var f := FileAccess.open(ut, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(r["token"]))
			f.close()
		var latest: Dictionary = r.get("latest", {}) if r.get("latest") is Dictionary else {}
		for k in latest: _vedett_latest[str(k)] = [str(latest[k]), ""]

func _dlc_jog_torol() -> void:
	for game_key in DLCS:
		var lista: Array = DLCS[game_key]
		if not lista.is_empty(): DirAccess.remove_absolute(_dlc_jog_path(str(lista[0]["user_dir"])))
	_vedett_latest.clear()

# A csomag letöltése a játék adatmappájába (a játék a következő indításkor betölti).# url / version: egy konkrét kiadás csomagja (a frissítés-ellenőrzés adja); üresen a legújabb.
func _download_dlc(d: Dictionary, url: String = "", version: String = "") -> void:
	if dlc_busy or _dlc_license(d) == "": return
	dlc_busy = true
	# a védett csomag címét mindig frissen kérjük a szervertől (néhány percig érvényes, csak a jogosultnak)
	var r := await _acc_dlc_access(_dlc_game_of(d), str(d["key"]))
	if not r.has("url"):
		dlc_busy = false
		var okok := {401: "a belépésed lejárt, jelentkezz be újra", 403: "ez a fiók nem jogosult rá",
			0: "a letöltési szerver nem érhető el"}
		var kod := int(r.get("_code", 401 if r.is_empty() else -1))
		var reszlet := str(okok.get(kod, "hiba %d" % kod))
		if str(r.get("_error", "")) != "": reszlet += " (%s%s)" % [str(r["_error"]), (", GitHub %d" % int(r["_github"])) if int(r.get("_github", 0)) > 0 else ""]
		_status("A(z) %s letöltése nem sikerült: %s." % [str(d["name"]), reszlet], S.RED)
		_refresh_dlc()
		return
	url = str(r["url"])
	if version == "": version = str(r.get("tag", ""))
	var dest := _dlc_zip_path(d)
	# ellenőrzéshez: a szerver megadhatja a csomag méretét és SHA-256-át (ha nem adja, csak a zip épségét nézzük)
	var meret := int(r.get("size", 0))
	var sha := str(r.get("sha256", "")).strip_edges().to_lower()
	var hely := _hely_hiba(meret, [dest.get_base_dir()])
	if hely != "":
		dlc_busy = false
		_status(hely, S.RED)
		_refresh_dlc()
		return
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	_refresh_dlc()
	_status("A(z) %s letöltése…" % str(d["name"]))
	for c in http_dlc.request_completed.get_connections():
		http_dlc.request_completed.disconnect(c["callable"])
	http_dlc.request_completed.connect(_on_dlc_downloaded.bind(d, dest, version, meret, sha), CONNECT_ONE_SHOT)
	http_dlc.download_file = dest + ".tmp"
	# iskolai hálózat módban csak akkor lazítunk a tanúsítvány-ellenőrzésen, ha a csomag SHA-256-a ismert
	http_dlc.set_tls_options(TLSOptions.client_unsafe() if insecure_tls and sha != "" else TLSOptions.client())
	if http_dlc.request(url, ["User-Agent: ParthLauncher"]) != OK:
		dlc_busy = false
		http_dlc.download_file = ""
		http_dlc.set_tls_options(TLSOptions.client())
		_status("A letöltést nem sikerült elindítani.", S.RED)
		_refresh_dlc()

func _on_dlc_downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, d: Dictionary, dest: String,
		version: String, meret: int = 0, sha: String = "") -> void:
	http_dlc.download_file = ""
	http_dlc.set_tls_options(TLSOptions.client())
	var tmp := dest + ".tmp"
	var zr := ZIPReader.new()
	var valid := result == HTTPRequest.RESULT_SUCCESS and code < 400 and zr.open(tmp) == OK
	if valid: zr.close()
	# méret és (ha ismert) SHA-256: a sérült vagy meghamisított csomag nem kerül a helyére
	var ell_hiba := ""
	if valid: ell_hiba = await _letoltes_hiba(tmp, meret, sha)
	dlc_busy = false
	if not valid or ell_hiba != "":
		DirAccess.remove_absolute(tmp)
		if ell_hiba != "":
			_status("A(z) %s letöltése nem sikerült: %s" % [str(d["name"]), ell_hiba], S.RED)
		elif result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			_status("A(z) %s letöltése nem sikerült: %s." % [str(d["name"]), _result_text(result)], S.RED)
		else:
			_status("A(z) %s letöltése nem sikerült (HTTP %d)." % [str(d["name"]), code], S.RED)
	else:
		DirAccess.remove_absolute(dest)
		DirAccess.rename_absolute(tmp, dest)
		var was := str(cfg.get_value("dlc:" + str(d["key"]), "version", ""))
		if version != "":
			cfg.set_value("dlc:" + str(d["key"]), "version", version)
			cfg.save(CFG_PATH)
		_refresh_dlc()
		_check_dlc_updates.call_deferred()      # ha több kiegészítőnek is van újabb változata
		_status(("A(z) %s frissítve (%s)." if was != "" else "A(z) %s telepítve (%s).") % [str(d["name"]), version]
			+ " A játék következő indításakor érvényes.", S.GREEN)
	_refresh_dlc()

# Induláskor és a „Frissítés keresése” gombra: a megvásárolt kiegészítők csomagja hiányzik-e
# (pl. új gépen), vagy van-e újabb kiadása – ha igen, magától letölti. Az összes játék
# kiegészítőjét nézi, nem csak a kiválasztottét (a csomag a játék adatmappájába kerül).
var _dlc_check_running := false

func _restore_owned_dlcs() -> void:
	_dlc_egyeztet()
	_check_dlc_updates()

# Mit tudunk a kiegészítők legfrissebb kiadásáról? kulcs -> [címke, letöltési cím].
# A kártyák ebből írják ki, hogy naprakész-e vagy van újabb – enélkül a
# frissítés csendben, láthatatlanul történt.
var dlc_latest := {}

func _check_dlc_updates() -> void:
	# a védett csomagokhoz belépés kell (a szerver ad linket és igazolást); belépéskor újra lefut
	if _dlc_check_running or dlc_busy or acc_token == "": return
	_dlc_check_running = true
	# Előbb MINDEGYIKET megkérdezzük, és csak utána töltünk: így minden kártya
	# tudja, hol tart, nem csak az, amelyiket épp frissítjük.
	var letoltendo: Array = []          # [kiegészítő, cím, címke]
	for game_key in DLCS:
		for d in DLCS[game_key]:
			if _dlc_license(d) == "": continue
			var have := str(cfg.get_value("dlc:" + str(d["key"]), "version", ""))
			var latest := await _latest_dlc_release(d)      # [címke, letöltési cím] vagy []
			if latest.is_empty():
				# a kiadások nem érhetők el: legalább a hiányzó csomagot pótoljuk
				if not _dlc_installed(d):
					letoltendo.append([d, "", ""])
				continue
			dlc_latest[str(d["key"])] = latest
			if not _dlc_installed(d) or have != str(latest[0]):
				letoltendo.append([d, str(latest[1]), str(latest[0])])
	_dlc_check_running = false
	_refresh_dlc()                      # a kártyák kiírják, mi naprakész és mi nem
	if letoltendo.is_empty(): return
	var e: Array = letoltendo[0]
	var cimke := str(e[2])
	if cimke != "":
		_status("A(z) %s új változata letöltés alatt (%s)…" % [str((e[0] as Dictionary)["name"]), cimke], S.GOLD_LIGHT)
	_download_dlc(e[0], str(e[1]), cimke)

# A csomag legújabb kiadása: [címke, letöltési cím], vagy [] ha nem sikerült lekérdezni
func _latest_dlc_release(d: Dictionary) -> Array:
	# a csomagok tárolója privát: a legújabb kiadást a szerver mondja meg (_dlc_jog_frissit)
	return _vedett_latest.get(str(d["key"]), [])

# ── Frissítés keresése ────────────────────────────────────────

func check_latest() -> void:
	if busy or repo_owner == "": return
	busy = true
	remote = {}
	_refresh_labels()
	_status("Frissítés keresése…")
	_progress(0, "")
	if bool(game().get("titkos", false)):
		_check_titkos()
		return
	_request("%s/repos/%s/%s/releases/latest" % [API, repo_owner, repo], _on_release_checked)
	# A gombnyomásra az indító a saját változatát és a kiegészítőket is újranézi.
	_check_home_launcher()
	_check_dlc_updates()

# ── Mindkét játék változata (a füleken) ───────────────────────
#
# Egyetlen könnyű kérdés játékonként: mi a legfrissebb kiadás címkéje.
# Külön HTTPRequest végzi, hogy ne akassza meg a letöltést, és sorban
# halad, mert egy csomópont egyszerre egy kérést tud.
func _sweep_versions() -> void:
	_sweep_sor.clear()
	for g in GAMES:
		if bool(g.get("titkos", false)): continue    # privát tároló: a változatát a jatek-access adja
		_sweep_sor.append(str(g["key"]))
	_sweep_next()

# ── Titkos (fejlesztés alatt álló) játékok ─────────────────────
var _titkos := {}                  # játékkulcs -> legújabb kiadás címkéje ("" ha még nincs); csak adminnak nem üres

func _titkos_elerheto(g: Dictionary) -> bool:
	return not bool(g.get("titkos", false)) or _titkos.has(str(g["key"]))

# A titkos játékok sora csak akkor látszik, ha a szerver elérhetőnek mondta; ha épp egy ilyen van
# kiválasztva, de már nem érhető el (pl. kijelentkezés után), visszaváltunk az elsőre.
func _titkos_lathatosag() -> void:
	for i in mini(game_btns.size(), GAMES.size()):
		game_btns[i].visible = _titkos_elerheto(GAMES[i])
	if not _titkos_elerheto(game()): _switch_game(0)

# Belépés után (és induláskor, ha be vagyunk lépve) megkérdezzük a szervert
func _titkos_frissit() -> void:
	if acc_token == "":
		_titkos.clear()
		_titkos_lathatosag()
		return
	var r := await _acc_call(HTTPClient.METHOD_POST, "/functions/v1/jatek-access", {}, acc_token)
	if int(r[0]) != 200 or not r[1] is Dictionary: return      # hálózati hiba: marad, ami volt
	var games = (r[1] as Dictionary).get("games", {})
	_titkos = games if games is Dictionary else {}
	for k in _titkos:
		if str(_titkos[k]) != "": latest_ver[str(k)] = str(_titkos[k])
	# a telepített titkos játékok csak most (a hozzáférés ismeretében) kapják meg a munkamenetet
	for k in _titkos:
		if _installed_of(str(k)) != "":
			_write_game_session()
			break
	_titkos_lathatosag()
	_refresh_labels()

# A titkos játék legújabb kiadása és a néhány percig érvényes letöltési linkje a szervertől
func _titkos_link(key: String) -> Dictionary:
	var r := await _acc_call(HTTPClient.METHOD_POST, "/functions/v1/jatek-access",
		{"game": key, "platform": "macos" if _is_mac() else "windows"}, acc_token)
	var d: Dictionary = r[1] if r[1] is Dictionary else {}
	d["_code"] = int(r[0])
	return d

func _check_titkos() -> void:
	var key := str(game()["key"])
	var d := await _titkos_link(key)
	busy = false
	var code: int = int(d["_code"])
	if code == 200 and str(d.get("url", "")) != "":
		latest_ver[key] = str(d.get("tag", ""))
		remote = {"mode": "release", "version": str(d.get("tag", "?")), "url": str(d["url"]),
			"size": int(d.get("size", 0)), "notes": "", "date": ""}
		_after_check()
	elif code == 404:
		_status("Ennek a fejlesztés alatt álló játéknak még nincs kiadása%s." % (" Macre" if _is_mac() else ""), S.GOLD_LIGHT)
	elif code == 401 or code == 403:
		_status("A letöltéshez admin fiókkal kell belépni.", S.RED)
	else:
		_status("A letöltési linket most nem sikerült lekérni (hiba %d). Próbáld újra." % code, S.RED)
	_refresh_labels()

func _sweep_next() -> void:
	if _sweep_sor.is_empty(): return
	var key := str(_sweep_sor.pop_front())
	var g := _game_by_key(key)
	if g.is_empty():
		_sweep_next()
		return
	var rr := _repo_of(g)
	for c in http_info.request_completed.get_connections():
		http_info.request_completed.disconnect(c["callable"])
	http_info.request_completed.connect(
		func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
			_on_version_answer(key, result, code, body),
		CONNECT_ONE_SHOT)
	var err := http_info.request("%s/repos/%s/%s/releases/latest" % [API, rr[0], rr[1]],
		HEADERS)
	if err != OK: _sweep_next()

func _on_version_answer(key: String, result: int, code: int,
		body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if typeof(data) == TYPE_DICTIONARY:
			var v := str(data.get("tag_name", ""))
			if v != "":
				latest_ver[key] = v
				cfg.set_value("latest", key, v)
				# A leírást is eltesszük: így a MÁSIK játék fülén is rögtön
				# ott van, mit hoz az ő legfrissebb változata.
				_remember_notes(key, v, str(data.get("published_at", "")).substr(0, 10),
					str(data.get("body", "")).strip_edges())
				_refresh_labels()
				if key == str(game()["key"]) and remote.is_empty(): _show_notes(key)
	_sweep_next()

func _game_by_key(key: String) -> Dictionary:
	for g in GAMES:
		if str(g["key"]) == key: return g
	return {}

# Egy játék telepített változata (akkor is, ha épp nem az van kiválasztva).
func _installed_of(key: String) -> String:
	if key == str(game()["key"]): return installed_version
	return str(cfg.get_value("state:" + key, "version", ""))

func _request(url: String, handler: Callable, to_file: String = "") -> void:
	for c in http.request_completed.get_connections():
		http.request_completed.disconnect(c["callable"])
	http.request_completed.connect(handler, CONNECT_ONE_SHOT)
	http.download_file = to_file
	var err := http.request(url, HEADERS)
	if err != OK:
		busy = false
		_status("Nem sikerült elindítani a letöltést (hiba %d)." % err, S.RED)
		_refresh_labels()

func _on_release_checked(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		# Sok iskolai hálózat épp az api.github.com címet tiltja: próbáljuk a github.com-ot
		_status("A frissítési szolgáltatás nem válaszol (%s) – másik úton próbálom…" % _result_text(result))
		_check_via_atom()
		return
	if code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if typeof(data) == TYPE_DICTIONARY:
			var asset := _pick_asset(data.get("assets", []))
			if not asset.is_empty():
				latest_ver[str(game()["key"])] = str(data.get("tag_name", "?"))
				remote = {"mode": "release", "version": str(data.get("tag_name", "?")),
					"url": str(asset.get("browser_download_url", "")), "size": int(asset.get("size", 0)),
					"name": str(asset.get("name", "")), "sums": _sums_url(data.get("assets", [])),
					"notes": str(data.get("body", "")), "date": str(data.get("published_at", ""))}
				busy = false
				_after_check()
				return
	# nincs használható kiadás: a fő ág legfrissebb állapota jön
	_status("Nincs kiadás; a(z) „%s” ág legfrissebb változatát nézem…" % branch)
	_request("%s/repos/%s/%s/commits/%s" % [API, repo_owner, repo, branch], _on_commit_checked)

# A kiadás mellékletei közül a MOSTANI rendszerre való JÁTÉK csomagját választjuk
# (az indító saját csomagját és a más rendszerekre valókat kihagyjuk).
func _pick_asset(assets: Array) -> Dictionary:
	var mac := _is_mac()
	var game_key := str(game()["key"]).to_lower()
	var best := {}
	var best_score := -999
	for a in assets:
		var n: String = str(a.get("name", "")).to_lower()
		if not n.ends_with(".zip"): continue
		var score := 0
		if n.contains("launcher") or n.contains("indito"): score -= 20
		if n.contains(game_key): score += 4
		if n.contains("source"): score -= 3
		if mac:
			if n.contains("mac") or n.contains("osx") or n.contains("darwin"): score += 6
			if n.contains("windows") or n.contains("win") or n.contains("linux"): score -= 8
		else:
			if n.contains("windows") or n.contains("win"): score += 6
			if n.contains("mac") or n.contains("osx") or n.contains("linux") or n.contains("darwin"): score -= 8
			if n.contains("x86_64") or n.contains("x64") or n.contains("amd64"): score += 1
			if n.contains("aarch64") or n.contains("arm"): score -= 6
		if score > best_score:
			best_score = score
			best = a
	return best if best_score > -10 else {}

# A kiadás mellékletei közül a MOSTANI rendszerre való INDÍTÓ csomagja
func _pick_launcher_asset(assets: Array) -> Dictionary:
	var mac := _is_mac()
	for a in assets:
		var n: String = str(a.get("name", "")).to_lower()
		if not n.ends_with(".zip"): continue
		if not (n.contains("launcher") or n.contains("indito")): continue
		var is_mac_asset: bool = n.contains("mac") or n.contains("osx") or n.contains("darwin")
		if is_mac_asset == mac: return a
	return {}

static func _is_mac() -> bool:
	return OS.get_name() == "macOS"

func _on_commit_checked(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_check_via_atom()
		return
	busy = false
	if code == 409:
		# a GitHub ezt adja, ha a tároló még üres (nincs benne feltöltés)
		_status("Ehhez a játékhoz még nincs kiadott változat.", S.RED)
		_refresh_labels()
		return
	if code == 404:
		# A játék még nem érhető el a frissítési szolgáltatásban. A felület
		# SEMMILYEN belső részletet nem mutat (címek, fióknevek): a játékosra
		# ezek nem tartoznak.
		_status("Ez a játék még nem érhető el. Próbáld később, vagy nézd meg a másik fület.", S.RED)
		txt_notes.text = "[b]Ez a játék most nem érhető el.[/b]\n\n"\
			+ "Vagy még nincs kiadott változata, vagy a hálózat nem engedi a "\
			+ "letöltést. A másik játék füle addig is működik.\n\n"\
			+ "Szűrt hálózaton segíthet a Beállítások → Hálózati vizsgálat."
		_refresh_labels()
		return
	if code != 200:
		if code == 403 or code == 429:
			# a GitHub óránként korlátozza a lekéréseket (egy hálózatról sok gép esetén hamar elfogy)
			_status("A GitHub most túl sok kérést kapott. Próbáld újra pár perc múlva.", S.RED)
		else:
			_status("A frissítés most nem érhető el (HTTP %d)." % code, S.RED)
		_refresh_labels()
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		_status("Váratlan válasz a frissítési szolgáltatástól.", S.RED)
		_refresh_labels()
		return
	var sha := str(data.get("sha", "")).substr(0, 7)
	var commit: Dictionary = data.get("commit", {})
	remote = {"mode": "source", "version": sha,
		"url": "https://codeload.github.com/%s/%s/zip/refs/heads/%s" % [repo_owner, repo, branch],
		"size": 0, "notes": str(commit.get("message", "")),
		"date": str(commit.get("author", {}).get("date", ""))}
	_after_check()

# Tartalék: a github.com/…/commits/<ág>.atom hírcsatornából is kiderül a legfrissebb változat
func _check_via_atom() -> void:
	_request("https://github.com/%s/%s/commits/%s.atom" % [repo_owner, repo, branch], _on_atom_checked)

func _on_atom_checked(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_status("A frissítés nem érhető el erről a hálózatról (%s, HTTP %d). Nyomd meg a „Hálózati vizsgálat” gombot!"
			% [_result_text(result), code], S.RED)
		_refresh_labels()
		return
	var text := body.get_string_from_utf8()
	var marker := "Grit::Commit/"
	var idx := text.find(marker)
	if idx < 0:
		_status("Nem sikerült kiolvasni a változat azonosítóját.", S.RED)
		_refresh_labels()
		return
	var sha := text.substr(idx + marker.length(), 40)
	var title := ""
	var t_idx := text.find("<title>", idx)
	if t_idx >= 0:
		title = text.substr(t_idx + 7, maxi(0, text.find("</title>", t_idx) - t_idx - 7)).strip_edges()
	remote = {"mode": "source", "version": sha.substr(0, 7),
		"url": "https://codeload.github.com/%s/%s/zip/refs/heads/%s" % [repo_owner, repo, branch],
		"size": 0, "notes": title, "date": ""}
	_after_check()

func _result_text(result: int) -> String:
	match result:
		HTTPRequest.RESULT_CANT_CONNECT: return "nem tud csatlakozni"
		HTTPRequest.RESULT_CANT_RESOLVE: return "a címet nem találja (DNS)"
		HTTPRequest.RESULT_CONNECTION_ERROR: return "kapcsolati hiba"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR: return "tanúsítvány-hiba (szűrt hálózat?)"
		HTTPRequest.RESULT_TIMEOUT: return "időtúllépés"
		HTTPRequest.RESULT_SUCCESS: return "rendben"
	return "hibakód %d" % result

func _after_check() -> void:
	var v: String = str(remote["version"])
	var date := str(remote.get("date", "")).substr(0, 10)
	var notes := str(remote.get("notes", "")).strip_edges()
	_remember_notes(str(game()["key"]), v, date, notes)
	_show_notes(str(game()["key"]))
	var up_to_date: bool = installed_version != "" and not _ujabb(v, installed_version)
	if up_to_date and _game_installed():
		_status("A játék készen áll.", S.GREEN)
		if auto_play: _auto_launch()
	elif up_to_date:
		_status("A %s változat hiányos – letöltöm újra." % v, S.RED)
	elif installed_version == "":
		_status("Nyomd meg a Frissítés gombot a letöltéshez.", S.GOLD_LIGHT)
	else:
		_status("Új változat érhető el.", S.GOLD_LIGHT)
	_refresh_labels()
	# Ha magának az indítónak van új változata, AZ élvez elsőbbséget: kicseréli
	# magát, újraindul, és utána az új indító tölti le a játékot.
	if launcher_update > 0 and auto_update:
		return
	# magától letölti az újat (ha a felhasználó nem kapcsolta ki) – a „Játék törlése” után nem
	if auto_update and _needs_download() and not _torolt(str(game()["key"])):
		start_update()

# ── „Mi van a mostani változatban?” ───────────────────────────
#
# A leírásmezőben MINDIG ott áll, mit hoz a legfrissebb változat — akkor is,
# ha épp most indult a program, ha a másik játék fülén állunk, és akkor is,
# ha nincs hálózat: a legutóbb látott szöveget eltesszük a beállításfájlba.
func _remember_notes(key: String, v: String, date: String, notes: String) -> void:
	cfg.set_value("notes:" + key, "version", v)
	cfg.set_value("notes:" + key, "date", date)
	cfg.set_value("notes:" + key, "text", notes)
	cfg.save(CFG_PATH)

func _show_notes(key: String) -> void:
	if txt_notes == null: return
	var g := _game_by_key(key)
	var v := str(cfg.get_value("notes:" + key, "version", str(latest_ver.get(key, ""))))
	var date := str(cfg.get_value("notes:" + key, "date", ""))
	var notes := str(cfg.get_value("notes:" + key, "text", "")).strip_edges()
	var nev := _label_of(g) if g.has("name") else key.capitalize()
	if v == "":
		txt_notes.text = "[b]%s[/b]\n\nA változat adatait még töltöm…" % nev
		return
	var fej := "[b]%s %s[/b]%s" % [nev, v, ("   (%s)" % date) if date != "" else ""]
	var itt := _installed_of(key)
	var allapot := ""
	if itt == "":
		allapot = "Még nincs telepítve."
	elif itt == v:
		allapot = "Ez a változat van telepítve."
	else:
		allapot = "Telepítve: %s — ez a frissítés újabb." % itt
	txt_notes.text = "%s\n[i]%s[/i]\n\n%s" % [fej, allapot,
		notes if notes != "" else "(ehhez a változathoz nincs leírás)"]

# ── Az indító önfrissítése ────────────────────────────────────
#
# A „home” tárolóban (Birodalom) lévő launcher/VERSION.txt mondja meg, mikor
# változott maga az indító. Ha újabb, MAGÁTÓL letölti onnan a saját csomagját,
# kicseréli magát, és újraindul — nem kell hozzá gombot nyomni. (Kikapcsolható:
# „Frissítés keresése induláskor”; olyankor a nagy gomb kínálja fel.)
#
# Ezt a játéktól FÜGGETLENÜL nézzük meg: akkor is fut, ha épp a Heptarchia
# fülén állunk. A csomag mindig a Birodalom kiadásából jön — a másik játék
# saját (régi, egyjátékos) indítójával sosem cserélnénk ki magunkat.

func _check_home_launcher() -> void:
	if _home_check_running or OS.has_feature("editor"): return
	_home_check_running = true
	launcher_update = 0
	home_launcher_asset = {}
	var home := {}
	for g in GAMES:
		if bool(g.get("home", false)): home = g
	if home.is_empty():
		_home_check_running = false
		return
	var rr := _repo_of(home)
	var body := await _fetch_text("%s/repos/%s/%s/releases/latest" % [API, rr[0], rr[1]])
	var data = JSON.parse_string(body) if body != "" else null
	if typeof(data) != TYPE_DICTIONARY:
		_home_check_running = false
		return
	var asset := _pick_launcher_asset((data as Dictionary).get("assets", []))
	var tag := str((data as Dictionary).get("tag_name", ""))
	if asset.is_empty() or tag == "":
		_home_check_running = false
		return
	# FONTOS: a változatfájlt annak a kiadásnak a címkéjéről olvassuk, amelyikből a
	# csomag jön — így a letöltött indító azt a számot hozza, amit itt látunk
	# (nincs körbe-frissítés).
	var text := await _fetch_text("https://raw.githubusercontent.com/%s/%s/%s/%s"
		% [rr[0], rr[1], tag, VERSION_FILE])
	var build := int(text.strip_edges())
	_home_check_running = false
	if build <= LAUNCHER_BUILD: return
	home_launcher_asset = asset.duplicate()
	home_launcher_asset["_sums"] = _sums_url((data as Dictionary).get("assets", []))
	launcher_update = build
	_refresh_labels()
	if not auto_update:
		_status("Az indítónak új változata van – nyomd meg a gombot!", S.GOLD_LIGHT)
		return
	_status("Az indítónak új változata van – frissítem magamat…", S.GOLD_LIGHT)
	# Ha épp tölt valamit, megvárjuk: két letöltés nem futhat egyszerre.
	var vart := 0.0
	while busy and vart < 180.0:
		await get_tree().create_timer(0.5).timeout
		vart += 0.5
	if busy: return
	start_launcher_update()

# Egy kis szöveg a GitHubról. biztos = true: az iskolai hálózat módtól függetlenül ellenőrzött tanúsítvánnyal.
func _fetch_text(url: String, biztos: bool = false) -> String:
	var req := HTTPRequest.new()
	req.timeout = 15.0
	add_child(req)
	req.set_https_proxy(proxy_host, proxy_port)
	req.set_http_proxy(proxy_host, proxy_port)
	req.set_tls_options(TLSOptions.client() if biztos else _github_tls())
	# a kiadás mellékletei (pl. SHA256SUMS.txt) nem API-válaszok: ott csak a programnevet küldjük
	var fejlec: Array = ["User-Agent: ParthLauncher"] if url.contains("/releases/download/") else HEADERS
	if req.request(url, fejlec) != OK:
		req.queue_free()
		return ""
	var r: Array = await req.request_completed
	req.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS or int(r[1]) != 200: return ""
	return (r[3] as PackedByteArray).get_string_from_utf8()

var _indito_sha := ""                # az indító letöltött csomagjának várt SHA-256-a ("" = nem ismert)

func start_launcher_update() -> void:
	if busy or home_launcher_asset.is_empty(): return
	busy = true
	_refresh_labels()
	_status("Az indító frissítése – letöltés…")
	_progress(0, "0%")
	var elo := await _letoltes_elokeszit(str(home_launcher_asset.get("_sums", "")), str(home_launcher_asset.get("name", "")),
		int(home_launcher_asset.get("size", 0)), [ProjectSettings.globalize_path("user://"), OS.get_executable_path().get_base_dir()])
	if str(elo["hiba"]) != "":
		busy = false
		_status("Az indító frissítése: " + str(elo["hiba"]), S.RED)
		_progress(0, "")
		_refresh_labels()
		return
	_indito_sha = str(elo["sha"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LAUNCHER_ZIP_TMP))
	_request(str(home_launcher_asset.get("browser_download_url", "")),
		_on_launcher_downloaded, LAUNCHER_ZIP_TMP)
	set_process(true)

func _on_launcher_downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	set_process(false)
	http.download_file = ""
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code >= 400:
		_status("Az indító letöltése nem sikerült (%s)." % (("HTTP %d" % code) if result == HTTPRequest.RESULT_SUCCESS else _result_text(result)), S.RED)
		_refresh_labels()
		return
	busy = true
	_status("A letöltés ellenőrzése…")
	var ell := await _letoltes_hiba(ProjectSettings.globalize_path(LAUNCHER_ZIP_TMP), int(home_launcher_asset.get("size", 0)), _indito_sha)
	busy = false
	if ell != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LAUNCHER_ZIP_TMP))
		_status("Az indító frissítése nem sikerült: " + ell, S.RED)
		_refresh_labels()
		return
	_status("Kicsomagolás…")
	_progress(100, "kicsomagolás…")
	await get_tree().process_frame
	var stage := ProjectSettings.globalize_path(LAUNCHER_STAGE)
	if DirAccess.dir_exists_absolute(stage): _rm_tree(stage)
	var err := _extract_zip(ProjectSettings.globalize_path(LAUNCHER_ZIP_TMP), stage)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LAUNCHER_ZIP_TMP))
	if err != "":
		_status(err, S.RED)
		_refresh_labels()
		return
	err = _swap_launcher(stage)
	if err != "":
		_status(err, S.RED)
		_refresh_labels()
		return
	_status("Az indító frissül és újraindul…", S.GREEN)
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()

# Kicseréli a futó indítót az újra: egy kis segédszkript megvárja, míg kilépünk,
# átmásolja az újat a régi helyére, majd elindítja. Windowson és Macen is működik.
func _swap_launcher(stage: String) -> String:
	var target := OS.get_executable_path()
	if _is_mac():
		var idx := target.find(".app/")
		if idx < 0: return "Nem találom az indító csomagját."
		target = target.substr(0, idx + 4)                      # …/ParthLauncher.app
		var new_app := _find_any_app(stage)
		if new_app == "": return "A letöltött csomagban nincs indító."
		var sh := ProjectSettings.globalize_path("user://frissites.sh")
		if not _write_text(sh, mac_swap_script(target, new_app, stage, OS.get_process_id())):
			return "Nem sikerült megírni a frissítő szkriptet."
		OS.create_process("/bin/sh", [sh])
		return ""
	var new_exe := _find_file(stage, func(f: String): return f.ends_with(".exe") and not f.to_lower().contains("console"))
	if new_exe == "": return "A letöltött csomagban nincs indító."
	var bat := ProjectSettings.globalize_path("user://frissites.bat").replace("/", "\\")
	if not _write_text(bat, windows_swap_script(target, new_exe, stage)):
		return "Nem sikerült megírni a frissítő szkriptet."
	# rejtve (ablak nélkül) futtatjuk: a „start” parancssor-ablakot nyitna, ami a szkript után is nyitva maradna
	OS.create_process("cmd.exe", ["/c", bat], false)
	return ""

# A csereszkriptek szövege (külön, hogy ellenőrizhető legyen).
# Windows: a futó .exe-t nem lehet felülírni, ezért addig próbálkozik, míg ki nem léptünk.
# Az új indítót az Intéző indítja (explorer.exe), hogy ne kötődjön a szkript parancssor-ablakához,
# a szkript pedig hibaüzenet nélkül törli magát („(goto) & del”).
static func windows_swap_script(target: String, new_exe: String, stage: String) -> String:
	var t := target.replace("/", "\\")
	var n := new_exe.replace("/", "\\")
	var s := stage.replace("/", "\\")
	return "@echo off\r\n" \
		+ "setlocal enabledelayedexpansion\r\n" \
		+ "set /a tries=0\r\n" \
		+ ":loop\r\n" \
		+ "copy /y \"" + n + "\" \"" + t + "\" >nul 2>&1\r\n" \
		+ "if not errorlevel 1 goto done\r\n" \
		+ "set /a tries+=1\r\n" \
		+ "if !tries! geq 60 goto done\r\n" \
		+ "ping -n 2 127.0.0.1 >nul\r\n" \
		+ "goto loop\r\n" \
		+ ":done\r\n" \
		+ "rmdir /s /q \"" + s + "\" >nul 2>&1\r\n" \
		+ "explorer.exe \"" + t + "\"\r\n" \
		+ "(goto) 2>nul & del \"%~f0\"\r\n"

# macOS: megvárja, míg a futó indító kilép, majd kicseréli a .app csomagot
static func mac_swap_script(target: String, new_app: String, stage: String, pid: int) -> String:
	return "#!/bin/sh\n" \
		+ "i=0\n" \
		+ "while [ $i -lt 60 ] && kill -0 " + str(pid) + " 2>/dev/null; do sleep 0.5; i=$((i+1)); done\n" \
		+ "rm -rf \"" + target + "\"\n" \
		+ "cp -R \"" + new_app + "\" \"" + target + "\"\n" \
		+ "chmod -R +x \"" + target + "/Contents/MacOS\"\n" \
		+ "xattr -dr com.apple.quarantine \"" + target + "\" 2>/dev/null\n" \
		+ "open \"" + target + "\"\n" \
		+ "rm -rf \"" + stage + "\"\n" \
		+ "rm -f \"$0\"\n"

func _write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null: return false
	f.store_string(text)
	f.close()
	return true

func _find_any_app(dir_path: String, depth: int = 3) -> String:
	var d := DirAccess.open(dir_path)
	if d == null: return ""
	for sub in d.get_directories():
		if sub.ends_with(".app"): return dir_path.path_join(sub)
	if depth <= 0: return ""
	for sub in d.get_directories():
		var found := _find_any_app(dir_path.path_join(sub), depth - 1)
		if found != "": return found
	return ""

# Rövid várakozás után indítja a játékot, hogy a felhasználó lássa, mi történt
func _auto_launch() -> void:
	await get_tree().create_timer(1.5).timeout
	if not busy and _game_installed(): play()

# ── Diagnosztika: melyik cím érhető el a hálózatról? ──────────

func run_diagnostics() -> void:
	if busy: return
	busy = true
	_refresh_labels()
	_status("Hálózati vizsgálat…")
	var lines: PackedStringArray = ["[b]Hálózati vizsgálat[/b]", ""]
	lines.append("Proxy: %s" % (proxy_text() if proxy_text() != "" else "nincs beállítva"))
	lines.append("Tanúsítvány-ellenőrzés: %s" % ("KIKAPCSOLVA" if insecure_tls else "bekapcsolva"))
	lines.append("")
	# A vizsgálat NEM írja ki a címeket és a fiókneveket — csak azt, hogy az
	# egyes útvonalak működnek-e. A hibakeresésnek ennyi elég.
	var targets := [
		["1. kapcsolat", "%s/rate_limit" % API, HTTPClient.METHOD_GET],
		["2. kapcsolat", "https://github.com/%s/%s/commits/%s.atom" % [repo_owner, repo, branch], HTTPClient.METHOD_GET],
		["3. letöltés", "https://codeload.github.com/%s/%s/zip/refs/heads/%s" % [repo_owner, repo, branch], HTTPClient.METHOD_HEAD],
		["4. adatlap", "https://raw.githubusercontent.com/%s/%s/%s/README.md" % [repo_owner, repo, branch], HTTPClient.METHOD_HEAD]
	]
	for t in targets:
		var res := await _probe(t[1], t[2])
		lines.append("%-26s %s" % [t[0], res])
		txt_notes.text = "\n".join(lines)
	lines.append("")
	lines.append("Ha mind hibás: a hálózat tiltja a frissítést, vagy proxy kell (Beállítások).")
	lines.append("Ha „tanúsítvány-hiba” látszik: kapcsold be a Beállításokban az iskolai hálózat módot.")
	txt_notes.text = "\n".join(lines)
	busy = false
	_status("A vizsgálat kész – az eredmény a mezőben.", S.TEXT)
	_refresh_labels()

func _probe(url: String, method: int = HTTPClient.METHOD_HEAD) -> String:
	var probe := HTTPRequest.new()
	probe.timeout = 12.0
	add_child(probe)
	probe.set_https_proxy(proxy_host, proxy_port)
	probe.set_http_proxy(proxy_host, proxy_port)
	probe.set_tls_options(_github_tls())       # csak a GitHub-címeket vizsgálja, adatot nem használ fel
	var err := probe.request(url, HEADERS, method)
	if err != OK:
		probe.queue_free()
		return "indítási hiba (%d)" % err
	var r: Array = await probe.request_completed
	probe.queue_free()
	var result: int = r[0]
	var code: int = r[1]
	if result != HTTPRequest.RESULT_SUCCESS: return "NEM ÉRHETŐ EL – " + _result_text(result)
	if code >= 400: return "elérhető, de HTTP %d" % code
	return "rendben (HTTP %d)" % code

# ── A letöltések ellenőrzése ──────────────────────────────────
# Minden letöltött csomagnál megnézzük, hogy annyi bájt jött-e, amennyit a GitHub (vagy a szerver) mond.
# Ha a kiadásban van SHA256SUMS.txt melléklet (a `sha256sum` kimenete: „<64 hexa>  <fájlnév>” soronként),
# a csomag SHA-256-ját is összevetjük vele; ha nincs ilyen melléklet, ezt csendben kihagyjuk.
# Iskolai hálózat módban (kikapcsolt tanúsítvány-ellenőrzés) viszont csak igazolt csomagot fogadunk el.

const SHA_LISTA := "SHA256SUMS.txt"
const HELY_SZORZO := 2.5            # a csomag méretének ennyiszerese kell szabadon (zip + kibontva + tartalék)

# A kiadás ellenőrzőösszeg-listájának címe ("" ha nincs ilyen melléklete)
static func _sums_url(assets: Variant) -> String:
	if not assets is Array: return ""
	for a in assets:
		if a is Dictionary and str(a.get("name", "")).to_lower() == SHA_LISTA.to_lower():
			return str(a.get("browser_download_url", ""))
	return ""

# A fájl SHA-256-a a listából ("" ha nincs benne). A név előtt „*” (bináris jel) vagy mappa is állhat.
static func _sha_a_listabol(text: String, nev: String) -> String:
	if nev == "": return ""
	var re := RegEx.create_from_string("^([0-9a-fA-F]{64})\\s+\\*?(.+)$")
	for sor in text.split("\n"):
		var m := re.search(sor.strip_edges())
		if m != null and m.get_string(2).strip_edges().replace("\\", "/").get_file() == nev:
			return m.get_string(1).to_lower()
	return ""

# A letöltés előtti ellenőrzések: {"sha": várt SHA-256 ("" = nem ismert), "hiba": "" vagy a hibaüzenet}
#   sums_url: a kiadás SHA256SUMS.txt-je ("" = nincs); nev: a letöltendő melléklet neve;
#   meret: a várt méret (0 = nem ismert); helyek: ezeken a meghajtókon kell szabad hely; ismert: már tudott SHA-256
func _letoltes_elokeszit(sums_url: String, nev: String, meret: int, helyek: Array, ismert: String = "") -> Dictionary:
	var sha := ismert.strip_edges().to_lower()
	if sha == "" and sums_url != "":
		# a listát lehetőleg ellenőrzött kapcsolaton kérjük (iskolai hálózat módban ez az igazolás alapja)
		var text := await _fetch_text(sums_url, true)
		if text == "" and insecure_tls: text = await _fetch_text(sums_url)
		if text == "":
			return {"sha": "", "hiba": "Az ellenőrzőösszeg-listát (%s) nem sikerült letölteni. Próbáld újra!" % SHA_LISTA}
		sha = _sha_a_listabol(text, nev)
	if insecure_tls and sha == "":
		# A régebbi kiadásokban még nincs SHA256SUMS.txt: ilyenkor (mint korábban) a méret-ellenőrzéssel engedjük,
		# de szólunk, hogy ez a csomag nincs igazolva. Az új kiadásoknál már van lista, ott a SHA-256 kötelező.
		_status("Figyelem: iskolai hálózat módban ez a csomag ellenőrzőösszeg nélkül jön (csak a méretét ellenőrzöm).", S.GOLD_LIGHT)
		return {"sha": "", "hiba": "", "igazolatlan": true}
	var hely := _hely_hiba(meret, helyek)
	if hely != "": return {"sha": sha, "hiba": hely}
	return {"sha": sha, "hiba": ""}

# Szabad hely a mappa meghajtóján (ha a mappa még nincs meg, a legközelebbi létező szülőjén); -1 = nem tudjuk
func _szabad_hely(path: String) -> int:
	var p := path.replace("\\", "/")
	while p != "" and not DirAccess.dir_exists_absolute(p):
		var szulo := p.get_base_dir()
		if szulo == p: break
		p = szulo
	var d := DirAccess.open(p)
	if d == null: return -1
	var s := d.get_space_left()
	return s if s > 0 else -1

# "" ha van elég hely (a méret HELY_SZORZO-szorosa) minden megadott helyen, különben a hibaüzenet
func _hely_hiba(meret: int, helyek: Array) -> String:
	if meret <= 0: return ""
	var kell := int(meret * HELY_SZORZO)
	for p in helyek:
		var szabad := _szabad_hely(str(p))
		if szabad >= 0 and szabad < kell:
			return "Nincs elég szabad hely a lemezen: a letöltéshez és a kicsomagoláshoz kb. %s kell, de csak %s szabad (%s). Szabadíts fel helyet, és próbáld újra." \
				% [String.humanize_size(kell), String.humanize_size(szabad), str(p)]
	return ""

# A letöltött fájl ellenőrzése: méret (ha ismert) és SHA-256 (ha ismert). "" = rendben, különben a hibaüzenet.
# A hash-t darabonként (1 MB) számoljuk, közben a felület is frissülhet.
func _letoltes_hiba(path: String, meret: int, sha: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return "a letöltött fájlt nem találom."
	var hossz := f.get_length()
	if meret > 0 and hossz != meret:
		f.close()
		return "a letöltés hiányos vagy sérült (%s helyett %s érkezett). Próbáld újra!" % [
			String.humanize_size(meret), String.humanize_size(hossz)]
	if sha == "":
		f.close()
		return ""
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var n := 0
	while f.get_position() < hossz:
		hc.update(f.get_buffer(1 << 20))
		n += 1
		if n % 16 == 0 and is_inside_tree(): await get_tree().process_frame
	f.close()
	if hc.finish().hex_encode() != sha.to_lower():
		return "a letöltött csomag ellenőrzőösszege (SHA-256) nem egyezik – sérült vagy meghamisított fájl, ezért nem telepítem. Próbáld újra!"
	return ""

# ── Letöltés és telepítés ─────────────────────────────────────

func _zip_tmp() -> String:
	return "user://%s_update.zip" % str(game()["key"])

func start_update() -> void:
	if busy or remote.is_empty(): return
	if remote["mode"] == "source" and godot_exe == "":
		_status("Forrás módhoz add meg a Godot .exe útvonalát a Beállításokban!", S.RED)
		return
	busy = true
	_refresh_labels()
	_status("Letöltés…")
	_progress(0, "0%")
	# titkos játék: a link csak néhány percig érvényes, ezért közvetlenül a letöltés előtt kérünk újat
	if bool(game().get("titkos", false)):
		var d := await _titkos_link(str(game()["key"]))
		if int(d["_code"]) != 200 or str(d.get("url", "")) == "":
			busy = false
			_status("A letöltési linket nem sikerült lekérni (hiba %d)." % int(d["_code"]), S.RED)
			_refresh_labels()
			return
		remote["url"] = str(d["url"])
		remote["version"] = str(d.get("tag", remote["version"]))
		remote["size"] = int(d.get("size", remote.get("size", 0)))
		remote["sha256"] = str(d.get("sha256", "")).strip_edges().to_lower()
	# ellenőrzőösszeg (ha a kiadásban van SHA256SUMS.txt), iskolai hálózat mód, szabad hely
	var elo := await _letoltes_elokeszit(str(remote.get("sums", "")), str(remote.get("name", "")),
		int(remote.get("size", 0)), [install_dir, ProjectSettings.globalize_path("user://")], str(remote.get("sha256", "")))
	if str(elo["hiba"]) != "":
		busy = false
		_status(str(elo["hiba"]), S.RED)
		_progress(0, "")
		_refresh_labels()
		return
	remote["sha256"] = str(elo["sha"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_zip_tmp()))
	_request(str(remote["url"]), _on_downloaded, _zip_tmp())
	set_process(true)

const LETOLTES_ELAKAD := 45.0      # ennyi másodperc adat nélkül = megakadt a letöltés
var _utolso_bajt := -1
var _allo_ido := 0.0
const SEBESSEG_ABLAK := 5000         # ms: ennyi idő mintáiból számolunk sebességet (mozgóátlag)
var _minta: Array = []               # [idő (ms), letöltött bájt] az utolsó néhány másodpercből

func _process(delta: float) -> void:
	if not busy or http == null or http.download_file == "":
		_utolso_bajt = -1
		_minta.clear()
		return
	var total: int = http.get_body_size()
	var got: int = http.get_downloaded_bytes()
	# elakadásfigyelő: ha egy ideje nem jön új adat, megszakítjuk (különben örökké várna)
	if got != _utolso_bajt:
		_utolso_bajt = got
		_allo_ido = 0.0
	else:
		_allo_ido += delta
		if _allo_ido >= LETOLTES_ELAKAD:
			_allo_ido = 0.0
			_utolso_bajt = -1
			http.cancel_request()
			var h: Callable = http.request_completed.get_connections()[0]["callable"] if not http.request_completed.get_connections().is_empty() else Callable()
			if h.is_valid(): h.call(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
			return
	# sebesség az utolsó SEBESSEG_ABLAK ms alapján, és ebből a hátralévő idő
	var most := Time.get_ticks_msec()
	_minta.append([most, got])
	while _minta.size() > 2 and most - int(_minta[0][0]) > SEBESSEG_ABLAK: _minta.pop_front()
	var seb := 0.0
	var eltelt := most - int(_minta[0][0])
	if eltelt >= 800: seb = (got - int(_minta[0][1])) * 1000.0 / eltelt
	var hatra := ""
	if seb > 0.0 and total > got: hatra = _ido_szoveg((total - got) / seb)
	var reszlet := ""
	if seb > 0.0:
		reszlet = " · %s/s" % String.humanize_size(int(seb))
		if hatra != "": reszlet += " · még kb. " + hatra
	if total > 0:
		_progress(got * 100.0 / total, "%.1f / %.1f MB" % [got / 1048576.0, total / 1048576.0])
		if reszlet != "": _status("Letöltés: %.1f / %.1f MB%s" % [got / 1048576.0, total / 1048576.0, reszlet])
	elif got > 0:
		_progress(0, "%.1f MB" % (got / 1048576.0))
		if reszlet != "": _status("Letöltés: %.1f MB%s" % [got / 1048576.0, reszlet])

# Hátralévő idő olvashatóan: „40 mp”, „3 perc 10 mp”, „1 óra 5 perc”
static func _ido_szoveg(mp: float) -> String:
	var s := int(ceil(mp))
	if s < 60: return "%d mp" % maxi(s, 1)
	if s < 3600: return "%d perc %d mp" % [s / 60, s % 60] if s < 600 else "%d perc" % int(round(s / 60.0))
	return "%d óra %d perc" % [s / 3600, (s % 3600) / 60]

func _on_downloaded(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	set_process(false)
	http.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or code >= 400:
		busy = false
		# HTTP 0 = nem a szerver válaszolt hibával, hanem a kapcsolat szakadt meg: mondjuk meg, miért
		var ok_szoveg := ("HTTP %d" % code) if result == HTTPRequest.RESULT_SUCCESS else _result_text(result)
		_status("A letöltés nem sikerült (%s). Próbáld újra – ha megint elakad, nyomd meg a „Hálózati vizsgálat” gombot!" % ok_szoveg, S.RED)
		_refresh_labels()
		return
	# a letöltés ellenőrzése: a méret (a GitHub szerint) és – ha a kiadásban van SHA256SUMS.txt – a SHA-256
	_progress(100, "ellenőrzés…")
	_status("A letöltés ellenőrzése…")
	var ell := await _letoltes_hiba(ProjectSettings.globalize_path(_zip_tmp()), int(remote.get("size", 0)), str(remote.get("sha256", "")))
	if ell != "":
		busy = false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_zip_tmp()))
		_status("A letöltés nem sikerült: " + ell, S.RED)
		_progress(0, "")
		_refresh_labels()
		return
	_progress(100, "kicsomagolás…")
	_status("Kicsomagolás…")
	await get_tree().process_frame
	var err := _install(ProjectSettings.globalize_path(_zip_tmp()))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_zip_tmp()))
	busy = false
	if err != "":
		_status(err, S.RED)
	else:
		installed_version = str(remote["version"])
		installed_mode = str(remote["mode"])
		_fix_mac_permissions()
		_asztali_parancsikon("telepites")
		# ha korábban törölték, újra a teljes jogú játékok közé kerül
		if _torolt(str(game()["key"])):
			cfg.erase_section_key("torolt", str(game()["key"]))
		_save_cfg()
		_write_game_session()        # a frissen telepített játék is megkapja a fiókot (fiók.json)
		_status("Kész: a %s változat telepítve. Indíthatod a játékot!" % installed_version, S.GREEN)
		_progress(100, "kész")
		if installed_mode == "source":
			_start_import()      # forrásból letöltve elő kell készíteni az erőforrásokat
		elif auto_play:
			_auto_launch()
	_refresh_labels()

# ── Erőforrások előkészítése (csak forrás mód) ────────────────
# A tárolóban nincs benne a Godot .godot/ mappája, ezért az első indítás előtt
# egyszer le kell futtatni az importálást, különben hiányoznak a képek és a hangok.

func _needs_import() -> bool:
	var project := _game_project()
	return project != "" and not DirAccess.dir_exists_absolute(project.path_join(".godot/imported"))

func _start_import() -> void:
	if godot_exe == "" or not FileAccess.file_exists(godot_exe) or not _needs_import():
		if auto_play: _auto_launch()
		return
	busy = true
	_refresh_labels()
	_status("Első indítás előtt: az erőforrások előkészítése (fél perc is lehet)…")
	_progress(0, "előkészítés")
	_import_thread = Thread.new()
	_import_thread.start(_import_work.bind(_game_project()))

func _import_work(project: String) -> void:
	OS.execute(godot_exe, ["--headless", "--path", project, "--import"])
	call_deferred("_import_done")

func _import_done() -> void:
	if _import_thread: _import_thread.wait_to_finish()
	_import_thread = null
	busy = false
	_progress(100, "kész")
	_status("Kész: a %s változat telepítve és előkészítve." % installed_version, S.GREEN)
	_refresh_labels()
	if auto_play: _auto_launch()

# A csomag kibontása a telepítési mappába. Hibaüzenetet ad vissza ("" = rendben).
# A csere „egyben” történik: előbb a <mappa>.uj mappába bontjuk ki, megnézzük, hogy benne van-e a játék
# programja, és csak utána cseréljük: régi → <mappa>.regi, új → <mappa>, végül a .regi törlése. Ha bármi
# hiba van, a régi telepítés érintetlen marad (a játék tovább indítható), az ideiglenes mappa törlődik.
func _install(zip_path: String) -> String:
	var marker := str(game()["marker"])
	var cel := install_dir.rstrip("/\\")
	var uj := cel + ".uj"
	var regi := cel + ".regi"
	# egy korábban félbeszakadt csere maradványa: ha a régi telepítés már félre volt téve, de az új nem
	# került a helyére, visszatesszük; a megmaradt .regi / .uj mappát töröljük
	if not DirAccess.dir_exists_absolute(cel) and FileAccess.file_exists(regi.path_join(marker)):
		DirAccess.rename_absolute(regi, cel)
	for p in [uj, regi]:
		if DirAccess.dir_exists_absolute(p) and FileAccess.file_exists(p.path_join(marker)): _rm_sajat_mappa(p, marker)
	if DirAccess.dir_exists_absolute(uj) or DirAccess.dir_exists_absolute(regi):
		return "A telepítés melletti „%s” vagy „%s” mappa nem az indítóé – nevezd át vagy töröld, és próbáld újra." % [uj.get_file(), regi.get_file()]
	var regi_van := false
	if DirAccess.dir_exists_absolute(cel):
		if FileAccess.file_exists(cel.path_join(marker)):
			regi_van = true
		elif not _dir_empty(cel):
			return "A telepítési mappa nem üres, és nem az indító hozta létre: %s" % cel
	var err := _extract_zip(zip_path, uj)
	if err == "" and _game_exe_in(uj) == "" and _game_project_in(uj) == "":
		err = "A letöltött csomagban nincs meg a játék programja – nem telepítem. A régi változat megmaradt."
	if err == "":
		var m := FileAccess.open(uj.path_join(marker), FileAccess.WRITE)
		if m == null: err = "Nem sikerült írni a telepítési mappába: %s" % uj
		else:
			m.store_string("ParthLauncher – ezt a mappát az indító kezeli.\n")
			m.close()
	if err != "":
		_rm_sajat_mappa(uj, marker)
		return err
	if regi_van:
		# Ha a játék fut, nem cserélünk. A futó .exe-t a Windows írásra nem engedi megnyitni (átnevezni viszont
		# igen, ezért ezt külön nézzük); ha más program fogja valamelyik fájlját, a mappa átnevezése bukik el.
		if _fut_a_jatek(cel) or DirAccess.rename_absolute(cel, regi) != OK:
			_rm_sajat_mappa(uj, marker)
			return "A játék most nem frissíthető, mert a fájljai használatban vannak – valószínűleg még fut. " \
				+ "Zárd be a játékot, és próbáld újra. (A régi változat megmaradt.)"
	elif DirAccess.dir_exists_absolute(cel):
		DirAccess.remove_absolute(cel)          # üres mappa: egyszerűen a helyére kerül az új
	if DirAccess.rename_absolute(uj, cel) != OK:
		if regi_van: DirAccess.rename_absolute(regi, cel)       # vissza a régit
		_rm_sajat_mappa(uj, marker)
		return "Az új változatot nem sikerült a helyére tenni (%s). A régi változat megmaradt." % cel
	if regi_van:
		# ha valami mégis bent maradt (pl. víruskereső fogja), a marker is marad: a következő telepítés eltakarítja
		_rm_sajat_mappa(regi, marker)
	return ""

# Windows: fut-e a mappában lévő játék? A futó program fájlját nem lehet írásra megnyitni.
func _fut_a_jatek(dir_path: String) -> bool:
	if OS.get_name() != "Windows": return false
	var exe := _game_exe_in(dir_path)
	if exe == "": return false
	var f := FileAccess.open(exe, FileAccess.READ_WRITE)
	if f == null: return true
	f.close()
	return false

# Az indító saját (.uj / .regi) mappájának törlése úgy, hogy a marker-fájl az utolsó legyen: ha valami
# bent ragad, a mappa továbbra is az indítóénak látszik, és később eltakarítható.
func _rm_sajat_mappa(path: String, marker: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	d.include_hidden = true
	for sub in d.get_directories():
		if d.is_link(sub): DirAccess.remove_absolute(path.path_join(sub))
		else: _rm_tree_biztos(path.path_join(sub))
	for f in d.get_files():
		if f != marker: DirAccess.remove_absolute(path.path_join(f))
	var maradt := DirAccess.open(path)
	if maradt == null: return
	maradt.include_hidden = true
	var fajlok := Array(maradt.get_files())
	if maradt.get_directories().is_empty() and (fajlok.is_empty() or fajlok == [marker]):
		DirAccess.remove_absolute(path.path_join(marker))
		DirAccess.remove_absolute(path)

# Windows: az első telepítéskor parancsikon kerül az asztalra a játék .exe-jére (a játék saját ikonjával),
# így a launcher nélkül is indítható. Az asztal helyét a Windows adja meg (OneDrive-os asztalnál is jó); a nevet
# és az utakat kódolva adjuk át (UTF-16LE, base64), így az ékezetek és az idézőjelek nem sérülnek.
# A PowerShellt MEGVÁRJUK, és a jelet csak akkor tesszük ki, ha a .lnk tényleg ott van az asztalon.
# A „parancsikon_<kulcs>” jel értékei:
#   "2"  – elkészült és ellenőriztük: ha a játékos törli, nem tesszük vissza (csak a gombbal kérhető újra)
#   true – egy régebbi indító tette ki, ellenőrzés nélkül: induláskor EGYSZER még megpróbáljuk
#   "1"  – megpróbáltuk, de nem sikerült: induláskor nem próbálkozunk újra (telepítéskor és a gombbal igen)
const PARANCSIKON_KESZ := "2"
const PARANCSIKON_PROBALT := "1"

# mod: "indulas" (induláskor, a telepített játékokhoz), "telepites" (letöltés után), "kezi" (a gomb).
# Igazat ad, ha a parancsikon a végén ott van az asztalon.
func _asztali_parancsikon(mod: String = "telepites") -> bool:
	var feladat := _parancsikon_feladat(mod)
	if feladat.is_empty(): return false
	var eredmeny := _parancsikon_futtat([feladat])
	return _parancsikon_eredmeny(feladat, eredmeny)

# Mit kell tenni a kiválasztott játék parancsikonjával? {} = semmit; különben {kulcs, nev, cel, letrehoz}
func _parancsikon_feladat(mod: String) -> Dictionary:
	if OS.get_name() != "Windows" or installed_mode == "source": return {}
	var g := game()
	var kulcs := "parancsikon_" + str(g["key"])
	var cel := _game_exe()
	if cel == "": return {}
	var jel: Variant = cfg.get_value("state", kulcs, "")        # "" = még sosem próbáltuk
	var igazolt := str(jel) == PARANCSIKON_KESZ
	var feladat := {"kulcs": kulcs, "nev": _label_of(g), "cel": cel, "letrehoz": true}
	if mod == "kezi": return feladat
	if igazolt:
		# kész: csak akkor nyúlunk hozzá, ha a játék exe-je máshová került, és a parancsikon még az asztalon
		# van – a játékos által törölt parancsikont nem tesszük vissza
		if str(cfg.get_value("state", kulcs + "_cel", "")) == cel: return {}
		feladat["letrehoz"] = false
		return feladat
	if mod == "indulas" and str(jel) == PARANCSIKON_PROBALT: return {}
	return feladat

# A feladatok egyetlen (megvárt) PowerShell-futásban; az eredmény: jel kulcsa -> ott van-e a parancsikon
func _parancsikon_futtat(feladatok: Array) -> Dictionary:
	var q := func(s: String) -> String: return "'" + s.replace("'", "''") + "'"
	var asztal: String = "([Environment]::GetFolderPath('Desktop'))" if proba_asztal == "" else q.call(proba_asztal)
	var ps := "$ErrorActionPreference = 'SilentlyContinue'; $d = " + asztal + "; $w = New-Object -ComObject WScript.Shell\n"
	for f: Dictionary in feladatok:
		var cel := str(f["cel"])
		var exe := cel.replace("/", "\\")
		var nev := str(f["nev"])
		ps += "$l = Join-Path $d " + q.call(nev + ".lnk") + "; " \
			+ ("" if bool(f["letrehoz"]) else "if (Test-Path -LiteralPath $l) { ") \
			+ "try { $s = $w.CreateShortcut($l); " \
			+ "$s.TargetPath = " + q.call(exe) + "; " \
			+ "$s.WorkingDirectory = " + q.call(cel.get_base_dir().replace("/", "\\")) + "; " \
			+ "$s.IconLocation = " + q.call(exe + ",0") + "; " \
			+ "$s.Description = " + q.call(nev) + "; $s.Save() } catch {}" \
			+ ("" if bool(f["letrehoz"]) else " }") + "; " \
			+ "if (Test-Path -LiteralPath $l) { 'VAN " + str(f["kulcs"]) + "' } else { 'NINCS " + str(f["kulcs"]) + "' }\n"
	var ki: Array = []
	OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-EncodedCommand",
		Marshalls.raw_to_base64(ps.to_utf16_buffer())], ki, true)
	var out := {}
	for sor in "\n".join(PackedStringArray(ki)).split("\n"):
		var t := sor.strip_edges()
		if t.begins_with("VAN "): out[t.substr(4)] = true
		elif t.begins_with("NINCS "): out[t.substr(6)] = false
	return out

# A jel beállítása a futás eredménye alapján; igazat ad, ha a parancsikon ott van
func _parancsikon_eredmeny(feladat: Dictionary, eredmeny: Dictionary) -> bool:
	var kulcs := str(feladat["kulcs"])
	var van := bool(eredmeny.get(kulcs, false))
	if van:
		cfg.set_value("state", kulcs, PARANCSIKON_KESZ)
		cfg.set_value("state", kulcs + "_cel", str(feladat["cel"]))
	elif bool(feladat["letrehoz"]):
		cfg.set_value("state", kulcs, PARANCSIKON_PROBALT)       # nem sikerült: induláskor nem erőltetjük
	else:
		# a már elkészült parancsikont a játékos törölte: így marad, csak az új helyet jegyezzük meg
		cfg.set_value("state", kulcs + "_cel", str(feladat["cel"]))
	return van

# Induláskor a már korábban telepített játékok is megkapják (egyszer) az asztali parancsikont – különben csak
# a következő játékfrissítéskor kerülne ki –, és a régebbi indító által ellenőrzés nélkül „késznek” jelölt,
# de hiányzó parancsikont is egyszer újra megpróbáljuk. Egyetlen PowerShell-futás az összeshez.
func _parancsikonok_a_telepitettekhez() -> void:
	if OS.get_name() != "Windows" or OS.has_feature("editor"): return
	var eredeti := game_idx
	var feladatok: Array = []
	for i in range(GAMES.size()):
		_load_game(i)
		if installed_version != "" and _game_installed():
			var f := _parancsikon_feladat("indulas")
			if not f.is_empty(): feladatok.append(f)
	_load_game(eredeti)
	if feladatok.is_empty(): return
	var eredmeny := _parancsikon_futtat(feladatok)
	for f: Dictionary in feladatok: _parancsikon_eredmeny(f, eredmeny)
	cfg.save(CFG_PATH)

# A játék oldalán lévő „Parancsikon az asztalra” gomb: akkor is elkészíti, ha korábban törölték
func _parancsikon_gomb() -> void:
	if busy or not _game_installed(): return
	if _asztali_parancsikon("kezi"):
		_status("A(z) %s parancsikonja az asztalon van." % _label_of(game()), S.GREEN)
	else:
		_status("A parancsikont nem sikerült az asztalra tenni.", S.RED)
	cfg.save(CFG_PATH)

# Egy zip kibontása a megadott mappába ("" = rendben)
# Biztonság („zip-slip”): a csomag egyetlen fájlja sem kerülhet a célmappán kívülre – a teljes (abszolút)
# utat, a meghajtóbetűt és a „..” részt tartalmazó bejegyzés miatt az egész csomagot elutasítjuk, még
# mielőtt bármit kiírnánk.
func _extract_zip(zip_path: String, dest: String) -> String:
	var zr := ZIPReader.new()
	if zr.open(zip_path) != OK: return "A letöltött csomagot nem sikerült megnyitni."
	var files := zr.get_files()
	if files.is_empty():
		zr.close()
		return "A letöltött csomag üres."
	var strip := _common_prefix(files)
	var gyoker := dest.replace("\\", "/").simplify_path().rstrip("/")
	var celok := {}                      # zip-bejegyzés -> a kiírandó fájl teljes útja
	for f in files:
		if f.ends_with("/"): continue
		var rel: String = f.substr(strip.length())
		if rel == "": continue
		var target := _zip_cel(gyoker, f, rel)
		if target == "":
			zr.close()
			return "A letöltött csomag hibás (szabálytalan fájlnév: %s) – nem bontom ki." % f.left(120)
		celok[f] = target
	DirAccess.make_dir_recursive_absolute(dest)
	for f in celok:
		var target: String = celok[f]
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		var out := FileAccess.open(target, FileAccess.WRITE)
		if out == null:
			zr.close()
			return "Nem sikerült írni: %s" % target
		out.store_buffer(zr.read_file(f))
		out.close()
	zr.close()
	return ""

# Egy zip-bejegyzés célútja a gyökérmappán belül, vagy "" ha kivezetne belőle (abszolút út, meghajtó, „..”).
static func _zip_cel(gyoker: String, bejegyzes: String, rel: String) -> String:
	for ut in [bejegyzes, rel]:
		var n := str(ut).replace("\\", "/")
		if n.begins_with("/") or n.contains(":"): return ""
		for resz in n.split("/"):
			if resz == "..": return ""
	var target := gyoker.path_join(rel.replace("\\", "/")).simplify_path()
	if not target.begins_with(gyoker + "/"): return ""
	return target

# A GitHub zip-jei egy közös mappával kezdődnek (pl. "birodalom-abc1234/") – ezt vágjuk le.
# FONTOS: a macOS-csomagban minden fájl a „…app/” mappában van – az a program maga,
# azt nem szabad levágni, különben szétesik az alkalmazás.
func _common_prefix(files: PackedStringArray) -> String:
	var first: String = files[0]
	var slash := first.find("/")
	if slash < 0: return ""
	var prefix := first.substr(0, slash + 1)
	if prefix.to_lower().ends_with(".app/"): return ""
	for f in files:
		if not f.begins_with(prefix): return ""
	return prefix

func _rm_tree(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for sub in d.get_directories():
		_rm_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _dir_empty(path: String) -> bool:
	var d := DirAccess.open(path)
	return d != null and d.get_files().is_empty() and d.get_directories().is_empty()

# ── Játék törlése ─────────────────────────────────────────────
# A „Játék törlése” gomb a kiválasztott játék MINDEN gépen lévő nyomát eltávolítja: a telepítési mappát
# (csak ha az indító hozta létre – a marker-fájl jelzi), a játék adatmappáját (…/app_userdata/<név>: mentések,
# beállítások, letöltött kiegészítők, fiók.json), az asztali parancsikont és az indító róla szóló bejegyzéseit.
# A megvásárolt kiegészítők joga a fiókban / a licenckulcsban marad: újratelepítés után újra letölthetők.
# A törölt játékot az indító nem tölti le magától újra, és fiók.json-t sem ír neki, amíg újra nem telepítik.

var torles_popup: PopupPanel
var proba_asztal := ""        # csak próbához: az „asztal” helyett ebben a mappában keresi a parancsikont

# mint a _rm_tree, de a mappán belüli hivatkozásokat (symlink) nem követi, csak magát a hivatkozást törli
func _rm_tree_biztos(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for sub in d.get_directories():
		if d.is_link(sub):
			DirAccess.remove_absolute(path.path_join(sub))
		else:
			_rm_tree_biztos(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _torolt(key: String) -> bool:
	return bool(cfg.get_value("torolt", key, false))

# a játék adatmappái (a régi nevűvel együtt, ha van)
func _adat_mappak(g: Dictionary) -> Array:
	var out := []
	var key := str(g["key"])
	var alap := OS.get_user_data_dir().get_base_dir()
	for nev in [SESSION_GAMES.get(key, ""), SESSION_REGI.get(key, "")]:
		if str(nev) == "": continue
		var p := alap.path_join(str(nev))
		# az indító saját adatmappáját soha
		if p.simplify_path() == OS.get_user_data_dir().simplify_path(): continue
		if DirAccess.dir_exists_absolute(p): out.append(p)
	return out

# a telepítési mappák (a régi nevűvel együtt) – csak amelyikben ott az indító jele
func _telepitesi_mappak(g: Dictionary) -> Array:
	var out := []
	var marker := str(g["marker"])
	var helyek := [install_dir]
	if g.has("regi_dir"):
		helyek.append(_default_install_dir().get_base_dir().path_join(str(g["regi_dir"])))
	for p in helyek:
		if DirAccess.dir_exists_absolute(str(p)) and FileAccess.file_exists(str(p).path_join(marker)):
			out.append(str(p))
	return out

func _van_mit_torolni() -> bool:
	var g := game()
	return installed_version != "" or not _telepitesi_mappak(g).is_empty() or not _adat_mappak(g).is_empty()

func _mappa_meret(path: String) -> int:
	var d := DirAccess.open(path)
	if d == null: return 0
	var s := 0
	for f in d.get_files():
		var fa := FileAccess.open(path.path_join(f), FileAccess.READ)
		if fa != null:
			s += fa.get_length()
			fa.close()
	for sub in d.get_directories():
		s += _mappa_meret(path.path_join(sub))
	return s

func _torles_kerdes() -> void:
	if busy: return
	var g := game()
	var nev := _label_of(g)
	var telep := _telepitesi_mappak(g)
	var adat := _adat_mappak(g)
	var meret := 0
	for p in telep + adat: meret += _mappa_meret(str(p))
	if torles_popup != null and is_instance_valid(torles_popup): torles_popup.queue_free()
	torles_popup = PopupPanel.new()
	add_child(torles_popup)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(600, 0)
	v.add_theme_constant_override("separation", 8)
	torles_popup.add_child(v)
	v.add_child(S.make_title("%s törlése" % nev, 24, S.GOLD_LIGHT))
	var sorok := PackedStringArray()
	sorok.append("A gépről MINDEN törlődik, ami ehhez a játékhoz tartozik:")
	var nevek := func(lista: Array) -> String:
		return ", ".join(PackedStringArray(lista.map(func(p): return "„%s” mappa" % str(p).get_file())))
	sorok.append("•  a telepített játék" + (" (%s)" % nevek.call(telep) if not telep.is_empty() else " (nincs a gépen)"))
	sorok.append("•  a mentések, a beállítások és a letöltött kiegészítők" + (" (%s)" % nevek.call(adat) if not adat.is_empty() else " (nincsenek)"))
	if OS.get_name() == "Windows": sorok.append("•  az asztali parancsikon")
	sorok.append("Összesen kb. %s." % String.humanize_size(meret))
	sorok.append("A mentett játékállások NEM hozhatók vissza. A megvásárolt kiegészítők a fiókodban megmaradnak: újratelepítés után újra letölthetők.")
	var l := Label.new()
	l.text = "\n".join(sorok)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 600
	l.add_theme_color_override("font_color", S.GOLD_LIGHT if S.skin == "heptarchia" else S.TEXT)
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var igen := _button(row, "Igen, mindent törlök", func():
		torles_popup.hide()
		_jatek_torles())
	igen.size_flags_horizontal = SIZE_EXPAND_FILL
	igen.add_theme_color_override("font_color", S.RED)
	var megse := _button(row, "Mégse", func(): torles_popup.hide())
	megse.size_flags_horizontal = SIZE_EXPAND_FILL
	torles_popup.reset_size()
	torles_popup.popup_centered()
	megse.grab_focus()

func _jatek_torles() -> void:
	if busy: return
	var g := game()
	var key := str(g["key"])
	var nev := _label_of(g)
	busy = true
	_refresh_labels()
	_status("%s törlése…" % nev)
	await get_tree().process_frame
	var maradt := PackedStringArray()
	for p in _telepitesi_mappak(g):
		_rm_tree_biztos(str(p))
		if DirAccess.dir_exists_absolute(str(p)): maradt.append(str(p))
	for p in _adat_mappak(g):
		_rm_tree_biztos(str(p))
		if DirAccess.dir_exists_absolute(str(p)): maradt.append(str(p))
	# asztali parancsikon (Windows); a nevet kódolva adjuk át, hogy az ékezetek ne sérüljenek
	if OS.get_name() == "Windows":
		var q := func(s: String) -> String: return "'" + s.replace("'", "''") + "'"
		var asztal: String = "([Environment]::GetFolderPath('Desktop'))" if proba_asztal == "" else q.call(proba_asztal)
		var ps: String = "$l = Join-Path " + asztal + " " + q.call(nev + ".lnk") \
			+ "; if (Test-Path -LiteralPath $l) { Remove-Item -LiteralPath $l -Force }"
		OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-EncodedCommand",
			Marshalls.raw_to_base64(ps.to_utf16_buffer())])
	# az indító bejegyzései a játékról (a telepített változat, a parancsikon jele, a kiegészítők letöltött változata)
	for sec in ["state:" + key, "paths:" + key]:
		if cfg.has_section(sec): cfg.erase_section(sec)
	for k in ["parancsikon_" + key, "parancsikon_" + key + "_cel"]:
		if cfg.has_section_key("state", k): cfg.erase_section_key("state", k)
	for d in DLCS.get(key, []):
		if cfg.has_section_key("dlc:" + str(d["key"]), "version"): cfg.erase_section_key("dlc:" + str(d["key"]), "version")
	cfg.set_value("torolt", key, true)
	installed_version = ""
	installed_mode = ""
	install_dir = _default_install_dir()
	cfg.save(CFG_PATH)
	busy = false
	_progress(0, "")
	if maradt.is_empty():
		_status("%s törölve: a gépen nem maradt belőle semmi." % nev, S.GREEN)
	else:
		_status("Nem minden törlődött (fut még a játék? zárd be, és próbáld újra): %s" % ", ".join(maradt), S.RED)
	_refresh_labels()
	_refresh_dlc()

# ── Indítás ───────────────────────────────────────────────────

func _find_file(dir_path: String, matcher: Callable, depth: int = 3) -> String:
	var d := DirAccess.open(dir_path)
	if d == null: return ""
	for f in d.get_files():
		if matcher.call(f): return dir_path.path_join(f)
	if depth <= 0: return ""
	for sub in d.get_directories():
		var found := _find_file(dir_path.path_join(sub), matcher, depth - 1)
		if found != "": return found
	return ""

func _game_exe() -> String:
	return _game_exe_in(install_dir)

func _game_exe_in(dir_path: String) -> String:
	if _is_mac():
		var app := _find_app(dir_path)
		return app.path_join("Contents/MacOS").path_join(_mac_binary(app)) if app != "" else ""
	# A konzolos segédprogram (…console.exe) mellette van, azt nem indítjuk.
	return _find_file(dir_path, func(f: String):
		return f.ends_with(".exe") and not f.to_lower().contains("unins") \
			and not f.to_lower().contains("console"))

# macOS: a letöltött csomagban egy .app "mappa" van
func _find_app(dir_path: String, depth: int = 3) -> String:
	var d := DirAccess.open(dir_path)
	if d == null: return ""
	for sub in d.get_directories():
		if sub.ends_with(".app") and not sub.to_lower().contains("indito") \
				and not sub.to_lower().contains("launcher"):
			return dir_path.path_join(sub)
	if depth <= 0: return ""
	for sub in d.get_directories():
		var found := _find_app(dir_path.path_join(sub), depth - 1)
		if found != "": return found
	return ""

func _mac_binary(app_path: String) -> String:
	var d := DirAccess.open(app_path.path_join("Contents/MacOS"))
	if d == null: return ""
	var files := d.get_files()
	return files[0] if not files.is_empty() else ""

# A ZIP-ből kicsomagolt fájlok elvesztik a futtatási jogot, a Mac pedig „karanténba” teszi
# a letöltött programokat – ezt kell rendbe tenni, különben nem indul el.
func _fix_mac_permissions() -> void:
	if not _is_mac(): return
	var app := _find_app(install_dir)
	if app == "": return
	OS.execute("/bin/chmod", ["-R", "+x", app.path_join("Contents/MacOS")])
	OS.execute("/usr/bin/xattr", ["-dr", "com.apple.quarantine", app])

func _game_project() -> String:
	return _game_project_in(install_dir)

func _game_project_in(dir_path: String) -> String:
	var p := _find_file(dir_path, func(f: String): return f == "project.godot")
	return p.get_base_dir() if p != "" else ""

func _game_installed() -> bool:
	if not DirAccess.dir_exists_absolute(install_dir): return false
	return _game_exe() != "" or _game_project() != ""

func play() -> void:
	if _need_login(): return
	var exe := _game_exe()
	if exe != "":
		# előbb a játékidő-munkamenet: ha megvan, a figyelőnk méri, és ezt a kapcsolóval jelezzük a játéknak
		# (a játék saját mérője – scripts/jatekido.gd – ilyenkor hallgat); ha nincs, a játék maga mér
		var s := await _jelenlet_start(str(game()["key"]))
		var kapcs := JELENLET_KAPCSOLO if not s.is_empty() else PackedStringArray()
		var pid := -1
		if _is_mac():
			_fix_mac_permissions()
			var nyit := PackedStringArray(["-a", _find_app(install_dir)])
			if not kapcs.is_empty(): nyit.append_array(PackedStringArray(["--args"]) + kapcs)
			OS.create_process("/usr/bin/open", nyit)
		else:
			pid = OS.create_process(exe, kapcs)
		_status("A játék elindult.", S.GREEN)
		_jelenlet_figyelo(pid, exe if _is_mac() else "", s)
		await get_tree().create_timer(1.5).timeout
		get_tree().quit()
		return
	var project := _game_project()
	if project == "":
		_status("Nem találom a telepített játékot. Tölts le egy változatot!", S.RED)
		return
	if godot_exe == "" or not FileAccess.file_exists(godot_exe):
		_status("Ehhez a változathoz Godot kell. Add meg az elérési útját a Beállításokban!", S.RED)
		return
	if _needs_import():
		_start_import()          # ha még nem futott le, most pótoljuk
		return
	var s := await _jelenlet_start(str(game()["key"]))
	var godot_pid := OS.create_process(godot_exe, PackedStringArray(["--path", project])
		+ (JELENLET_KAPCSOLO if not s.is_empty() else PackedStringArray()))
	_status("A játék elindult (Godot).", S.GREEN)
	_jelenlet_figyelo(godot_pid, "", s)
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()

# ── Játékidő és jelenlét ──────────────────────────────────────────
# A launcher a játék indítása után bezárul, ezért a játékidőt egy kis rejtett figyelő méri: a szervertől
# (`jelenlet` függvény, a fiók tokenjével) kapott munkamenet-azonosítóval és kulccsal 2 percenként jelez,
# amíg a játék fut, a végén pedig lezárja a munkamenetet. A figyelőben a nyilvános kulcson kívül csak ez a
# kettő van (a fiók tokenje nem). Ha a szerver nem érhető el, a játék ettől még ugyanúgy elindul.
#   Windows: rejtett PowerShell, a játék folyamatazonosítójával (pid).
#   macOS: az „open” nem adja meg a játék pid-jét – a /bin/sh figyelő a futó program elérési útját keresi
#   (ps); ha 90 mp-en belül nem látja, lezárja a munkamenetet.
const JELENLET_BEAT := 120      # másodperc a jelzések között
const JELENLET_PATH := "/functions/v1/jelenlet"

# [sid, kulcs] – vagy üres tömb, ha nincs belépve / nem sikerült (5 mp-es korláttal)
func _jelenlet_start(game_key: String) -> Array:
	if not _acc_enabled() or not _acc_logged_in(): return []
	if not _is_mac() and OS.get_name() != "Windows": return []     # figyelő csak ezekre van: máshol a játék mér
	# indításkor a belépés megújítása még futhat: rövid ideig megvárjuk a tokent
	var var_ido := 0.0
	while acc_token == "" and var_ido < 5.0:
		await get_tree().create_timer(0.25).timeout
		var_ido += 0.25
	if acc_token == "": return []
	acc_timeout = 5.0
	var r := await _acc_call(HTTPClient.METHOD_POST, JELENLET_PATH,
		{"action": "start", "game": game_key, "machine": OS.get_name()}, acc_token)
	acc_timeout = 30.0
	if int(r[0]) != 200 or not (r[1] is Dictionary): return []
	var sid := int((r[1] as Dictionary).get("sid", 0))
	var key := str((r[1] as Dictionary).get("key", ""))
	if sid <= 0 or not RegEx.create_from_string("^[0-9a-f]{64}$").search(key): return []
	return [sid, key]

# Ezzel jelezzük a játéknak, hogy a launcher méri a játékidőt (a játék scripts/jatekido.gd-je ilyenkor nem küld)
var JELENLET_KAPCSOLO := PackedStringArray(["--", "--launcher-meri"])

# a rejtett figyelő indítása a már megnyitott munkamenethez (s = [sid, kulcs]; üres = nincs mérés)
func _jelenlet_figyelo(pid: int, mac_exe: String, s: Array) -> void:
	if s.is_empty() or (not _is_mac() and pid <= 0): return
	if _is_mac():
		OS.create_process("/bin/sh", _jelenlet_sh_args(pid, mac_exe, int(s[0]), str(s[1])))
	elif OS.get_name() == "Windows":
		var encoded := Marshalls.raw_to_base64(_jelenlet_ps(pid, int(s[0]), str(s[1])).to_utf16_buffer())
		OS.create_process("powershell.exe", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
			"-EncodedCommand", encoded], false)

# Windows-figyelő: amíg a pid él, 2 percenként „beat”, utána „stop”. (A szerver új sid-et adhat alvás után.)
func _jelenlet_ps(pid: int, sid: int, key: String) -> String:
	return "\n".join([
		"$ErrorActionPreference = 'SilentlyContinue'; $ProgressPreference = 'SilentlyContinue'",
		"[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12",
		"$u = '" + ACCOUNT_URL + JELENLET_PATH + "'; $h = @{ apikey = '" + ACCOUNT_ANON_KEY + "' }",
		"$script:sid = " + str(sid) + "; $key = '" + key + "'",
		"function Kuld($a) { try { $r = Invoke-RestMethod -Uri $u -Method Post -Headers $h -ContentType 'application/json' -TimeoutSec 20 "
			+ "-Body ('{\"action\":\"' + $a + '\",\"sid\":' + $script:sid + ',\"key\":\"' + $key + '\"}'); "
			+ "if ($r.sid) { $script:sid = [long]$r.sid } } catch {} }",
		"$p = Get-Process -Id " + str(pid),
		"if ($p) { while (-not $p.WaitForExit(" + str(JELENLET_BEAT * 1000) + ")) { Kuld 'beat' } }",
		"Kuld 'stop'",
	])

# macOS-figyelő (/bin/sh -c <szkript> sh <mód> <cél> <program> <url> <kulcs> <sid> <munkamenet-kulcs>):
#   mód "pid": a cél a játék pid-je; mód "app": a cél a .app mappa, a program a Contents/MacOS-beli fájl neve.
# A teljes elérési út csak a szkripten belül áll össze (környezeti változóban adjuk az awk-nak), így a figyelő
# a saját parancssorát nem találja meg a ps listájában.
func _jelenlet_sh_args(pid: int, mac_exe: String, sid: int, key: String) -> PackedStringArray:
	var sh := "\n".join([
		"M=\"$1\"; A=\"$2\"; B=\"$3\"; U=\"$4\"; H=\"$5\"; S=\"$6\"; K=\"$7\"",
		"fut() { if [ \"$M\" = pid ]; then kill -0 \"$A\" 2>/dev/null; else ps -axo command= | "
			+ "P=\"$A/Contents/MacOS/$B\" awk 'index($0, ENVIRON[\"P\"]) == 1 { f = 1 } END { exit !f }'; fi; }",
		"kuld() { R=$(curl -s -m 20 -X POST \"$U\" -H \"apikey: $H\" -H 'Content-Type: application/json' "
			+ "-d \"{\\\"action\\\":\\\"$1\\\",\\\"sid\\\":$S,\\\"key\\\":\\\"$K\\\"}\"); "
			+ "N=$(printf '%s' \"$R\" | sed -n 's/.*\"sid\":\\([0-9][0-9]*\\).*/\\1/p'); if [ -n \"$N\" ]; then S=\"$N\"; fi; }",
		"i=0; while [ $i -lt 18 ] && ! fut; do sleep 5; i=$((i+1)); done",
		"while fut; do n=0; while [ $n -lt " + str(int(JELENLET_BEAT / 5.0)) +" ] && fut; do sleep 5; n=$((n+1)); done; "
			+ "if fut; then kuld beat; fi; done",
		"kuld stop",
	])
	var mode := "pid" if pid > 0 else "app"
	var app := mac_exe.get_base_dir().get_base_dir().get_base_dir()   # …/X.app/Contents/MacOS/bin → …/X.app
	return PackedStringArray(["-c", sh, "sh", mode, str(pid) if pid > 0 else app, mac_exe.get_file(),
		ACCOUNT_URL + JELENLET_PATH, ACCOUNT_ANON_KEY, str(sid), key])
