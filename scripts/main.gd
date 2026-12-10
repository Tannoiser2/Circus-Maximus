extends Control
## Circus Maximus: menu, preparazione, corsa (schermo, computer, telefoni, online), salvataggi e replay.

const NOMI_AURIGHI := ["Scorpo", "Diocle", "Crescente", "Ilaro", "Calamo", "Polinice", "Epafrodito", "Muscloso"]

var rete: Rete
var m: Motore
var ia: IA
var anim: Animatore
var tav: Tavolo2D
var mondo: Mondo3D
var vista3d := false
var cfg := {}               # f -> {chi, uid, nome}
var opzioni := {}
var modo := ""              # "locale", "tv", "online", "ospite"
var radice_ui: Control
var schermo := ""
var _attesa_ia := 0.0
var veloce := false
var scelta_f := ""
var ultimi_dadi := []
var _pubblicato := 0
var _ver := 0
var _eventi_pub := []
var _ultimo_salvato := -1
var replay := false
var tutorial: Tutorial = null
var suoni: Suoni
var _richiesta_mostrata := ""

# nodi della corsa
var area_vista: Control
var barra_alto: HBoxContainer
var lab_turno: Label
var box_ordine: HBoxContainer
var registro: Registro
var comandi: VBoxContainer
var cronaca: RichTextLabel
var dadi_vista: DadiVista
var finestra: Control = null
var pulsante_vista: Button
var tab_anim: TabellaAnim

func _ready() -> void:
	Tema.carica()
	theme = Tema.tema
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento_rete)
	suoni = Suoni.new()
	add_child(suoni)
	anim = Animatore.new()
	var par = rete.parametri()
	if par.has("s"):
		# link di una corsa online
		_menu()
		_entra_online(str(par.s))
		return
	_menu()

func _pulisci() -> void:
	if radice_ui:
		radice_ui.queue_free()
	radice_ui = Control.new()
	radice_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(radice_ui)
	finestra = null

# ============================================================== menu

func _sfondo() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/img/copertina_menu.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	radice_ui.add_child(bg)
	var vel := ColorRect.new()
	vel.color = Color(0.08, 0.05, 0.03, 0.55)
	vel.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice_ui.add_child(vel)

func _menu() -> void:
	schermo = "menu"
	_pulisci()
	_sfondo()
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice_ui.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size.x = 640
	c.add_child(v)
	var t = Tema.etichetta("CIRCVS MAXIMVS", 92, Tema.ORO, Tema.titolo())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Tema.NOTTE)
	v.add_child(t)
	var s = Tema.etichetta("Corse di bighe nell'antica Roma", 30, Tema.MARMO)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_constant_override("outline_size", 6)
	s.add_theme_color_override("font_outline_color", Tema.NOTTE)
	v.add_child(s)
	v.add_child(_spazio(16))
	var voci := [
		["Corsa su questo schermo", func(): _preparazione("locale")],
		["TV e telefoni", func(): _preparazione("tv")],
		["Apri una corsa online", func(): _preparazione("online")],
		["Entra in una corsa online", func(): _chiedi_codice()],
		["Stagione di dieci corse (campagna)", func(): _campagna()],
		["Riprendi la corsa salvata", func(): _riprendi()],
		["Tutorial: la prima corsa guidata", func(): _avvia_tutorial()],
		["Regolamento", func(): _regolamento()],
	]
	for vo in voci:
		var b = Tema.pulsante(vo[0], 30, 560)
		b.custom_minimum_size.y = 62
		b.pressed.connect(vo[1])
		v.add_child(b)
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(r)
	var fs = Tema.pulsante("Schermo intero", 22, 220)
	fs.pressed.connect(func(): _schermo_intero())
	r.add_child(fs)
	var nota = Tema.etichetta("Avalon Hill, 1980 (2a edizione) · versione digitale della ludoteca", 18, Tema.SABBIA)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nota)

