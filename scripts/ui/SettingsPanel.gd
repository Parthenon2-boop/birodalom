class_name SettingsPanel
extends PanelContainer

# Beállítások — grafika és hang. Ugyanez a panel jelenik meg a főmenüben
# és a játék közbeni menüben is, hogy a két helyen ne kelljen két külön
# felületet karbantartani. Minden változás azonnal érvényes és mentődik
# (Settings autoload -> user://options.json).

const FPS_CHOICES := [30, 60, 120, 0]      # 0 = korlátlan

var _rows: Array[Control] = []
var _title: Label = null

func _ready() -> void:
	_build()
	# Nyelvváltáskor (akár innen, akár a főmenü fülén) a panel újraépül,
	# így minden felirata az új nyelven áll.
	Lang.language_changed.connect(_on_language_changed)

func _on_language_changed(_code: String) -> void:
	_kb_varakozik = ""
	_kb_gombok.clear()
	_rows.clear()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_build()

func _build() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	# A panel a saját címét hozza, hogy bárhová beilleszthető legyen.
	_title = _section(box, "beallitasok")
	_title.add_theme_font_size_override("font_size", 20)
	box.add_child(HSeparator.new())
	_lang_row(box)
	box.add_child(HSeparator.new())
	_section(box, "beall_grafika")
	_detail_row(box)
	_check(box, "beall_teljes_kepernyo", Settings.fullscreen,
		func(v: bool) -> void: Settings.set_fullscreen(v))
	_check(box, "beall_vsync", Settings.vsync,
		func(v: bool) -> void: Settings.set_vsync(v))
	_fps_row(box)
	# A VILÁG két ideje: az időjárás (eső, hó, köd, tengeri vihar) és a
	# nappal-éjszaka ciklus. Mindkettő a látványt ÉS a szimulációt érinti
	# (tempó, látótáv), ezért kapcsolható — gyenge gépen vagy ha zavar.
	_check(box, "beall_idojaras", Settings.weather_on,
		func(v: bool) -> void:
			Settings.weather_on = v
			Settings.save_options())
	_check(box, "beall_nappal_ejszaka", Settings.day_night,
		func(v: bool) -> void:
			Settings.day_night = v
			Settings.save_options())
	# RAGYOGÁS: a láng, a torkolattűz és a lámpák túlcsordulása. Teljes
	# képernyős utómunka — gyenge gépen ezt érdemes először levenni.
	_check(box, "beall_ragyogas", Settings.bloom,
		func(v: bool) -> void:
			Settings.bloom = v
			Settings.save_options())
	# HOZZÁFÉRHETŐSÉG: a felület mérete és a színtévesztő paletta.
	_cycle(box, "beall_felulet_meret", Settings.UI_SCALES, Settings.ui_scale,
		func(v: float) -> void: Settings.set_ui_scale(v),
		func(v: float) -> String: return "%d%%" % int(round(v * 100.0)))
	_check(box, "beall_szinteveszto", Settings.colorblind,
		func(v: bool) -> void: Settings.set_colorblind(v))
	# JÁTÉKSEBESSÉG: csak egyjátékos módban érvényes (hálózaton mindig 1×).
	_cycle(box, "beall_jatek_sebesseg", Settings.GAME_SPEEDS, Settings.game_speed,
		func(v: float) -> void: Settings.set_game_speed(v),
		func(v: float) -> String: return ("%.1f×" % v).replace(".0×", "×"),
		"beall_jatek_sebesseg_sugo")

	box.add_child(HSeparator.new())
	_section(box, "beall_hang")
	_check(box, "beall_zene", Settings.music_on,
		func(v: bool) -> void: Settings.set_music_on(v))
	_slider(box, "beall_zene_hangero", Settings.music_vol,
		func(v: float) -> void: Settings.set_music_vol(v))
	_check(box, "beall_hangok", Settings.sfx_on,
		func(v: bool) -> void: Settings.set_sfx_on(v))
	_slider(box, "beall_hangok_hangero", Settings.sfx_vol,
		func(v: float) -> void: Settings.set_sfx_vol(v))

	box.add_child(HSeparator.new())
	_billentyuk(box)

	custom_minimum_size = Vector2(340, 0)