func _spazio(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c

func _schermo_intero() -> void:
	if OS.has_feature("web"):
		rete.schermo_intero()
	else:
		var mo := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mo == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

# ============================================================== preparazione della corsa

func _preparazione(mo: String) -> void:
	modo = mo
	schermo = "preparazione"
	_pulisci()
	_sfondo()
	if cfg.is_empty() or mo != "ospite":
		cfg = {}
		for i in 8:
			var f: String = Dati.FAZIONI[i]
			var chi := "computer"
			if i == 0:
				chi = "schermo" if mo != "tv" else "telefono"
			elif mo == "tv" and i < 4:
				chi = "telefono"
			elif mo == "online" and i == 1:
				chi = "online"
			cfg[f] = {"chi": chi, "uid": "", "nome": NOMI_AURIGHI[i]}
	if opzioni.is_empty():
		opzioni = {"livello": "base", "accelerazione2": false, "sforzo_scritto": false, "meteo": false, "critici_cavalli": false,
			"carcasse": false, "specifiche": false, "armi": false, "squadre_alleate": true}
	if mo == "tv" or mo == "online":
		rete.avvia()
	var cont := MarginContainer.new()
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		cont.add_theme_constant_override("margin_" + k, 30)
	radice_ui.add_child(cont)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	cont.add_child(h)
	# a sinistra le fazioni
	var pa = Tema.pannello()
	pa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(pa)
	var v := VBoxContainer.new()
	pa.add_child(v)
	var tit = {"locale": "Corsa su questo schermo", "tv": "TV e telefoni", "online": "Corsa online"}[mo]
	v.add_child(Tema.etichetta(tit.to_upper(), 40, Tema.PORPORA, Tema.titolo()))
	v.add_child(Tema.etichetta("Chi guida ogni fazione? Le bighe «Non corre» restano ai box.", 22, Tema.INCHIOSTRO, null, true))
	var scelte := ["Questo schermo", "Computer", "Non corre"]
	var chiavi := ["schermo", "computer", "no"]
	if mo == "tv":
		scelte = ["Telefono", "Computer", "Non corre", "Questo schermo"]
		chiavi = ["telefono", "computer", "no", "schermo"]
	elif mo == "online":
		scelte = ["Questo computer", "Online (un amico)", "Computer", "Non corre"]
		chiavi = ["schermo", "online", "computer", "no"]
	for i in 8:
		var f: String = Dati.FAZIONI[i]
		var r := HBoxContainer.new()
		v.add_child(r)
		var sw := ColorRect.new()
		sw.color = Tema.colore(f)
		sw.custom_minimum_size = Vector2(36, 36)
		r.add_child(sw)
		r.add_child(Tema.etichetta(Dati.NOMI_FAZIONI[f], 26, Tema.INCHIOSTRO, Tema.titolo(), false, 190))
		var ob := OptionButton.new()
		ob.custom_minimum_size = Vector2(250, 46)
		for s in scelte:
			ob.add_item(s)
		ob.selected = maxi(0, chiavi.find(cfg[f].chi))
		ob.item_selected.connect(func(k): cfg[f].chi = chiavi[k])
		r.add_child(ob)
		var le := LineEdit.new()
		le.text = cfg[f].nome
		le.placeholder_text = "Nome dell'auriga"
		le.custom_minimum_size = Vector2(200, 46)
		le.max_length = 16
		le.text_changed.connect(func(t): cfg[f].nome = t)
		r.add_child(le)
	if mo == "tv" or mo == "online":
		var info = Tema.etichetta("", 22, Tema.PORPORA, null, true)
		info.name = "InfoStanza"
		v.add_child(info)
		var qr = QR.new()
		qr.name = "QR"
		qr.custom_minimum_size = Vector2(220, 220)
		v.add_child(qr)
	# a destra le regole
	var pb = Tema.pannello()
	pb.custom_minimum_size.x = 620
	h.add_child(pb)
	var w := VBoxContainer.new()
	pb.add_child(w)
	w.add_child(Tema.etichetta("REGOLE", 36, Tema.PORPORA, Tema.titolo()))
	var liv := OptionButton.new()
	liv.add_item("Gioco base: chi si ribalta è fuori")
	liv.add_item("Gioco avanzato: relitti, cavalli in fuga, trascinati")
	liv.selected = 1 if opzioni.livello == "avanzato" else 0
	liv.item_selected.connect(func(k): opzioni.livello = ["base", "avanzato"][k])
	w.add_child(liv)
	w.add_child(Tema.etichetta("Regole facoltative (The General)", 24, Tema.INCHIOSTRO, Tema.titolo()))
	var facolt := [
		["accelerazione2", "Partenza con due dadi meno il modificatore"],
		["sforzo_scritto", "La frusta si decide scrivendo la velocità (S)"],
		["meteo", "Tempo: pioggia e fango"],
		["critici_cavalli", "Colpi critici ai cavalli"],
		["carcasse", "Carcasse dei cavalli sulla pista"],
		["specifiche", "Biga su misura: 32 punti, falci, frusta lunga, armi"],
	]
	for fa in facolt:
		var cb := CheckBox.new()
		cb.text = fa[1]
		cb.button_pressed = opzioni.get(fa[0], false)
		cb.add_theme_font_size_override("font_size", 22)
		cb.toggled.connect(func(x): opzioni[fa[0]] = x)
		w.add_child(cb)
	var vista := CheckBox.new()
	vista.text = "Vista 3D del Circo (si cambia anche durante la corsa)"
	vista.button_pressed = vista3d
	vista.add_theme_font_size_override("font_size", 22)
	vista.toggled.connect(func(x): vista3d = x)
	w.add_child(vista)
	w.add_child(_spazio(10))
	var via = Tema.pulsante("Alle mosse!", 32, 300)
	via.custom_minimum_size.y = 66
	via.pressed.connect(_inizia)
	w.add_child(via)
	var ind = Tema.pulsante("Indietro", 24, 200)
	ind.pressed.connect(func(): rete.chiudi(); _menu())
	w.add_child(ind)
	_aggiorna_stanza()

func _aggiorna_stanza() -> void:
	if radice_ui == null:
		return
	var info := radice_ui.find_child("InfoStanza", true, false)
	if info == null:
		return
	if rete.codice == "":
		info.text = "Apro la stanza..." if rete.web else "Le stanze online funzionano nella versione web."
		return
	var t := "Stanza %s. " % rete.codice
	if modo == "tv":
		t += "Inquadra il QR col telefono (o apri %s): chi entra prende un posto «Telefono»." % rete.url
	else:
		t += "Gli amici scelgono «Entra in una corsa online» e scrivono il codice (o aprono il link)."
	var dentro := []
	for f in cfg:
		if cfg[f].uid != "":
			dentro.append("%s: %s" % [Dati.NOMI_FAZIONI[f], cfg[f].nome])
	if dentro.size() > 0:
		t += "\nDentro: " + ", ".join(dentro)
	info.text = t
	var qr: QR = radice_ui.find_child("QR", true, false)
	if qr:
		var link = rete.url if modo == "tv" else rete.url.replace("telefono.html?s=", "?s=")
		qr.imposta(rete.qr(link))

# ============================================================== inizio corsa

func _inizia() -> void:
	var bighe := []
	for i in 8:
		var f: String = Dati.FAZIONI[i]
		if cfg[f].chi == "no":
			continue
		bighe.append({"f": f, "nome": cfg[f].nome, "giocatore": i if cfg[f].chi != "computer" else 100 + i})
	if bighe.size() < 2:
		return
	opzioni.armi = opzioni.get("specifiche", false)
	m = Motore.nuova(opzioni, bighe, int(Time.get_unix_time_from_system()) ^ randi())
	_avvia_corsa()

func _avvia_corsa() -> void:
	ia = IA.new(m)
	anim.collega(m)
	anim.replay = false
	replay = false
	_schermo_corsa()
	m.preleva_eventi()
	_pubblica(true)

func _schermo_corsa() -> void:
	schermo = "corsa"
	_pulisci()
	var bg := ColorRect.new()
	bg.color = Tema.NOTTE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice_ui.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	radice_ui.add_child(v)
	# barra in alto
	var alto := PanelContainer.new()
	alto.add_theme_stylebox_override("panel", Tema.box(Tema.PORPORA.darkened(0.2), Tema.ORO, 2, 0))
	v.add_child(alto)
	barra_alto = HBoxContainer.new()
	barra_alto.add_theme_constant_override("separation", 14)
	alto.add_child(barra_alto)
	lab_turno = Tema.etichetta("", 22, Tema.MARMO, null, false, 330)
	barra_alto.add_child(lab_turno)
	box_ordine = HBoxContainer.new()
	box_ordine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_alto.add_child(box_ordine)
	pulsante_vista = Tema.pulsante("Vista 3D" if not vista3d else "Vista 2D", 20, 120)
	pulsante_vista.pressed.connect(_cambia_vista)
	barra_alto.add_child(pulsante_vista)
	var vel := Tema.pulsante("Veloce: no", 20, 130)
	vel.pressed.connect(func(): veloce = not veloce; vel.text = "Veloce: " + ("sì" if veloce else "no"); anim.velocita = 14.0 if veloce else 7.0)
	barra_alto.add_child(vel)
	pulsante_sogg = Tema.pulsante("Soggettiva", 20, 130)
	pulsante_sogg.pressed.connect(_cambia_soggettiva)
	barra_alto.add_child(pulsante_sogg)
	var aud := Tema.pulsante("Suoni: " + ("sì" if suoni.attivi else "no"), 20, 120)
	aud.pressed.connect(func(): suoni.attiva(not suoni.attivi); aud.text = "Suoni: " + ("sì" if suoni.attivi else "no"))
	barra_alto.add_child(aud)
	var reg := Tema.pulsante("Regole", 20, 100)
	reg.pressed.connect(func(): _regolamento(true))
	barra_alto.add_child(reg)
	var men := Tema.pulsante("Menu", 20, 90)
	men.pressed.connect(_chiedi_menu)
	barra_alto.add_child(men)
	# centro: vista + pannello destro
	var mezzo := HBoxContainer.new()
	mezzo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mezzo.add_theme_constant_override("separation", 0)
	v.add_child(mezzo)
	area_vista = Control.new()
	area_vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area_vista.clip_contents = true
	mezzo.add_child(area_vista)
	var destra := PanelContainer.new()
	destra.add_theme_stylebox_override("panel", Tema.box(Tema.SABBIA, Tema.BRONZO, 2, 0))
	destra.custom_minimum_size.x = 440
	destra.size_flags_horizontal = 0
	destra.clip_contents = true
	mezzo.add_child(destra)
	var dv := VBoxContainer.new()
	destra.add_child(dv)
	registro = Registro.new()
	dv.add_child(registro)
	comandi = VBoxContainer.new()
	comandi.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(comandi)
	# in basso: cronaca e dadi
	var basso := PanelContainer.new()
	basso.add_theme_stylebox_override("panel", Tema.box(Tema.PERGAMENA, Tema.BRONZO, 2, 0))
	basso.custom_minimum_size.y = 150
	v.add_child(basso)
	var bh := HBoxContainer.new()
	basso.add_child(bh)
	cronaca = RichTextLabel.new()
	cronaca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cronaca.scroll_following = true
	cronaca.bbcode_enabled = true
	cronaca.scroll_active = false
	cronaca.add_theme_font_size_override("normal_font_size", 21)
	cronaca.add_theme_font_size_override("bold_font_size", 21)
	bh.add_child(cronaca)
	dadi_vista = DadiVista.new()
	dadi_vista.custom_minimum_size = Vector2(380, 130)
	bh.add_child(dadi_vista)
	_crea_vista()

func _crea_vista() -> void:
	for c in area_vista.get_children():
		c.queue_free()
	tav = null
	mondo = null
	if vista3d:
		mondo = Mondo3D.new()
		mondo.set_anchors_preset(Control.PRESET_FULL_RECT)
		area_vista.add_child(mondo)
		mondo.collega(m, anim)
		mondo.casella_toccata.connect(_casella)
		mondo.casella_sopra.connect(_mostra_rotta)
		mondo.biga_toccata.connect(_seleziona)
	else:
		tav = Tavolo2D.new()
		tav.set_anchors_preset(Control.PRESET_FULL_RECT)
		area_vista.add_child(tav)
		tav.m = m
		tav.anim = anim
		tav.casella_toccata.connect(_casella)
		tav.casella_sopra.connect(_mostra_rotta)
		tav.biga_toccata.connect(_seleziona)
	tab_anim = TabellaAnim.new()
	area_vista.add_child(tab_anim)
	tab_anim.veloce = veloce
	if pulsante_vista:
		pulsante_vista.text = "Vista 2D" if vista3d else "Vista 3D"
	_richiesta_mostrata = ""

func _cambia_vista() -> void:
	vista3d = not vista3d
	soggettiva = false
	_crea_vista()
	_mostra_richiesta(true)
	_testo_soggettiva()

## Soggettiva: si vede la corsa dal carro, con gli occhi dell'auriga che muove (o di quello toccato).
var soggettiva := false
var pulsante_sogg: Button
func _cambia_soggettiva() -> void:
	if not vista3d:
		vista3d = true
		_crea_vista()
		_mostra_richiesta(true)
	soggettiva = not soggettiva
	if mondo:
		mondo.imposta_soggettiva(soggettiva)
		mondo.sogg_f = _chi_in_soggettiva()
	_testo_soggettiva()

func _testo_soggettiva() -> void:
	if pulsante_sogg:
		pulsante_sogg.text = "Dall'alto" if soggettiva else "Soggettiva"
	if pulsante_vista:
		pulsante_vista.text = "Vista 2D" if vista3d else "Vista 3D"

func _chi_in_soggettiva() -> String:
	if scelta_f != "" and m.biga(scelta_f).size() > 0 and (replay or m.st.attiva == ""):
		return scelta_f
	if m.st.attiva != "":
		return m.st.attiva
	for f in cfg:
		if _mio(f):
			return f
	return m.st.bighe[0].f if m.st.bighe.size() > 0 else ""

func _seleziona(f: String) -> void:
	scelta_f = f
	if tav:
		tav.scelta = f
	if mondo:
		mondo.inquadra_biga(f)

func _chiedi_menu() -> void:
	_dialogo("Lasciare la corsa?", "La corsa resta salvata: dal menu si riprende con «Riprendi la corsa salvata».",
		[["Torna al menu", func(): _salva(); rete.chiudi(); m = null; _menu()], ["Continua", func(): _chiudi_finestra()]])

# ============================================================== ciclo

func _process(dt: float) -> void:
	suoni.in_corsa = schermo == "corsa" and m != null and not m.st.get("finita", false) or (replay and schermo == "corsa")
	if schermo != "corsa" or m == null:
		return
	var nc := 0
	for b0 in m.st.bighe:
		var po = anim.pose(b0.f)
		if not po.is_empty() and po.get("corre", false):
			nc += 1
	suoni.corrono = nc
	if soggettiva and mondo:
		mondo.sogg_f = _chi_in_soggettiva()
	_ripristina_auto()
	anim.aggiorna(dt)
	var ev := m.preleva_eventi()
	if ev.size() > 0:
		_eventi(ev)
	_aggiorna_barra()
	if replay:
		return
	if modo == "ospite":
		_mostra_richiesta()
		return
	if not _rotta_coda.is_empty():
		_avanza_rotta()
		return
	if anim.occupato() and not veloce:
		return
	anim.sincronizza()
	if m.st.finita:
		if _richiesta_mostrata != "fine":
			_fine_corsa()
		return
	# il computer risponde alle sue richieste
	var att := m.in_attesa()
	var tocca_ia := []
	for f in att:
		if _chi(f) == "computer":
			tocca_ia.append(f)
	if tocca_ia.size() > 0:
		_attesa_ia -= dt
		if _attesa_ia <= 0.0:
			_attesa_ia = 0.05 if veloce else _pausa_ia(m.st.richiesta.get("tipo", ""))
			var f: String = tocca_ia[0]
			m.rispondi(ia.decidi(f))
			_dopo_risposta()
		return
	_mostra_richiesta()
	if m.st.turno != _ultimo_salvato and m.st.fase == "velocita":
		_ultimo_salvato = m.st.turno
		_salva()

func _pausa_ia(tipo: String) -> float:
	match tipo:
		"passo": return 0.22
		"velocita", "preparazione": return 0.05
		"difesa": return 0.5
	return 0.3

func _chi(f: String) -> String:
	if tutorial and tutorial.controlla(f) != "":
		return tutorial.controlla(f)
	return cfg.get(f, {}).get("chi", "computer")

func _dopo_risposta() -> void:
	_richiesta_mostrata = ""
	_pubblica()

func _eventi(ev: Array) -> void:
	for e in ev:
		_eventi_pub.append(e)
		match e.k:
			"cronaca":
				_scrivi(e.t)
			"muovi":
				anim.accoda(e.f, int(e.da), int(e.a), e.get("come", "avanti"))
			"dadi":
				ultimi_dadi = e.v
				dadi_vista.mostra(e.v, e.get("motivo", ""), Tema.colore(e.get("f", "")))
				suoni.suona("dado", -6.0)
			"tabella":
				if tab_anim:
					tab_anim.veloce = veloce
					tab_anim.aggiungi(e)
			"ribalta":
				suoni.suona("schianto"); suoni.suona("boato", -4.0)
			"frusta", "frustata":
				suoni.suona("frusta", -3.0)
			"speronata":
				suoni.suona("urto")
			"segnalino":
				suoni.suona("boato", -12.0, 1.1)
			"arrivo":
				suoni.suona("boato"); suoni.suona("tromba", -4.0)
			"attiva":
				if mondo and _chi(e.f) == "schermo":
					mondo.inquadra_biga(e.f)
				if registro:
					registro.mostra(m, e.f)
			"turno":
				if int(e.n) == 1:
					suoni.suona("tromba", -2.0)
				else:
					suoni.suona("turno", -12.0)
	if _eventi_pub.size() > 80:
		_eventi_pub = _eventi_pub.slice(_eventi_pub.size() - 80)
	if tutorial:
		tutorial.eventi(ev)

func _scrivi(t: String) -> void:
	if cronaca == null:
		return
	if t.begins_with("—"):
		cronaca.append_text("[b]" + t + "[/b]\n")
	else:
		cronaca.append_text(t + "\n")

func _aggiorna_barra() -> void:
	if lab_turno == null:
		return
	var fase := {"preparazione": "preparazione dei carri", "velocita": "si scrivono le velocità", "movimento": "movimento", "fine_turno": "fine del turno", "finita": "corsa finita"}
	var t := "Turno %d · %s" % [m.st.turno, fase.get(m.st.fase, m.st.fase)]
	if m.st.turno_finale:
		t += " · ULTIMO"
	lab_turno.text = t
	# ordine di estrazione
	var sig = ",".join(m.st.ordine) + m.st.attiva + str(m.st.ordine_i) + str(m.st.segnalini)
	if box_ordine.get_meta("sig", "") == sig:
		return
	box_ordine.set_meta("sig", sig)
	for c in box_ordine.get_children():
		c.queue_free()
	var lu := Tema.etichetta("Delfini %d · Uova %d" % [m.st.segnalini.delfini, m.st.segnalini.uova], 19, Tema.SABBIA, null, false, 170)
	box_ordine.add_child(lu)
	for i in m.st.ordine.size():
		var f: String = m.st.ordine[i]
		var p := PanelContainer.new()
		var bordo = Tema.ORO if f == m.st.attiva else (Tema.NOTTE if i < m.st.ordine_i else Tema.SABBIA)
		p.add_theme_stylebox_override("panel", Tema.box(Tema.colore(f), bordo, 4 if f == m.st.attiva else 2, 6))
		var l := Tema.etichetta(Dati.NOMI_FAZIONI[f].substr(0, 3), 17, Tema.su_colore(f), null, false, 38)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(l)
		p.modulate.a = 0.45 if i < m.st.ordine_i - (1 if m.st.attiva != "" else 0) else 1.0
		box_ordine.add_child(p)

# ============================================================== richieste per chi gioca su questo schermo

func _mostra_richiesta(forza := false) -> void:
	var q: Dictionary = m.st.richiesta
	if q.is_empty():
		if _richiesta_mostrata != "":
			_richiesta_mostrata = ""
			_comandi_vuoti()
		return
	var mie := []
	for f in m.in_attesa():
		if _mio(f):
			mie.append(f)
	var chiave := "%s|%s|%d|%s" % [q.tipo, ",".join(mie), int(m.biga(mie[0]).get("mf_usati", 0)) if mie.size() > 0 else 0, str(m.st.turno)]
	if chiave == _richiesta_mostrata and not forza:
		return
	_richiesta_mostrata = chiave
	if mie.is_empty():
		_comandi_attesa()
		return
	var f: String = mie[0]
	_comandi_vuoti()
	registro.mostra(m, f)
	if tutorial:
		tutorial.richiesta(q, f)
	match q.tipo:
		"preparazione":
			if q.get("specifiche", false):
				_finestra_specifiche(f)
			else:
				_finestra_preparazione(f)
		"velocita":
			_finestra_velocita(f)
		"sforzo":
			_comandi_sforzo(f)
		"passo":
			_comandi_passo(f)
		"difesa":
			_finestra_difesa(f, q)
		"extra":
			_dialogo("Passo in più?", "I cavalli di %s, spaventati dalla frusta, ti offrono un passo in più nel prossimo movimento. Lo prendi?" % Dati.NOMI_FAZIONI[f],
				[["Sì", func(): _rispondi({"si": true})], ["No", func(): _rispondi({"si": false})]])
		"relitto":
			_dialogo("Un relitto davanti!", "%s sta per saltare il relitto. Rallenti preparando il salto (perdi resistenza pari a un dado, ma il tiro sul relitto è più sicuro)?" % Dati.NOMI_FAZIONI[f],
				[["Rallento (resistenza)", func(): _rispondi({"si": true})], ["Tiro dritto", func(): _rispondi({"si": false})]])

## La fazione è comandata da chi sta davanti a questo schermo?
func _mio(f: String) -> bool:
	var chi := _chi(f)
	if modo == "ospite":
		return cfg.get(f, {}).get("uid", "") == rete.uid and rete.uid != ""
	return chi == "schermo"

func _rispondi(r: Dictionary) -> void:
	var q: Dictionary = m.st.richiesta
	if q.is_empty():
		return
	var f: String = m.in_attesa()[0] if m.in_attesa().size() > 0 else ""
	if r.has("f"):
		f = r.f
	_chiudi_finestra()
	if modo == "ospite":
		rete.azione("r", {"f": f, "r": r})
		_richiesta_mostrata = "inviata"
		_comandi_attesa()
		return
	var e := m.rispondi(r)
	if e != "":
		_scrivi("[color=#9e2a1a]%s[/color]" % e)
	_dopo_risposta()

func _comandi_vuoti() -> void:
	for c in comandi.get_children():
		c.queue_free()
	_rotte = {}
	if tav:
		tav.percorso = []
	if mondo:
		mondo.percorso = []
	if tav:
		tav.evidenzia = []
	if mondo:
		mondo.evidenzia = []

func _comandi_attesa() -> void:
	_comandi_vuoti()
	var q: Dictionary = m.st.richiesta
	var att := m.in_attesa()
	if att.is_empty():
		return
	var nomi := []
	for f in att:
		nomi.append(Dati.NOMI_FAZIONI[f])
	var t := "Tocca a: " + ", ".join(nomi)
	var remoti := att.filter(func(f): return _chi(f) in ["telefono", "online"])
	if remoti.size() > 0:
		t += "\n(decide dal " + ("telefono" if _chi(remoti[0]) == "telefono" else "suo computer") + ")"
	comandi.add_child(Tema.etichetta(t, 24, Tema.INCHIOSTRO, null, true))
	if remoti.size() > 0 and modo != "ospite":
		var b = Tema.pulsante("Decidi tu al suo posto", 22, 300)
		b.pressed.connect(func():
			var f: String = remoti[0]
			m.rispondi(ia.decidi(f))
			_dopo_risposta())
		comandi.add_child(b)

func _intestazione(f: String, t: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.box(Tema.colore(f), Tema.ORO, 3, 8))
	var l = Tema.etichetta(t, 24, Tema.su_colore(f), Tema.titolo(), true)
	p.add_child(l)
	comandi.add_child(p)

func _comandi_sforzo(f: String) -> void:
	_comandi_vuoti()
	var b := m.biga(f)
	_intestazione(f, "%s: tocca a te" % Dati.NOMI_FAZIONI[f])
	var t := "Hai scritto %d. Prima di muovere puoi frustare i cavalli: tiri un dado e aggiungi quei passi, perdendo altrettanta resistenza (ora %d)." % [int(b.scritta), int(b.res)]
	if m.st.richiesta.get("turno1", false):
		t += " È la partenza: dopo si toglie il dado della partenza da fermi."
	comandi.add_child(Tema.etichetta(t, 22, Tema.INCHIOSTRO, null, true))
	var si = Tema.pulsante("Frusta i cavalli", 24, 360)
	si.pressed.connect(func(): _rispondi({"si": true}))
	comandi.add_child(si)
	var no = Tema.pulsante("Niente frusta", 24, 360)
	no.pressed.connect(func(): _rispondi({"si": false}))
	comandi.add_child(no)

const COLORI_PASSO := {"avanti": Color(0.3, 0.85, 0.35), "interna": Color(0.3, 0.6, 1.0), "esterna": Color(1.0, 0.85, 0.2), "sbandata": Color(1.0, 0.5, 0.15)}

func _testo_opzione(o: Dictionary) -> String:
	match o.k:
		"avanti": return "Avanti (1)"
		"interna": return "Corsia interna (2)"
		"esterna": return "Corsia esterna (1)"
		"freno": return "Frena: 1 passo = 1 resistenza"
		"sbandata": return "Sbanda a %s (3)" % ("sinistra" if int(o.verso) < 0 else "destra")
		"attacco":
			var n: String = Dati.NOMI_FAZIONI[o.bersaglio]
			match o.tipo:
				"frusta_cavalli": return "Frusta i cavalli di %s (1)" % n
				"frusta_auriga": return "Frusta l'auriga di %s (1)" % n
				"sperona_cavalli": return "Sperona i cavalli di %s (1)" % n
				"sperona_carro": return "Sperona il carro di %s (1)" % n
				"polvere": return "Polvere negli occhi a %s (1)" % n
				"coltello": return "Coltello contro %s (1)" % n
				"lancia": return "Lancia contro %s (2)" % n
				"travolgi": return "Travolgi il trascinato di %s (%d)" % [n, int(o.costo)]
	return o.k

var _opz_correnti := []

func _comandi_passo(f: String) -> void:
	_comandi_vuoti()
	var b := m.biga(f)
	var opz := m.opzioni_passo(b)
	_opz_correnti = opz
	_intestazione(f, "%s muove: passi %d di %d" % [Dati.NOMI_FAZIONI[f], int(b.mf) - int(b.mf_usati), int(b.mf)])
	_rotte = Rotte.calcola(m, b)
	_rotta_vista = -1
	comandi.add_child(Tema.etichetta("Passa sopra una casella dorata per vedere la rotta e clicca per andarci con un solo tocco (con il dito: tocca una volta per vederla, due per partire). Tutti i passi vanno usati.", 19, Tema.INCHIOSTRO, null, true))
	var ev := []
	var griglia := VBoxContainer.new()
	comandi.add_child(griglia)
	for o in opz:
		if o.k == "attacco":
			continue
		var bt := Tema.pulsante(_testo_opzione(o), 21, 380)
		bt.pressed.connect(func(): _rispondi({"op": o}))
		griglia.add_child(bt)
		if COLORI_PASSO.has(o.k):
			ev.append({"sq": o.sq, "col": COLORI_PASSO[o.k]})
	var att := opz.filter(func(o): return o.k == "attacco")
	if att.size() > 0:
		comandi.add_child(Tema.etichetta("Attacchi (uno per casella)", 22, Tema.PORPORA, Tema.titolo()))
		var ga := VBoxContainer.new()
		ga.add_theme_constant_override("separation", 4)
		comandi.add_child(ga)
		for o in att:
			var bt := Tema.pulsante(_testo_opzione(o), 18, 380)
			bt.custom_minimum_size.y = 40
			bt.add_theme_stylebox_override("normal", Tema.box(Tema.PORPORA, Tema.colore(o.bersaglio), 4, 8))
			bt.pressed.connect(func(): _rispondi({"op": o}))
			ga.add_child(bt)
	var auto = Tema.pulsante("Finisci la mossa col computer", 20, 360)
	auto.pressed.connect(func():
		var r := ia.decidi(f)
		_rispondi(r)
		cfg_temporaneo_auto(f))
	comandi.add_child(auto)
	var vicine := {}
	for e in ev:
		vicine[int(e.sq)] = true
	for sq in _rotte:
		if not vicine.has(sq):
			ev.append({"sq": sq, "col": Color(0.55, 0.88, 1.0), "debole": true})
	if tav:
		tav.evidenzia = ev
	if mondo:
		mondo.evidenzia = ev

## Rotte: anteprima al passaggio del mouse (o al primo tocco del dito) e mossa con un clic.
var _rotte := {}
var _rotta_vista := -1
var _rotta_coda := []
var _rotta_f := ""

func _mostra_rotta(sq: int) -> void:
	_rotta_vista = sq
	var perc := []
	var testo := ""
	if sq >= 0 and _rotte.has(sq) and m.st.richiesta.get("tipo", "") == "passo":
		var b := m.biga(m.st.attiva)
		perc.append(int(b.sq))
		for p in _rotte[sq].passi:
			perc.append(int(p.sq))
		var resto: int = int(b.mf) - int(b.mf_usati) - int(_rotte[sq].costo)
		testo = "%d passi" % int(_rotte[sq].costo) + (", ne restano %d" % resto if resto > 0 else "")
		var sic: int = int(_rotte[sq].sicura)
		if sic < 99 and int(b.mf_tot) > sic:
			testo += " · sforzo %d!" % (int(b.mf_tot) - sic)
	for v in [tav, mondo]:
		if v:
			v.percorso = perc
			v.percorso_testo = testo
			if v is Tavolo2D:
				v.queue_redraw()

func _parti_rotta(sq: int) -> void:
	var f: String = m.st.attiva
	_rotta_coda = _rotte[sq].passi.duplicate()
	_rotta_f = f
	_mostra_rotta(-1)
	_avanza_rotta()

## Esegue il passo successivo della rotta se il motore chiede ancora un passo a quella biga e la mossa è
## ancora possibile; altrimenti la rotta si ferma e si torna a scegliere (curva, sbandata, attacco...).
func _avanza_rotta() -> void:
	if _rotta_coda.is_empty():
		return
	var q: Dictionary = m.st.richiesta
	if q.get("tipo", "") != "passo" or m.st.attiva != _rotta_f:
		_rotta_coda = []
		return
	var p: Dictionary = _rotta_coda.pop_front()
	for o in m.opzioni_passo(m.biga(_rotta_f)):
		if o.k == p.k and int(o.sq) == int(p.sq):
			_rispondi({"op": o})
			return
	_rotta_coda = []
	_richiesta_mostrata = "?"

## «Finisci la mossa col computer»: il resto dei passi di questa fase li decide il computer.
var _auto_fino := {}
func cfg_temporaneo_auto(f: String) -> void:
	_auto_fino[f] = m.st.turno
	cfg[f]["_auto"] = true
	var chi_prima: String = cfg[f].chi
	cfg[f].chi = "computer"
	cfg[f]["_prima"] = chi_prima

func _ripristina_auto() -> void:
	for f in cfg:
		if cfg[f].get("_auto", false) and (m.st.attiva != f):
			cfg[f].chi = cfg[f]._prima
			cfg[f].erase("_auto")

func _casella(sq: int) -> void:
	if sq < 0:
		_mostra_rotta(-1)
		return
	if m.st.richiesta.get("tipo", "") != "passo":
		return
	for o in _opz_correnti:
		if o.k != "attacco" and o.k != "freno" and int(o.sq) == sq:
			_mostra_rotta(-1)
			_rispondi({"op": o})
			return
	if _rotte.has(sq):
		var dito: bool = (tav != null and tav.tocco_dito) or (mondo != null and mondo.tocco_dito)
		if dito and _rotta_vista != sq:
			_mostra_rotta(sq)
			return
		_parti_rotta(sq)

# ============================================================== finestre

func _chiudi_finestra() -> void:
	if finestra:
		finestra.queue_free()
		finestra = null

func _finestra_base(titolo: String, f := "") -> VBoxContainer:
	_chiudi_finestra()
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.45)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice_ui.add_child(velo)
	finestra = velo
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.add_child(c)
	var p = Tema.pannello()
	if f != "":
		p.add_theme_stylebox_override("panel", Tema.box(Tema.PERGAMENA, Tema.colore(f), 6, 14))
	p.custom_minimum_size.x = 720
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t = Tema.etichetta(titolo, 34, Tema.PORPORA, Tema.titolo(), true, 640)
	v.add_child(t)
	return v

func _dialogo(titolo: String, testo: String, bottoni: Array) -> void:
	var v := _finestra_base(titolo)
	v.add_child(Tema.etichetta(testo, 24, Tema.INCHIOSTRO, null, true, 640))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for b in bottoni:
		var bt = Tema.pulsante(b[0], 26, 220)
		bt.pressed.connect(b[1])
		h.add_child(bt)

func _finestra_preparazione(f: String) -> void:
	var v := _finestra_base("%s: prepara la biga" % Dati.NOMI_FAZIONI[f], f)
	v.add_child(Tema.etichetta("Hai 4 punti di preparazione (3.6). Ogni categoria ne prende da 0 a 2; poi i dadi decidono ferite, cavalli e resistenza.", 22, Tema.INCHIOSTRO, null, true, 640))
	var pp := {"auriga": 1, "carro": 1, "velocita": 1, "resistenza": 1}
	var righe := [
		["auriga", "Auriga (modificatore)", ["0", "+1", "+2"]],
		["carro", "Carro", ["leggero", "normale", "pesante, con le falci"]],
		["velocita", "Velocità dei cavalli", ["lenti", "normali", "veloci"]],
		["resistenza", "Resistenza", ["bassa", "normale", "alta"]],
	]
	var lab_tot = Tema.etichetta("", 24, Tema.PORPORA)
	var conferma = Tema.pulsante("Conferma e tira i dadi", 26, 360)
	var aggiorna := func():
		var tot := 0
		for k in pp:
			tot += pp[k]
		lab_tot.text = "Punti usati: %d di 4" % tot
		conferma.disabled = tot != 4
	var gruppi := {}
	for r in righe:
		var h := HBoxContainer.new()
		v.add_child(h)
		h.add_child(Tema.etichetta(r[1], 23, Tema.INCHIOSTRO, null, false, 240))
		var bg := []
		for i in 3:
			var bt = Tema.pulsante("%s (%d)" % [r[2][i], i], 20, 130)
			bt.toggle_mode = true
			bt.button_pressed = pp[r[0]] == i
			h.add_child(bt)
			bg.append(bt)
		for i in 3:
			var k: String = r[0]
			bg[i].pressed.connect(func():
				pp[k] = i
				for j in 3:
					bg[j].button_pressed = j == i
				aggiorna.call())
	v.add_child(lab_tot)
	# costruzioni consigliate dall'articolo del General
	var h2 := HBoxContainer.new()
	v.add_child(h2)
	h2.add_child(Tema.etichetta("Modelli:", 20, Tema.INCHIOSTRO))
	for mo in [["Zoccoli lampo", {"auriga": 2, "carro": 0, "velocita": 2, "resistenza": 0}],
			["Lunga durata", {"auriga": 1, "carro": 0, "velocita": 1, "resistenza": 2}],
			["Tuttofare", {"auriga": 1, "carro": 1, "velocita": 1, "resistenza": 1}],
			["Piè di tuono", {"auriga": 2, "carro": 2, "velocita": 0, "resistenza": 0}]]:
		var bt = Tema.pulsante(mo[0], 18, 120)
		bt.pressed.connect(func():
			for k in mo[1]:
				pp[k] = mo[1][k]
			_finestra_preparazione_valori(pp, f))
		h2.add_child(bt)
	v.add_child(conferma)
	conferma.pressed.connect(func(): _rispondi({"f": f, "pp": pp}))
	aggiorna.call()