# --- BILLENTYŰK  (index.html 26/C) ---
#
# Csoportonként felsorolva; a gombra kattintva a KÖVETKEZŐ leütött billentyű
# lesz az új kiosztás. Esc közben visszalép. A lista görgethető, hogy a
# panel ne nőjön a képernyőn túl.
var _kb_gombok := {}
var _kb_varakozik: String = ""

func _billentyuk(box: VBoxContainer) -> void:
	var fejlec := HBoxContainer.new()
	box.add_child(fejlec)
	var cim := Label.new()
	cim.text = Lang.t("beall_billentyuk")
	cim.add_theme_font_size_override("font_size", 15)
	cim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fejlec.add_child(cim)
	var vissza := Button.new()
	vissza.text = Lang.t("beall_alaphelyzet")
	vissza.add_theme_font_size_override("font_size", 11)
	vissza.pressed.connect(func() -> void:
		Settings.reset_keys()
		_kb_varakozik = ""
		_kb_frissit()
		SFX.play("click"))
	fejlec.add_child(vissza)
	# Görgethető lista: sok akció van, a panel viszont ne nyúljon el.
	var gorgo := ScrollContainer.new()
	Style.gorgeto_hezag(gorgo)
	gorgo.custom_minimum_size = Vector2(0, 190)
	gorgo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(gorgo)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gorgo.add_child(lista)
	_kb_gombok.clear()
	var elozo := ""
	for a in Settings.KEY_ACTIONS:
		var akcio := str(a["k"])
		var csoport := str(a["csoport"])
		if csoport != elozo:
			elozo = csoport
			var cs := Label.new()
			cs.text = Lang.t(csoport)
			cs.add_theme_font_size_override("font_size", 12)
			cs.add_theme_color_override("font_color", Color(0.72, 0.68, 0.58))
			lista.add_child(cs)
		var sor := HBoxContainer.new()
		sor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Label.new()
		l.text = Lang.t("kb_" + akcio)
		l.add_theme_font_size_override("font_size", 12)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sor.add_child(l)
		var g := Button.new()
		g.custom_minimum_size = Vector2(88, 24)
		g.add_theme_font_size_override("font_size", 12)
		g.pressed.connect(func() -> void:
			_kb_varakozik = akcio
			_kb_frissit()
			SFX.play("click"))
		sor.add_child(g)
		lista.add_child(sor)
		_kb_gombok[akcio] = g
	_kb_frissit()

func _kb_frissit() -> void:
	for akcio in _kb_gombok:
		var g: Button = _kb_gombok[akcio]
		if str(akcio) == _kb_varakozik:
			g.text = Lang.t("kb_nyomj")
			g.add_theme_color_override("font_color", Color("e8c96a"))
		else:
			g.text = Settings.key_label(Settings.key_of(str(akcio)))
			g.remove_theme_color_override("font_color")

# A várakozó gomb elkapja a következő billentyűt.
func _input(event: InputEvent) -> void:
	if _kb_varakozik == "": return
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var kb := event as InputEventKey
	get_viewport().set_input_as_handled()
	if kb.keycode == KEY_ESCAPE:
		_kb_varakozik = ""
		_kb_frissit()
		return
	if not Settings.set_key(_kb_varakozik, kb.keycode):
		# Foglalt billentyű (felület vagy kamera): marad a régi.
		SFX.play("deny")
	_kb_varakozik = ""
	_kb_frissit()

# NYELV: a játék közben is átváltható. Minden nyelv egy gomb a zászlajával;
# a választott ki van emelve. A felületek a Lang.language_changed jelre
# frissítik magukat.
func _lang_row(box: VBoxContainer) -> void:
	_section(box, "valassz_nyelvet")
	var sor := HBoxContainer.new()
	sor.add_theme_constant_override("separation", 4)
	for c in Lang.codes():
		var kod: String = c
		var b := Button.new()
		b.name = "Lang_" + kod
		b.text = Lang.language_name(kod)
		b.icon = Style.flag_texture(Lang.flag_of(kod), 3)
		b.add_theme_constant_override("icon_max_width", 20)
		b.add_theme_font_size_override("font_size", 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 28)
		b.clip_text = true
		if kod == Lang.code:
			b.add_theme_stylebox_override("normal",
				Style.button_box(Style.HOVER, Style.GOLD))
			b.add_theme_color_override("font_color", Color.WHITE)
		b.pressed.connect(func() -> void:
			SFX.play("click")
			if kod != Lang.code: Lang.set_language(kod))
		sor.add_child(b)
	box.add_child(sor)