func _finestra_preparazione_valori(pp: Dictionary, f: String) -> void:
	_rispondi({"f": f, "pp": pp})

func _finestra_specifiche(f: String) -> void:
	var v := _finestra_base("%s: biga su misura (32 punti)" % Dati.NOMI_FAZIONI[f], f)
	var sp := ia.specifiche(f)
	var lab = Tema.etichetta("", 22, Tema.PORPORA, null, true, 640)
	var campi := VBoxContainer.new()
	v.add_child(campi)
	var aggiorna := func(): pass
	var riga := func(nome: String, valori: Array, chiave: String, idx := -1):
		var h := HBoxContainer.new()
		campi.add_child(h)
		h.add_child(Tema.etichetta(nome, 21, Tema.INCHIOSTRO, null, false, 230))
		var ob := OptionButton.new()
		ob.custom_minimum_size = Vector2(300, 42)
		for x in valori:
			ob.add_item(str(x[0]))
		var cur = sp[chiave] if idx < 0 else sp[chiave][idx]
		for i in valori.size():
			if str(valori[i][1]) == str(cur):
				ob.selected = i
		ob.item_selected.connect(func(k):
			if idx < 0:
				sp[chiave] = valori[k][1]
			else:
				sp[chiave][idx] = valori[k][1]
			lab.text = "Punti: %d di 32. %s" % [Motore.costo_dettagliato(sp), Motore.dettagliata_valida(sp)])
		h.add_child(ob)
	for i in 4:
		var vv := []
		for s in range(1, 9):
			vv.append(["%d (costa %d)" % [s, s - 1], s])
		riga.call("Cavallo %d" % (i + 1), vv, "cavalli", i)
	riga.call("Modificatore", [["0", 0], ["+1 (5)", 1], ["+2 (10)", 2], ["+3 (15)", 3]], "dm")
	riga.call("Ferite dell'auriga", [["2", 2], ["4 (1)", 4], ["6 (2)", 6], ["8 (3)", 8], ["10 (4)", 10], ["12 (5)", 12]], "ferite")
	riga.call("Frusta", [["nessuna", ""], ["normale (2)", "normale"], ["lunga (4)", "lunga"]], "frusta")
	for i in 2:
		riga.call("Ruota " + ("sinistra" if i == 0 else "destra"), [["2", 2], ["4 (1)", 4], ["6 (2)", 6], ["8 (3)", 8], ["10 (4)", 10]], "ruote", i)
	var rv := []
	for e in range(20, 85, 5):
		rv.append(["%d (%d)" % [e, (e - 20) / 5], e])
	riga.call("Resistenza", rv, "res")
	riga.call("Falci", [["nessuna", ""], ["a sinistra (4)", "sinistra"], ["a destra (4)", "destra"], ["entrambe (7)", "entrambe"], ["lunghe a sinistra (6)", "lunghe_sinistra"], ["lunghe a destra (6)", "lunghe_destra"], ["lunghe entrambe (11)", "lunghe_entrambe"]], "falci")
	var h := HBoxContainer.new()
	campi.add_child(h)
	for a in [["polvere", "Polvere (1)"], ["coltello", "Coltello (2)"], ["lancia", "Lancia (4)"]]:
		var cb := CheckBox.new()
		cb.text = a[1]
		cb.add_theme_font_size_override("font_size", 20)
		cb.toggled.connect(func(x):
			sp.armi[a[0]] = x
			lab.text = "Punti: %d di 32. %s" % [Motore.costo_dettagliato(sp), Motore.dettagliata_valida(sp)])
		h.add_child(cb)
	lab.text = "Punti: %d di 32." % Motore.costo_dettagliato(sp)
	v.add_child(lab)
	var ok = Tema.pulsante("Conferma", 26, 300)
	ok.pressed.connect(func():
		var err := Motore.dettagliata_valida(sp)
		if err != "":
			lab.text = err
			return
		_rispondi({"f": f, "dettagliata": sp}))
	v.add_child(ok)

func _finestra_velocita(f: String) -> void:
	var b := m.biga(f)
	var vm := maxi(0, m.vel_massima(b) - int(b.meno_prossimo))
	var v := _finestra_base("%s: velocità del turno %d" % [Dati.NOMI_FAZIONI[f], m.st.turno + 0], f)
	var info := "Massima %d (squadra %d, modificatore %+d). Resistenza %d." % [vm, m.vel_squadra(b), int(b.cdm), int(b.res)]
	if int(b.meno_prossimo) > 0:
		info += " Questo turno la squadra rende %d in meno." % int(b.meno_prossimo)
	if int(b.extra_prossimo) > 0:
		info += " I cavalli imbizzarriti aggiungono %d passi." % int(b.extra_prossimo)
	var dc := m.P.alla_curva(b.sq)
	if dc > 0:
		info += "\nProssima curva fra %d caselle: sicura %d in questa corsia (%d)." % [dc, Dati.SICURE[m.P.corsia(b.sq) - 1], m.P.corsia(b.sq)]
	else:
		info += "\nSei in curva: velocità sicura %d." % m._sicura(b.sq)
	if m.st.turno == 1:
		info += "\nPartenza da ferma: dal totale si toglie un dado."
	v.add_child(Tema.etichetta(info, 22, Tema.INCHIOSTRO, null, true, 640))
	var val := [vm]
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var meno = Tema.pulsante("−", 40, 80)
	var num = Tema.etichetta(str(val[0]), 64, Tema.PORPORA, Tema.titolo(), false, 140)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var piu = Tema.pulsante("+", 40, 80)
	h.add_child(meno)
	h.add_child(num)
	h.add_child(piu)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = vm
	sl.value = val[0]
	sl.custom_minimum_size = Vector2(600, 40)
	v.add_child(sl)
	# il consiglio cambia con il numero: dice se con quella velocità si entra in curva e che cosa si rischia
	var cons := Tema.etichetta("", 21, Tema.INCHIOSTRO, Tema.lungo(), true, 640)
	cons.custom_minimum_size.y = 64
	v.add_child(cons)
	var agg := func():
		num.text = str(val[0])
		sl.set_value_no_signal(val[0])
		var c := consiglio_velocita(b, int(val[0]))
		cons.text = c[0]
		cons.add_theme_color_override("font_color", [Color(0.13, 0.4, 0.15), Color(0.62, 0.38, 0.05), Color(0.7, 0.1, 0.08)][c[1]])
	meno.pressed.connect(func(): val[0] = maxi(0, val[0] - 1); agg.call())
	piu.pressed.connect(func(): val[0] = mini(vm, val[0] + 1); agg.call())
	sl.value_changed.connect(func(x): val[0] = int(x); agg.call())
	agg.call()
	var frusta := [false]
	if opzioni.get("sforzo_scritto", false) and m._puo_sforzare(b):
		var cb := CheckBox.new()
		cb.text = "S: in questo turno frusterò i cavalli"
		cb.add_theme_font_size_override("font_size", 22)
		cb.toggled.connect(func(x): frusta[0] = x)
		v.add_child(cb)
	var ok = Tema.pulsante("Scrivi la velocità", 28, 340)
	ok.pressed.connect(func(): _rispondi({"f": f, "v": val[0], "s": frusta[0]}))
	v.add_child(ok)