func _section(box: VBoxContainer, key: String) -> Label:
	var l := Label.new()
	l.text = Lang.t(key)
	l.add_theme_font_size_override("font_size", 15)
	box.add_child(l)
	return l

# Be/ki kapcsoló: felirat balra, gomb jobbra.
func _check(box: VBoxContainer, key: String, value: bool,
		on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = Lang.t(key)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = value
	b.custom_minimum_size = Vector2(72, 26)
	b.text = Lang.t("be") if value else Lang.t("ki")
	b.toggled.connect(func(v: bool) -> void:
		b.text = Lang.t("be") if v else Lang.t("ki")
		on_change.call(v)
		SFX.play("click"))
	row.add_child(b)
	box.add_child(row)
	_rows.append(row)

func _slider(box: VBoxContainer, key: String, value: float,
		on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = Lang.t(key)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(140, 20)
	var num := Label.new()
	num.custom_minimum_size = Vector2(38, 0)
	num.text = "%d%%" % int(round(value * 100.0))
	s.value_changed.connect(func(v: float) -> void:
		num.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v))
	row.add_child(s)
	row.add_child(num)
	box.add_child(row)
	_rows.append(row)

# Részletesség: gyenge, régi gépen az "alacsony" lekapcsolja a folyamatosan
# mozgó apróságokat, és ritkítja a köd meg a minimap frissítését.
const DETAIL_KEYS := ["beall_alacsony", "beall_kozepes", "beall_magas"]

func _detail_row(box: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = Lang.t("beall_reszletesseg")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(110, 26)
	b.text = Lang.t(DETAIL_KEYS[clampi(Settings.detail, 0, 2)])
	b.pressed.connect(func() -> void:
		Settings.set_detail((Settings.detail + 1) % 3)
		b.text = Lang.t(DETAIL_KEYS[Settings.detail])
		SFX.play("click"))
	row.add_child(b)
	box.add_child(row)
	_rows.append(row)
	var sugo := Label.new()
	sugo.text = Lang.t("beall_reszletesseg_sugo")
	sugo.add_theme_font_size_override("font_size", 11)
	sugo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sugo.modulate = Color(1, 1, 1, 0.62)
	box.add_child(sugo)

# Képsebesség-korlát: körbeforgó választó.
func _fps_row(box: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = Lang.t("beall_fps")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 26)
	b.text = _fps_text(Settings.fps_limit)
	b.pressed.connect(func() -> void:
		var i := FPS_CHOICES.find(Settings.fps_limit)
		var nxt: int = FPS_CHOICES[(i + 1) % FPS_CHOICES.size()]
		Settings.set_fps_limit(nxt)
		b.text = _fps_text(nxt)
		SFX.play("click"))
	row.add_child(b)
	box.add_child(row)
	_rows.append(row)

# Körbeforgó választó tetszőleges értéklistához (felületméret, sebesség).
func _cycle(box: VBoxContainer, key: String, choices: Array, value: float,
		on_change: Callable, fmt: Callable, tooltip_key: String = "") -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = Lang.t(key)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := Button.new()
	b.name = "Cycle_" + key
	b.custom_minimum_size = Vector2(96, 26)
	b.text = fmt.call(value)
	if tooltip_key != "":
		l.tooltip_text = Lang.t(tooltip_key)
		b.tooltip_text = l.tooltip_text
		l.mouse_filter = Control.MOUSE_FILTER_PASS
	var allas := [maxi(choices.find(value), 0)]
	b.pressed.connect(func() -> void:
		allas[0] = (int(allas[0]) + 1) % choices.size()
		var v: float = float(choices[allas[0]])
		on_change.call(v)
		b.text = fmt.call(v)
		SFX.play("click"))
	row.add_child(b)
	box.add_child(row)
	_rows.append(row)

func _fps_text(v: int) -> String:
	return Lang.t("beall_korlatlan") if v <= 0 else str(v)