## Che cosa succede in curva con questa velocità: [testo, livello 0 tranquillo / 1 attenzione / 2 pericolo].
func consiglio_velocita(b: Dictionary, v: int) -> Array:
	var P := m.P
	var dc := P.alla_curva(b.sq)
	var L := P.corsia(b.sq)
	var sic: int = m._sicura(b.sq) if dc == 0 else Dati.SICURE[L - 1]
	var t := ""
	var portata := float(v)
	if m.st.turno == 1:
		portata = v - 3.5
		t = "Partenza: in media fai %d caselle. " % int(round(portata))
	if dc > 0 and portata < dc:
		return [t + "Ti fermi prima della curva (fra %d caselle): nessun rischio. Nella corsia %d la curva è sicura fino a %d." % [dc, L, sic], 0]
	var dentro := "Sei in curva" if dc == 0 else "Con %d entri in curva" % v
	if v <= sic:
		return [t + "%s nella corsia %d, sicura %d: nessuno sforzo. Spostandoti verso la spina la sicura scende." % [dentro, L, sic], 0]
	var punti := v - sic
	var p := _prob_sforzo(punti, int(b.cdm))
	var liv := 2 if p.y >= 0.05 or punti >= 6 else 1
	return [t + "%s a %d con sicura %d: sforzo %d, paghi %d di resistenza e tiri sulla tabella: guai nel %d%% dei casi, ribaltamento nel %d%%." % [dentro, v, sic, punti, punti, int(round(p.x * 100)), int(round(p.y * 100))], liv]

var _cache_prob := {}
func _prob_sforzo(punti: int, cdm: int) -> Vector2:
	var k := punti * 100 + cdm
	if _cache_prob.has(k):
		return _cache_prob[k]
	var guai := 0
	var fp := 0
	for a in range(1, 7):
		for b2 in range(1, 7):
			for c in range(1, 7):
				var r := Dati.sforzo_curva(a + b2 + c - cdm, punti)
				if r != "-":
					guai += 1
				if r == "FP":
					fp += 1
	var out := Vector2(guai / 216.0, fp / 216.0)
	_cache_prob[k] = out
	return out

func _finestra_difesa(f: String, q: Dictionary) -> void:
	var a: String = q.get("attaccante", "")
	var nomi := {"frusta_cavalli": "frusta i tuoi cavalli", "frusta_auriga": "frusta il tuo auriga", "sperona_cavalli": "sperona i tuoi cavalli",
		"sperona_carro": "sperona il tuo carro"}
	var v := _finestra_base("Attacco! %s %s" % [Dati.NOMI_FAZIONI.get(a, a), nomi.get(q.attacco, "ti attacca")], f)
	v.add_child(Tema.etichetta("%s, che cosa fai? Per frenare o scartare tirate due dadi più il modificatore: se fai almeno quanto l'attaccante ti salvi." % Dati.NOMI_FAZIONI[f], 22, Tema.INCHIOSTRO, null, true, 640))
	var testi := {"tieni": "Tieni la linea e subisci", "frena": "Frena: indietro di una casella, -2 resistenza", "scarta": "Scarta di lato: costa passi al prossimo movimento"}
	for o in q.get("opzioni", ["tieni"]):
		var bt = Tema.pulsante(testi[o], 24, 600)
		bt.pressed.connect(func(): _rispondi({"r": o}))
		v.add_child(bt)

# ============================================================== fine corsa e replay continuo

func _fine_corsa() -> void:
	_richiesta_mostrata = "fine"
	_salva()
	_pubblica()
	var t := ""
	var pos := 1
	for f in m.st.classifica:
		t += "%d. %s%s\n" % [pos, Dati.NOMI_FAZIONI[f], (" (" + m.biga(f).nome + ")") if m.biga(f).nome != "" else ""]
		pos += 1
	if t == "":
		t = "Nessuna biga è arrivata."
	var bot := [["Rivedi la corsa", func(): _replay()], ["Menu", func(): rete.chiudi(); _menu()]]
	if campagna_attiva():
		bot = [["Rivedi la corsa", func(): _replay()], ["Continua la stagione", func(): _dopo_corsa_campagna()]]
	_dialogo("Fine della corsa", t, bot)

func _replay() -> void:
	_chiudi_finestra()
	replay = true
	var r = Riproduttore.new()
	r.prepara(m)
	anim = r
	if tav:
		tav.anim = anim
	if mondo:
		mondo.anim = anim
	_comandi_vuoti()
	comandi.add_child(Tema.etichetta("Replay di tutta la corsa: le bighe corrono insieme, senza pause tra un turno e l'altro.", 22, Tema.INCHIOSTRO, null, true))
	var h := HBoxContainer.new()
	comandi.add_child(h)
	for x in [["Più lento", 0.6], ["Normale", 1.0], ["Più veloce", 2.0]]:
		var b = Tema.pulsante(x[0], 20, 120)
		b.pressed.connect(func(): r.ritmo = x[1])
		h.add_child(b)
	var fine = Tema.pulsante("Fine del replay", 22, 300)
	fine.pressed.connect(func():
		replay = false
		anim = Animatore.new()
		anim.collega(m)
		if tav: tav.anim = anim
		if mondo: mondo.anim = anim
		_richiesta_mostrata = ""
		_fine_corsa())
	comandi.add_child(fine)

# ============================================================== salvataggi

func _salva() -> void:
	if m == null or modo == "ospite":
		return
	var d := {"st": m.st, "cfg": cfg, "opzioni": opzioni, "modo": modo, "codice": rete.codice, "campagna": _campagna_dati()}
	var j := JSON.stringify(d)
	rete.salva("cm_corsa", j)
	if modo in ["tv", "online"]:
		rete.salva_stanza(j)
	rete.salva_remoto(j)

func _riprendi() -> void:
	var j = rete.carica("cm_corsa")
	if j == "":
		_messaggio_menu("Nessuna corsa salvata su questo dispositivo.")
		rete.chiedi_remoto()
		return
	_carica_salvataggio(j)

func _carica_salvataggio(j: String) -> void:
	var d = JSON.parse_string(j)
	if not d is Dictionary or not d.has("st"):
		_messaggio_menu("Il salvataggio non si legge.")
		return
	_normalizza(d.st)
	m = Motore.new(d.st)
	cfg = d.cfg
	opzioni = d.opzioni
	modo = d.get("modo", "locale")
	_campagna_carica(d.get("campagna", {}))
	if modo in ["tv", "online"]:
		rete.avvia(d.get("codice", ""))
		for f in cfg:
			if cfg[f].chi in ["telefono", "online"]:
				cfg[f].uid = cfg[f].get("uid", "")
	_avvia_corsa()

## Il JSON trasforma gli interi in float: li riporto a interi dove serve.
func _normalizza(st: Dictionary) -> void:
	for k in ["turno", "ordine_i", "rng"]:
		st[k] = int(st[k])
	for b in st.bighe:
		for k in ["sq", "dm", "cdm", "ferite", "ferite_max", "carro", "res", "res_max", "scritta", "mf", "mf_tot", "mf_usati", "app_sq", "giocatore"]:
			if b.has(k):
				b[k] = int(b[k])

func _messaggio_menu(t: String) -> void:
	var l = Tema.etichetta(t, 26, Tema.ORO, null, true, 600)
	l.position = Vector2(40, 40)
	radice_ui.add_child(l)
	get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(l): l.queue_free())

# ============================================================== rete: telefoni e ospiti

func _evento_rete(e: Dictionary) -> void:
	match e.e:
		"stanza":
			_aggiorna_stanza()
			_pubblica(true)
		"entra":
			_entra_posto(str(e.uid), str(e.get("nome", "")))
		"azione":
			_azione_remota(str(e.uid), str(e.get("k", "")), e.get("p", "{}"))
		"stato":
			if modo == "ospite":
				_stato_ospite(str(e.j))
		"dentro":
			_scrivi("Sei entrato nella stanza %s." % rete.codice)
		"salvataggio":
			if str(e.get("j", "")) != "":
				_carica_salvataggio(str(e.j))
			else:
				_messaggio_menu("Nessuna corsa salvata.")
		"errore":
			_messaggio_menu("Rete: " + str(e.get("msg", "")))

func _entra_posto(uid: String, nome: String) -> void:
	for f in cfg:
		if cfg[f].uid == uid:
			if nome != "":
				cfg[f].nome = nome
				if m:
					m.biga(f).nome = nome
			_aggiorna_stanza()
			_pubblica(true)
			return
	var tipo := "telefono" if modo == "tv" else "online"
	for f in Dati.FAZIONI:
		if cfg.has(f) and cfg[f].chi == tipo and cfg[f].uid == "":
			cfg[f].uid = uid
			if nome != "":
				cfg[f].nome = nome
				if m and not m.biga(f).is_empty():
					m.biga(f).nome = nome
			_aggiorna_stanza()
			_pubblica(true)
			return

func _azione_remota(uid: String, k: String, p) -> void:
	if modo == "ospite" or m == null:
		return
	var d = JSON.parse_string(str(p)) if p is String else p
	if not d is Dictionary:
		return
	var f: String = d.get("f", "")
	if not cfg.has(f) or cfg[f].uid != uid:
		return
	if not m.in_attesa().has(f):
		return
	var r: Dictionary = d.get("r", {})
	# una rotta scelta dal telefono: si percorre passo per passo come quella toccata sul tavolo
	if r.has("rotta") and m.st.richiesta.get("tipo", "") == "passo" and m.st.attiva == f:
		var b0 := m.biga(f)
		var lista := Rotte.per_corsia(m, b0, Rotte.calcola(m, b0))
		var kr := int(r.rotta)
		if kr >= 0 and kr < lista.size():
			_rotta_coda = lista[kr].passi.duplicate()
			_rotta_f = f
			_avanza_rotta()
		return
	# l'opzione di passo arriva dal telefono come indice nella lista
	if r.has("i") and m.st.richiesta.get("tipo", "") == "passo":
		var opz := m.opzioni_passo(m.biga(f))
		var i := int(r.i)
		if i < 0 or i >= opz.size():
			return
		r = {"op": opz[i]}
	if r.has("v"):
		r.v = int(r.v)
	r.f = f
	m.rispondi(r)
	_dopo_risposta()

## Stato per telefoni e ospiti: tutta la corsa più, per chi deve decidere, le scelte già pronte.
func _pubblica(subito := false) -> void:
	if modo not in ["tv", "online"] or rete.codice == "" or m == null:
		return
	_ver += 1
	var st := m.st.duplicate(false)
	st.erase("replay")
	st.cronaca = m.st.cronaca.slice(maxi(0, m.st.cronaca.size() - 30))
	st.eventi = []
	var scelte := {}
	var q: Dictionary = m.st.richiesta
	for f in m.in_attesa():
		if cfg.get(f, {}).get("chi", "") in ["telefono", "online"]:
			var b := m.biga(f)
			var s := {"tipo": q.get("tipo", ""), "vmax": m.vel_massima(b), "res": int(b.res), "scritta": int(b.scritta)}
			if q.tipo == "passo":
				var opz := m.opzioni_passo(b)
				var l := []
				for o in opz:
					l.append({"t": _testo_opzione(o), "k": o.k, "a": o.get("tipo", ""), "b": o.get("bersaglio", "")})
				s.opz = l
				s.passi = int(b.mf) - int(b.mf_usati)
				s.tot = int(b.mf)
				var rr := []
				for x in Rotte.per_corsia(m, b, Rotte.calcola(m, b)):
					rr.append(x.t)
				s.rotte = rr
			elif q.tipo == "difesa":
				s.opzioni = q.get("opzioni", ["tieni"])
				s.attaccante = q.get("attaccante", "")
				s.attacco = q.get("attacco", "")
			elif q.tipo == "velocita":
				s.alla_curva = m.P.alla_curva(b.sq)
				s.sicura = Dati.SICURE[m.P.corsia(b.sq) - 1]
				s.sforzo_s = opzioni.get("sforzo_scritto", false) and m._puo_sforzare(b)
			scelte[f] = s
	var d := {"v": _ver, "st": st, "cfg": cfg, "opzioni": opzioni, "scelte": scelte, "ev": _eventi_pub, "modo": modo}
	_eventi_pub = []
	rete.stato(d)

func _chiedi_codice() -> void:
	modo = "ospite"
	_pulisci()
	_sfondo()
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice_ui.add_child(c)
	var p = Tema.pannello()
	c.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Tema.etichetta("ENTRA IN UNA CORSA", 40, Tema.PORPORA, Tema.titolo()))
	var cod := LineEdit.new()
	cod.placeholder_text = "Codice di 4 lettere"
	cod.max_length = 4
	cod.custom_minimum_size = Vector2(300, 56)
	v.add_child(cod)
	var nome := LineEdit.new()
	nome.placeholder_text = "Il tuo nome"
	nome.max_length = 16
	nome.custom_minimum_size = Vector2(300, 56)
	v.add_child(nome)
	var ok = Tema.pulsante("Entra", 28, 300)
	ok.pressed.connect(func(): _entra_online(cod.text.strip_edges().to_upper(), nome.text.strip_edges()))
	v.add_child(ok)
	var ind = Tema.pulsante("Indietro", 22, 200)
	ind.pressed.connect(_menu)
	v.add_child(ind)

func _entra_online(codice: String, nome := "") -> void:
	modo = "ospite"
	rete.entra(codice, nome if nome != "" else "Auriga")
	_pulisci()
	_sfondo()
	var l = Tema.etichetta("Entro nella stanza %s... aspetta che chi la ospita dia il via." % codice, 30, Tema.ORO, null, true, 700)
	l.position = Vector2(60, 60)
	radice_ui.add_child(l)

func _stato_ospite(j: String) -> void:
	var d = JSON.parse_string(j)
	if not d is Dictionary or not d.has("st"):
		return
	cfg = d.cfg
	opzioni = d.opzioni
	_normalizza(d.st)
	var nuovo := m == null
	if nuovo:
		m = Motore.new(d.st)
		ia = IA.new(m)
		anim.collega(m)
		_schermo_corsa()
	else:
		m.st = d.st
	for e in d.get("ev", []):
		m.st.eventi.append(e)
	_richiesta_mostrata = ""

# ============================================================== tutorial, regolamento, campagna

func _avvia_tutorial() -> void:
	modo = "locale"
	cfg = {}
	for i in 8:
		var f: String = Dati.FAZIONI[i]
		cfg[f] = {"chi": "schermo" if i == 0 else ("computer" if i < 3 else "no"), "uid": "", "nome": NOMI_AURIGHI[i]}
	opzioni = {"livello": "base", "squadre_alleate": true}
	var bighe := [{"f": "russata", "nome": "Tu", "giocatore": 0, "scheda": {"dm": 1, "ferite_max": 7, "carro": 0, "cavalli": [7, 5, 4, 5], "res": 52}},
		{"f": "albata", "nome": "Diocle", "giocatore": 101, "scheda": {"dm": 1, "ferite_max": 7, "carro": 1, "cavalli": [6, 4, 4, 5], "res": 49}},
		{"f": "prasina", "nome": "Crescente", "giocatore": 102, "scheda": {"dm": 0, "ferite_max": 6, "carro": 2, "cavalli": [6, 4, 3, 5], "res": 46}}]
	m = Motore.nuova(opzioni, bighe, 777)
	tutorial = Tutorial.new()
	tutorial.main = self
	add_child(tutorial)
	_avvia_corsa()
	tutorial.inizia()

func _regolamento(sopra := false) -> void:
	var r = Regolamento.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(r)

func _campagna() -> void:
	var c = Campagna.new()
	c.main = self
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pulisci()
	radice_ui.add_child(c)
	c.apri()

var campagna: Campagna = null
func campagna_attiva() -> bool:
	return campagna != null and is_instance_valid(campagna) and campagna.in_corsa

func _campagna_dati() -> Dictionary:
	return campagna.dati if campagna_attiva() else {}

func _campagna_carica(d: Dictionary) -> void:
	if d.is_empty():
		return
	campagna = Campagna.new()
	campagna.main = self
	campagna.dati = d
	campagna.in_corsa = true

func _dopo_corsa_campagna() -> void:
	_chiudi_finestra()
	var c = campagna
	_pulisci()
	radice_ui.add_child(c)
	c.dopo_corsa(m)

## La campagna avvia una corsa con le bighe scelte.
func corsa_campagna(c: Campagna, bighe: Array, chi: Dictionary) -> void:
	campagna = c
	if c.get_parent():
		c.get_parent().remove_child(c)
	modo = "locale"
	cfg = {}
	for f in Dati.FAZIONI:
		cfg[f] = {"chi": chi.get(f, "no"), "uid": "", "nome": ""}
	for b in bighe:
		cfg[b.f].nome = b.nome
	opzioni = {"livello": "avanzato", "squadre_alleate": true}
	m = Motore.nuova(opzioni, bighe, int(Time.get_unix_time_from_system()) ^ randi())
	_avvia_corsa()

func torna_menu() -> void:
	_menu()

# ============================================================== dadi

class DadiVista extends Control:
	var valori := []
	var motivo := ""
	var col := Color.WHITE
	var t := 0.0

	func mostra(v: Array, mo: String, c: Color) -> void:
		valori = v.duplicate()
		motivo = mo
		col = c
		t = 0.0
		queue_redraw()

	func _process(d: float) -> void:
		if t < 0.6:
			t += d
			queue_redraw()

	func _draw() -> void:
		if valori.is_empty():
			return
		var lato := 52.0
		var x := 10.0
		for i in valori.size():
			var v: int = int(valori[i])
			var j := Vector2(randf_range(-3, 3), randf_range(-3, 3)) if t < 0.45 else Vector2.ZERO
			var r := Rect2(Vector2(x, 14) + j, Vector2(lato, lato))
			draw_style_box(Tema.box(Tema.MARMO, col.darkened(0.2), 3, 8), r)
			var c := r.get_center()
			var o := lato * 0.27
			var punti := {1: [Vector2.ZERO], 2: [Vector2(-o, -o), Vector2(o, o)], 3: [Vector2(-o, -o), Vector2.ZERO, Vector2(o, o)],
				4: [Vector2(-o, -o), Vector2(o, -o), Vector2(-o, o), Vector2(o, o)],
				5: [Vector2(-o, -o), Vector2(o, -o), Vector2.ZERO, Vector2(-o, o), Vector2(o, o)],
				6: [Vector2(-o, -o), Vector2(o, -o), Vector2(-o, 0), Vector2(o, 0), Vector2(-o, o), Vector2(o, o)]}
			for p in punti.get(v, []):
				draw_circle(c + p, 5.0, Tema.INCHIOSTRO)
			x += lato + 10
			if x > size.x - lato:
				break
		draw_string(Tema.testo(), Vector2(10, 100), motivo, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 20, Tema.INCHIOSTRO)
