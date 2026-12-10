class_name Campagna
extends Control
## La stagione di dieci corse (regole 20-26): scuderie di cinque bighe, sesterzi, acquisti, ferite e
## guarigioni, esperienza, colpi bassi, sorveglianza e scommesse a quota. Le fazioni che non sono di un
## giocatore le guida il computer. Tutto sta in una pagina per volta, senza barre di scorrimento.

var main
var dati := {}
var in_corsa := false
var rng := RandomNumberGenerator.new()

var fazione := ""         # fazione del giocatore che si sta preparando
var scheda := "scuderia"  # scuderia | colpi | scommesse
var corpo: Control
var avviso: Label

const CORSE := 10
const NOMI := ["Scorpo", "Diocle", "Crescente", "Ilaro", "Calamo", "Polinice", "Epafrodito", "Muscloso", "Eutico", "Fusco",
	"Avilio", "Tallo", "Gutta", "Lacerta", "Datto", "Pompeiano", "Marcello", "Fortunato", "Ilarione", "Flavio",
	"Celere", "Vittore", "Aquilo", "Brizio", "Cosmo", "Liberale", "Pirro", "Sabino", "Tauro", "Urbico",
	"Antioco", "Felice", "Gemino", "Ermete", "Leone", "Nicea", "Orione", "Primo", "Quinto", "Rufo"]

func _ready() -> void:
	rng.randomize()

# ================================================================== apertura

func apri() -> void:
	var j: String = main.rete.carica("cm_stagione")
	_sfondo()
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := Tema.pannello()
	p.custom_minimum_size.x = 980
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Tema.etichetta("Stagione di dieci corse", 44, Tema.PORPORA, Tema.titolo(), false, 900))
	v.add_child(Tema.etichetta("Ogni fazione ha 10.000 sesterzi e cinque bighe. Si compra, si cura, si scommette e si corre con le regole avanzate. Alla fine vince chi ha più sesterzi, non chi vince più corse.", 24, Tema.INCHIOSTRO, Tema.lungo(), true, 900))
	if j != "":
		var d = JSON.parse_string(j)
		if d is Dictionary and d.get("corsa", 0) > 0 and d.get("fase", "") != "finita":
			var b := Tema.pulsante("Continua la stagione salvata (corsa %d di %d)" % [int(d.corsa), CORSE], 26, 900)
			b.pressed.connect(func(): dati = d; _normalizza(); _pagina())
			v.add_child(b)
	v.add_child(Tema.etichetta("Chi guida ogni fazione nella nuova stagione:", 26, Tema.PORPORA, Tema.titolo(), false, 900))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	var chi := {}
	for i in 8:
		var f: String = Dati.FAZIONI[i]
		chi[f] = "schermo" if i == 0 else "computer"
		var h := HBoxContainer.new()
		var col := ColorRect.new()
		col.color = Tema.colore(f)
		col.custom_minimum_size = Vector2(26, 26)
		h.add_child(col)
		var o := OptionButton.new()
		o.add_item("%s: tu" % Dati.NOMI_FAZIONI[f])
		o.add_item("%s: computer" % Dati.NOMI_FAZIONI[f])
		o.selected = 0 if i == 0 else 1
		o.custom_minimum_size.x = 196
		o.add_theme_font_size_override("font_size", 19)
		o.item_selected.connect(func(k): chi[f] = ["schermo", "computer"][k])
		h.add_child(o)
		g.add_child(h)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	v.add_child(hb)
	var nuova := Tema.pulsante("Nuova stagione", 28, 360)
	nuova.pressed.connect(func(): _nuova(chi))
	hb.add_child(nuova)
	var menu := Tema.pulsante("Menu", 28, 200)
	menu.pressed.connect(func(): main.torna_menu())
	hb.add_child(menu)

func _sfondo() -> void:
	for c in get_children():
		c.queue_free()
	var f := ColorRect.new()
	f.color = Tema.NOTTE
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)

func _nuova(chi: Dictionary) -> void:
	var umani := chi.values().count("schermo")
	if umani == 0:
		chi["russata"] = "schermo"
	dati = {"corsa": 1, "fase": "prepara", "fazioni": {}, "storia": [], "nomi_usati": 0}
	for f in Dati.FAZIONI:
		var fz := {"chi": chi[f], "soldi": 10000, "bighe": [], "vittorie": 0, "piano": {}}
		for i in 5:
			fz.bighe.append(_biga_nuova(f, i))
		dati.fazioni[f] = fz
	_salva()
	_pagina()

func _normalizza() -> void:
	for f in dati.fazioni:
		var fz: Dictionary = dati.fazioni[f]
		if not fz.has("piano"):
			fz.piano = {}

func _salva() -> void:
	main.rete.salva("cm_stagione", JSON.stringify(dati))

func d6() -> int:
	return rng.randi_range(1, 6)

func _nome() -> String:
	var i: int = int(dati.get("nomi_usati", 0))
	dati.nomi_usati = i + 1
	return NOMI[i % NOMI.size()] + ("" if i < NOMI.size() else " " + str(i / NOMI.size() + 1))

## Una biga preparata come nel gioco base: 4 punti divisi a caso (20.1).
func _biga_nuova(_f: String, _i: int) -> Dictionary:
	var pp := {"auriga": 0, "carro": 0, "velocita": 0, "resistenza": 0}
	var k := ["auriga", "carro", "velocita", "resistenza"]
	var n := 0
	while n < 4:
		var x: String = k[rng.randi_range(0, 3)]
		if pp[x] < 2:
			pp[x] += 1
			n += 1
	var dm: int = pp.auriga
	var vel: String = Dati.VELOCITA_SQUADRA[pp.velocita][d6() - 1]
	var cav := []
	for ch in vel:
		cav.append({"v": int(ch), "orig": int(ch), "persi": 0, "morto": false})
	return {
		"auriga": _nome(), "dm": dm, "ferite_max": mini(10, Dati.FERITE_AURIGA[mini(8, d6() + dm)]), "ferite": 0,
		"auriga_morto": false, "esp_a": 0, "esp_s": 0, "carro": pp.carro, "carro_perso": false,
		"cavalli": cav, "res": Dati.RESISTENZA[pp.resistenza][d6() - 1], "corse": 0, "vittorie": 0,
	}

# ================================================================== stato delle bighe

func _cavalli_vivi(b: Dictionary) -> int:
	return b.cavalli.filter(func(c): return not c.morto).size()

func _pronta(b: Dictionary) -> bool:
	return not b.auriga_morto and not b.carro_perso and _cavalli_vivi(b) == 4

func _ferite_da_curare(b: Dictionary) -> int:
	var n: int = int(b.ferite)
	for c in b.cavalli:
		if not c.morto:
			n += int(c.persi)
	return n

func _velocita(b: Dictionary) -> int:
	var t := 0
	for c in b.cavalli:
		if not c.morto:
			t += maxi(0, int(c.v) - int(c.persi))
	return t

## La biga che il computer (o il suggerimento) schiererebbe: pronta e con meno ferite (22.4).
func _migliore(fz: Dictionary) -> int:
	var best := -1
	var bv := -9999.0
	for i in fz.bighe.size():
		var b: Dictionary = fz.bighe[i]
		if not _pronta(b):
			continue
		var v = _velocita(b) * 2.0 + int(b.dm) * 4 + int(b.res) * 0.15 - _ferite_da_curare(b) * 3.0 + [0, 1, 2][int(b.carro)]
		if v > bv:
			bv = v
			best = i
	return best

func _piano(f: String) -> Dictionary:
	var fz: Dictionary = dati.fazioni[f]
	if fz.piano.is_empty():
		fz.piano = {"biga": _migliore(fz), "scommesse": {f: 500}, "bersaglio": "", "corruzione": 0, "scopo": "rallenta",
			"droga": 0, "sabotaggio": 0, "guardie": {"corruzione": 0, "droga": 0, "sabotaggio": 0}}
	return fz.piano

func _spesa_piano(p: Dictionary) -> int:
	var t: int = int(p.corruzione) + int(p.droga) + int(p.sabotaggio)
	for k in p.guardie:
		t += int(p.guardie[k])
	for k in p.scommesse:
		t += int(p.scommesse[k])
	return t

# ================================================================== pagina della preparazione

func _umani() -> Array:
	return Dati.FAZIONI.filter(func(f): return dati.fazioni[f].chi == "schermo")

func _pagina() -> void:
	_sfondo()
	if dati.fase == "finita":
		_pagina_finale()
		return
	if fazione == "" or not _umani().has(fazione):
		fazione = _umani()[0]
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 14)
	add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	m.add_child(h)
	# --- colonna sinistra: classifica dei sesterzi
	var sx := Tema.pannello(Tema.MARMO)
	sx.custom_minimum_size.x = 380
	h.add_child(sx)
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 6)
	sx.add_child(vs)
	vs.add_child(Tema.etichetta("Corsa %d di %d" % [int(dati.corsa), CORSE], 34, Tema.PORPORA, Tema.titolo(), false, 340))
	vs.add_child(Tema.etichetta("Sesterzi delle fazioni", 22, Tema.INCHIOSTRO, Tema.titolo(), false, 340))
	var ord: Array = Dati.FAZIONI.duplicate()
	ord.sort_custom(func(a, b): return int(dati.fazioni[a].soldi) > int(dati.fazioni[b].soldi))
	for f in ord:
		var fz: Dictionary = dati.fazioni[f]
		var bt := Button.new()
		bt.text = "%s%s   %s s   %d vitt." % [Dati.NOMI_FAZIONI[f], " (tu)" if fz.chi == "schermo" else "", _mig(int(fz.soldi)), int(fz.vittorie)]
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.custom_minimum_size = Vector2(340, 44)
		bt.add_theme_font_size_override("font_size", 19)
		bt.add_theme_stylebox_override("normal", Tema.box(Tema.colore(f), Tema.ORO if f == fazione else Tema.BRONZO, 4 if f == fazione else 2, 8))
		bt.add_theme_stylebox_override("hover", Tema.box(Tema.colore(f).lightened(0.1), Tema.ORO, 3, 8))
		bt.add_theme_stylebox_override("pressed", Tema.box(Tema.colore(f), Tema.ORO, 4, 8))
		bt.add_theme_color_override("font_color", Tema.su_colore(f))
		bt.add_theme_color_override("font_hover_color", Tema.su_colore(f))
		if fz.chi == "schermo":
			bt.pressed.connect(func(): fazione = f; _pagina())
		vs.add_child(bt)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vs.add_child(sp)
	if dati.storia.size() > 0:
		var u: Dictionary = dati.storia[-1]
		vs.add_child(Tema.etichetta("Ultima corsa: vince %s" % Dati.NOMI_FAZIONI.get(u.get("vincitore", ""), "nessuno"), 20, Tema.INCHIOSTRO, null, true, 340))
	var menu := Tema.pulsante("Salva e torna al menu", 20, 340)
	menu.pressed.connect(func(): _salva(); main.torna_menu())
	vs.add_child(menu)
	# --- parte destra
	var dx := Tema.pannello(Tema.PERGAMENA, Tema.colore(fazione))
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dx)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	dx.add_child(v)
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	v.add_child(testa)
	var p := _piano(fazione)
	var fz2: Dictionary = dati.fazioni[fazione]
	var tit := Tema.etichetta("%s · %s sesterzi (impegnati %s)" % [Dati.NOMI_FAZIONI[fazione], _mig(int(fz2.soldi)), _mig(_spesa_piano(p))], 28, Tema.PORPORA, Tema.titolo(), false, 400)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(tit)
	for t in [["scuderia", "Scuderia"], ["colpi", "Colpi bassi e guardie"], ["scommesse", "Scommesse"]]:
		var b := Tema.pulsante(t[1], 19, 120)
		if t[0] == scheda:
			b.add_theme_stylebox_override("normal", Tema.box(Tema.PORPORA, Tema.ORO, 4, 10))
		var k: String = t[0]
		b.pressed.connect(func(): scheda = k; _pagina())
		testa.add_child(b)
	corpo = VBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 10)
	v.add_child(corpo)
	match scheda:
		"scuderia": _scheda_scuderia(fazione)
		"colpi": _scheda_colpi(fazione)
		"scommesse": _scheda_scommesse(fazione)
	var piede := HBoxContainer.new()
	piede.add_theme_constant_override("separation", 12)
	v.add_child(piede)
	avviso = Tema.etichetta("", 21, Tema.TERRACOTTA, null, true, 500)
	avviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piede.add_child(avviso)
	var via := Tema.pulsante("Al Circo!", 30, 280)
	via.pressed.connect(_al_circo)
	piede.add_child(via)
	_controlla()

func _mig(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func _controlla() -> String:
	var err := ""
	for f in _umani():
		var p := _piano(f)
		var fz: Dictionary = dati.fazioni[f]
		if _spesa_piano(p) > int(fz.soldi):
			err = "%s: hai impegnato più sesterzi di quanti ne hai." % Dati.NOMI_FAZIONI[f]
			break
		if int(p.biga) >= 0:
			var mia := int(p.scommesse.get(f, 0))
			var altre := 0
			for k in p.scommesse:
				if k != f:
					altre += int(p.scommesse[k])
			if mia < 100:
				err = "%s: devi scommettere almeno 100 sesterzi sulla tua fazione (26.1)." % Dati.NOMI_FAZIONI[f]
				break
			if altre > mia:
				err = "%s: sulle altre fazioni puoi puntare al massimo quanto sulla tua." % Dati.NOMI_FAZIONI[f]
				break
	if avviso:
		avviso.text = err
	return err

# ------------------------------------------------------------------ scuderia

func _scheda_scuderia(f: String) -> void:
	var fz: Dictionary = dati.fazioni[f]
	var p := _piano(f)
	corpo.add_child(Tema.etichetta("Scegli la biga da schierare. Dopo ogni corsa aurighi e cavalli guariscono di un punto; con l'esperienza migliorano. I componenti di una biga non si scambiano con le altre.", 20, Tema.INCHIOSTRO, Tema.lungo(), true, 900))
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 10)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(g)
	for i in fz.bighe.size():
		g.add_child(_carta_biga(f, i, int(p.biga) == i))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	corpo.add_child(h)
	var salta := Tema.pulsante("Salta questa corsa" if int(p.biga) >= 0 else "Questa corsa non partecipi", 20, 320)
	salta.pressed.connect(func(): p.biga = -1; p.scommesse = {}; _pagina())
	h.add_child(salta)

func _riga(v: VBoxContainer, a: String, b: String, col := Tema.INCHIOSTRO) -> void:
	var h := HBoxContainer.new()
	var l1 := Tema.etichetta(a, 18, Tema.BRONZO, null, false, 112)
	h.add_child(l1)
	var l2 := Tema.etichetta(b, 18, col, null, false, 100)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l2)
	v.add_child(h)

func _carta_biga(f: String, i: int, scelta: bool) -> Control:
	var fz: Dictionary = dati.fazioni[f]
	var b: Dictionary = fz.bighe[i]
	var p := _piano(f)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Tema.box(Tema.MARMO if not scelta else Tema.PERGAMENA.lightened(0.15), Tema.ORO if scelta else Tema.BRONZO, 5 if scelta else 2, 10))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.custom_minimum_size.x = 220
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	pc.add_child(v)
	v.add_child(Tema.etichetta("Biga %s" % ["I", "II", "III", "IV", "V"][i], 22, Tema.PORPORA, Tema.titolo(), false, 190))
	if b.auriga_morto:
		_riga(v, "Auriga", "morto", Tema.TERRACOTTA)
	else:
		_riga(v, "Auriga", "%s, %+d" % [b.auriga, int(b.dm)])
		_riga(v, "Ferite", "%d su %d%s" % [int(b.ferite_max) - int(b.ferite), int(b.ferite_max), " (ferito)" if int(b.ferite) > 0 else ""], Tema.TERRACOTTA if int(b.ferite) > 0 else Tema.INCHIOSTRO)
	var cv := []
	for c in b.cavalli:
		cv.append("morto" if c.morto else (str(int(c.v) - int(c.persi)) + ("/" + str(c.v) if int(c.persi) > 0 else "")))
	_riga(v, "Cavalli", " · ".join(cv))
	_riga(v, "Velocità", str(_velocita(b)))
	_riga(v, "Resistenza", str(int(b.res)))
	_riga(v, "Carro", "distrutto" if b.carro_perso else ["leggero", "normale", "pesante"][int(b.carro)], Tema.TERRACOTTA if b.carro_perso else Tema.INCHIOSTRO)
	_riga(v, "Esp. auriga", str(int(b.esp_a)))
	_riga(v, "Esp. squadra", str(int(b.esp_s)))
	_riga(v, "Corse", "%d, vinte %d" % [int(b.corse), int(b.vittorie)])
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	# acquisti e miglioramenti
	if b.auriga_morto:
		for x in [[0, 1500], [1, 2500], [2, 4000]]:
			var bt := Tema.pulsante("Auriga %+d: %s s" % [x[0], _mig(x[1])], 17, 190)
			bt.pressed.connect(func(): _compra_auriga(f, i, x[0], x[1]))
			v.add_child(bt)
	for ci in b.cavalli.size():
		if b.cavalli[ci].morto:
			var h := HBoxContainer.new()
			var o := OptionButton.new()
			for s in range(500, 4001, 500):
				o.add_item("%s s" % _mig(s))
			o.selected = 3
			o.add_theme_font_size_override("font_size", 16)
			o.custom_minimum_size.x = 104
			h.add_child(o)
			var bt := Tema.pulsante("Cavallo %d" % (ci + 1), 17, 120)
			var k = ci
			bt.pressed.connect(func(): _compra_cavallo(f, i, k, 500 * (o.selected + 1)))
			h.add_child(bt)
			v.add_child(h)
	if b.carro_perso:
		var bt := Tema.pulsante("Carro nuovo: 500 s", 17, 190)
		bt.pressed.connect(func(): _compra_carro(f, i))
		v.add_child(bt)
	if int(b.esp_a) >= 25 and not b.auriga_morto:
		var bt := Tema.pulsante("Auriga +1 (25 esp.)", 17, 190)
		bt.pressed.connect(func(): b.esp_a = int(b.esp_a) - 25; b.dm = int(b.dm) + 1; _salva(); _pagina())
		v.add_child(bt)
	if int(b.esp_s) >= 10:
		var h := HBoxContainer.new()
		var b1 := Tema.pulsante("Cavallo +1", 17, 112)
		b1.pressed.connect(func(): _esp_velocita(b); _salva(); _pagina())
		h.add_child(b1)
		var b2 := Tema.pulsante("Fiato +2d", 17, 112)
		b2.pressed.connect(func(): b.esp_s = int(b.esp_s) - 10; b.res = int(b.res) + d6() + d6(); _salva(); _pagina())
		h.add_child(b2)
		v.add_child(h)
	var sel := Tema.pulsante("In corsa" if scelta else ("Schiera" if _pronta(b) else "Non può correre"), 20, 190)
	sel.disabled = not _pronta(b)
	sel.pressed.connect(func(): _schiera(f, i))
	v.add_child(sel)
	return pc

func _schiera(f: String, i: int) -> void:
	var p := _piano(f)
	p.biga = i
	if p.scommesse.is_empty():
		p.scommesse = {f: 500}
	_pagina()

func _esp_velocita(b: Dictionary) -> void:
	# 23.5: nessun cavallo oltre 8 finché tutti non sono almeno 6; mai oltre 10
	var tutti6 := true
	for c in b.cavalli:
		if not c.morto and int(c.v) < 6:
			tutti6 = false
	var best := -1
	for i in b.cavalli.size():
		var c: Dictionary = b.cavalli[i]
		if c.morto or int(c.v) >= 10 or (int(c.v) >= 8 and not tutti6):
			continue
		if best < 0 or int(c.v) < int(b.cavalli[best].v):
			best = i
	if best < 0:
		return
	b.esp_s = int(b.esp_s) - 10
	b.cavalli[best].v = int(b.cavalli[best].v) + 1
	b.cavalli[best].orig = int(b.cavalli[best].v)

func _paga(f: String, s: int) -> bool:
	var fz: Dictionary = dati.fazioni[f]
	if int(fz.soldi) - _spesa_piano(_piano(f)) < s:
		if avviso:
			avviso.text = "Non bastano i sesterzi."
		return false
	fz.soldi = int(fz.soldi) - s
	return true

func _compra_auriga(f: String, i: int, dm: int, costo: int) -> void:
	if not _paga(f, costo):
		return
	var b: Dictionary = dati.fazioni[f].bighe[i]
	b.auriga = _nome()
	b.dm = dm
	b.ferite_max = mini(10, Dati.FERITE_AURIGA[mini(8, d6() + dm)])
	b.ferite = 0
	b.auriga_morto = false
	b.esp_a = 0
	b.res = maxi(10, int(b.res) - d6())
	_salva()
	_pagina()

func _compra_cavallo(f: String, i: int, k: int, spesa: int) -> void:
	if not _paga(f, spesa):
		return
	var b: Dictionary = dati.fazioni[f].bighe[i]
	var v: int = Dati.CAVALLO_NUOVO[d6() + d6() - 2][spesa / 500 - 1]
	b.cavalli[k] = {"v": v, "orig": v, "persi": 0, "morto": false}
	b.res = maxi(10, int(b.res) - d6())
	_salva()
	_pagina()

func _compra_carro(f: String, i: int) -> void:
	if not _paga(f, 500):
		return
	dati.fazioni[f].bighe[i].carro_perso = false
	_salva()
	_pagina()

# ------------------------------------------------------------------ colpi bassi

func _scheda_colpi(f: String) -> void:
	var p := _piano(f)
	corpo.add_child(Tema.etichetta("Contro una fazione rivale per corsa: corruzione dell'auriga, droga ai cavalli, sabotaggio del carro. La sorveglianza protegge la tua biga. Tutto si paga prima della corsa e non si recupera.", 20, Tema.INCHIOSTRO, Tema.lungo(), true, 900))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 12)
	corpo.add_child(g)
	g.add_child(Tema.etichetta("Bersaglio", 24, Tema.PORPORA, Tema.titolo(), false, 320))
	var o := OptionButton.new()
	o.add_item("nessuno")
	var altre := Dati.FAZIONI.filter(func(x): return x != f)
	for x in altre:
		o.add_item(Dati.NOMI_FAZIONI[x])
	o.selected = altre.find(p.bersaglio) + 1
	o.custom_minimum_size.x = 300
	o.add_theme_font_size_override("font_size", 22)
	o.item_selected.connect(func(k): p.bersaglio = "" if k == 0 else altre[k - 1]; _pagina())
	g.add_child(o)
	if p.bersaglio != "":
		g.add_child(Tema.etichetta("Corruzione dell'auriga", 22, Tema.INCHIOSTRO, null, false, 320))
		var h := HBoxContainer.new()
		h.add_child(_importo(p, "corruzione", 0, 6000, 500))
		var sc := OptionButton.new()
		sc.add_item("perché rallenti")
		sc.add_item("perché non ti attacchi")
		sc.selected = 0 if p.scopo == "rallenta" else 1
		sc.add_theme_font_size_override("font_size", 20)
		sc.item_selected.connect(func(k): p.scopo = ["rallenta", "pace"][k])
		h.add_child(sc)
		g.add_child(h)
		g.add_child(Tema.etichetta("Droga ai cavalli", 22, Tema.INCHIOSTRO, null, false, 320))
		g.add_child(_importo(p, "droga", 0, 4000, 500))
		g.add_child(Tema.etichetta("Sabotaggio del carro", 22, Tema.INCHIOSTRO, null, false, 320))
		g.add_child(_importo(p, "sabotaggio", 0, 5000, 1000))
	corpo.add_child(Tema.etichetta("Sorveglianza della tua biga", 24, Tema.PORPORA, Tema.titolo(), false, 600))
	var g2 := GridContainer.new()
	g2.columns = 2
	g2.add_theme_constant_override("h_separation", 20)
	g2.add_theme_constant_override("v_separation", 12)
	corpo.add_child(g2)
	for k in [["corruzione", "Contro la corruzione"], ["droga", "Contro la droga"], ["sabotaggio", "Contro il sabotaggio"]]:
		g2.add_child(Tema.etichetta(k[1], 22, Tema.INCHIOSTRO, null, false, 320))
		g2.add_child(_importo(p.guardie, k[0], 0, 4000, 500))
	corpo.add_child(Tema.etichetta("Corruzione: riesce se il dado per 500 non supera la somma meno la sorveglianza. Droga: una ferita ai cavalli ogni 500 oltre la sorveglianza, solo per la corsa. Sabotaggio: riesce se il dado per 100 non supera la differenza; due danni a una ruota, più uno ogni altri 1.000.", 19, Tema.BRONZO, Tema.lungo(), true, 900))

func _importo(d: Dictionary, k: String, mn: int, mx: int, passo: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var meno := Tema.pulsante("−", 24, 50)
	var lab := Tema.etichetta(_mig(int(d.get(k, 0))) + " s", 24, Tema.PORPORA, Tema.titolo(), false, 130)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var piu := Tema.pulsante("+", 24, 50)
	meno.pressed.connect(func(): d[k] = maxi(mn, int(d.get(k, 0)) - passo); lab.text = _mig(int(d[k])) + " s"; _aggiorna_testa())
	piu.pressed.connect(func(): d[k] = mini(mx, int(d.get(k, 0)) + passo); lab.text = _mig(int(d[k])) + " s"; _aggiorna_testa())
	h.add_child(meno)
	h.add_child(lab)
	h.add_child(piu)
	return h

func _aggiorna_testa() -> void:
	_pagina.call_deferred()

# ------------------------------------------------------------------ scommesse

## Totali delle scommesse di tutti (quelle del computer vengono decise ora, una volta per corsa).
func _scommesse_ia() -> void:
	for f in Dati.FAZIONI:
		var fz: Dictionary = dati.fazioni[f]
		if fz.chi != "computer" or fz.piano.has("deciso"):
			continue
		_piano_ia(f)

func _scheda_scommesse(f: String) -> void:
	_scommesse_ia()
	var p := _piano(f)
	if int(p.biga) < 0:
		corpo.add_child(Tema.etichetta("Non partecipi a questa corsa: puoi puntare liberamente sulle altre fazioni.", 20, Tema.INCHIOSTRO, Tema.lungo(), true, 900))
	else:
		corpo.add_child(Tema.etichetta("Devi puntare sulla tua fazione (almeno 100); sulle altre in tutto al massimo quanto sulla tua. La quota è il totale delle puntate diviso quelle sulla fazione. Paga solo la vincitrice.", 20, Tema.INCHIOSTRO, Tema.lungo(), true, 900))
	var tot := _totali()
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 8)
	corpo.add_child(g)
	for t in ["Fazione", "In corsa con", "Puntate (quota)", "La tua puntata"]:
		g.add_child(Tema.etichetta(t, 22, Tema.PORPORA, Tema.titolo(), false, 220))
	var somma := 0
	for x in tot:
		somma += int(tot[x])
	for x in Dati.FAZIONI:
		var fz: Dictionary = dati.fazioni[x]
		var px := _piano(x)
		var corre := int(px.biga) >= 0
		var l := Tema.etichetta(Dati.NOMI_FAZIONI[x], 22, Tema.colore(x).darkened(0.25) if x != "albata" else Tema.INCHIOSTRO, Tema.titolo(), false, 220)
		g.add_child(l)
		var info := "non corre"
		if corre:
			var b: Dictionary = fz.bighe[int(px.biga)]
			info = "%s %+d, vel. %d" % [b.auriga, int(b.dm), _velocita(b)]
		g.add_child(Tema.etichetta(info, 20, Tema.INCHIOSTRO, null, false, 260))
		var q := "-"
		if corre and int(tot.get(x, 0)) > 0:
			q = "%s (%d a 1)" % [_mig(int(tot[x])), maxi(1, somma / int(tot[x]))]
		g.add_child(Tema.etichetta(q, 20, Tema.INCHIOSTRO, null, false, 220))
		if corre:
			g.add_child(_importo(p.scommesse, x, 0, 10000, 100))
		else:
			g.add_child(Tema.etichetta("", 20))

func _totali() -> Dictionary:
	var t := {}
	for f in Dati.FAZIONI:
		var p := _piano(f)
		for x in p.scommesse:
			if int(_piano(x).biga) >= 0:
				t[x] = int(t.get(x, 0)) + int(p.scommesse[x])
	return t

# ================================================================== il computer

func _piano_ia(f: String) -> void:
	var fz: Dictionary = dati.fazioni[f]
	# compra i ricambi se servono e spende l'esperienza
	for i in fz.bighe.size():
		var b: Dictionary = fz.bighe[i]
		while int(b.esp_a) >= 25 and not b.auriga_morto:
			b.esp_a = int(b.esp_a) - 25
			b.dm = int(b.dm) + 1
		while int(b.esp_s) >= 10:
			var prima := int(b.esp_s)
			if rng.randf() < 0.6:
				_esp_velocita(b)
			if int(b.esp_s) == prima:
				b.esp_s = prima - 10
				b.res = int(b.res) + d6() + d6()
	if _migliore(fz) < 0:
		for i in fz.bighe.size():
			var b: Dictionary = fz.bighe[i]
			var costo := (2500 if b.auriga_morto else 0) + (500 if b.carro_perso else 0) + 2000 * (4 - _cavalli_vivi(b))
			if costo <= int(fz.soldi) - 1500:
				if b.auriga_morto:
					fz.soldi = int(fz.soldi) - 2500
					b.auriga = _nome(); b.dm = 1; b.ferite = 0; b.auriga_morto = false; b.esp_a = 0
					b.ferite_max = mini(10, Dati.FERITE_AURIGA[mini(8, d6() + 1)]); b.res = maxi(10, int(b.res) - d6())
				if b.carro_perso:
					fz.soldi = int(fz.soldi) - 500
					b.carro_perso = false
				for k in b.cavalli.size():
					if b.cavalli[k].morto:
						fz.soldi = int(fz.soldi) - 2000
						var v: int = Dati.CAVALLO_NUOVO[d6() + d6() - 2][3]
						b.cavalli[k] = {"v": v, "orig": v, "persi": 0, "morto": false}
						b.res = maxi(10, int(b.res) - d6())
				break
	var p := _piano(f)
	p.biga = _migliore(fz)
	p.deciso = true
	var soldi := int(fz.soldi)
	if p.biga < 0 or soldi < 300:
		p.biga = -1
		p.scommesse = {}
		return
	var c := IA.carattere(f)
	var mia := clampi(int(soldi * rng.randf_range(0.04, 0.12)) / 100 * 100, 100, 3000)
	p.scommesse = {f: mia}
	# guardie modeste
	for k in p.guardie:
		p.guardie[k] = 500 if rng.randf() < 0.3 and soldi > 6000 else 0
	# colpi bassi contro la fazione più ricca (solo i caratteri aggressivi)
	if float(c.get("aggr", 0.5)) > 0.55 and rng.randf() < 0.5 and soldi > 5000:
		var ricca := ""
		for x in Dati.FAZIONI:
			if x != f and (ricca == "" or int(dati.fazioni[x].soldi) > int(dati.fazioni[ricca].soldi)):
				ricca = x
		p.bersaglio = ricca
		if rng.randf() < 0.5:
			p.droga = 1000
		else:
			p.corruzione = 1000
			p.scopo = "rallenta"

# ================================================================== la corsa

func _al_circo() -> void:
	if _controlla() != "":
		return
	_scommesse_ia()
	for f in Dati.FAZIONI:
		if dati.fazioni[f].chi == "computer" and not dati.fazioni[f].piano.has("deciso"):
			_piano_ia(f)
	# si pagano subito colpi bassi, guardie e scommesse
	for f in Dati.FAZIONI:
		var fz: Dictionary = dati.fazioni[f]
		var p := _piano(f)
		var spesa := mini(_spesa_piano(p), int(fz.soldi))
		fz.soldi = int(fz.soldi) - spesa
	var corrono := Dati.FAZIONI.filter(func(f): return int(_piano(f).biga) >= 0)
	if corrono.size() < 2:
		avviso.text = "Servono almeno due bighe in corsa."
		return
	var bighe := []
	var chi := {}
	var cronaca := []
	for f in corrono:
		var b: Dictionary = dati.fazioni[f].bighe[int(_piano(f).biga)]
		var cav := []
		for c in b.cavalli:
			cav.append({"v": int(c.v), "persi": int(c.persi)})
		var s := {"dm": int(b.dm), "ferite_max": int(b.ferite_max), "ferite": int(b.ferite), "carro": int(b.carro),
			"cavalli": cav, "res": int(b.res), "non_attacca": [], "corrotto_vel": 0}
		bighe.append({"f": f, "nome": b.auriga, "giocatore": Dati.FAZIONI.find(f) if dati.fazioni[f].chi == "computer" else 0, "scheda": s})
		chi[f] = dati.fazioni[f].chi
	# colpi bassi (24): si risolvono alla partenza
	for f in Dati.FAZIONI:
		var p := _piano(f)
		var t: String = p.get("bersaglio", "")
		if t == "" or not corrono.has(t):
			continue
		var bt: Dictionary = {}
		for x in bighe:
			if x.f == t:
				bt = x
		var gd: Dictionary = _piano(t).guardie
		if int(p.corruzione) > 0:
			var netto := int(p.corruzione) - int(gd.corruzione)
			if netto >= 500 and d6() * 500 <= netto:
				if p.scopo == "rallenta":
					bt.scheda.corrotto_vel = mini(6, netto / 500)
					cronaca.append("L'auriga di %s è stato comprato: correrà più piano." % Dati.NOMI_FAZIONI[t])
				else:
					bt.scheda.non_attacca.append(f)
					cronaca.append("L'auriga di %s non attaccherà %s." % [Dati.NOMI_FAZIONI[t], Dati.NOMI_FAZIONI[f]])
			else:
				cronaca.append("Un tentativo di corruzione contro %s è fallito." % Dati.NOMI_FAZIONI[t])
		if int(p.droga) > 0:
			bt.scheda.droga = {"speso": int(p.droga), "sicurezza": int(gd.droga)}
		if int(p.sabotaggio) > 0:
			bt.scheda.sabotaggio = {"speso": int(p.sabotaggio), "sicurezza": int(gd.sabotaggio)}
	dati.cronaca_pre = cronaca
	dati.scommesse = {}
	for f in Dati.FAZIONI:
		dati.scommesse[f] = _piano(f).scommesse.duplicate()
	in_corsa = true
	_salva()
	main.corsa_campagna(self, bighe, chi)
	for t in cronaca:
		main.m._log(t)

## Dopo la corsa: vincite, ferite, esperienza, guarigioni.
func dopo_corsa(m) -> void:
	in_corsa = false
	_sfondo()
	var righe := []
	var cl: Array = m.st.classifica
	var vinc: String = cl[0] if cl.size() > 0 else ""
	# scommesse (26.4)
	var tot := {}
	var monte := 0
	for f in dati.scommesse:
		for x in dati.scommesse[f]:
			tot[x] = int(tot.get(x, 0)) + int(dati.scommesse[f][x])
			monte += int(dati.scommesse[f][x])
	if vinc != "" and int(tot.get(vinc, 0)) > 0:
		var quota := maxi(1, monte / int(tot[vinc]))
		var paga := []
		for f in dati.scommesse:
			var s := int(dati.scommesse[f].get(vinc, 0))
			if s > 0:
				paga.append([f, s * quota])
		# se il banco non basta, chi riceve meno ci rimette (26.41)
		var dovuto := 0
		for x in paga:
			dovuto += x[1]
		paga.sort_custom(func(a, b): return a[1] < b[1])
		var manca := maxi(0, dovuto - monte)
		for x in paga:
			var taglio := mini(manca, x[1])
			x[1] -= taglio
			manca -= taglio
		righe.append("Vince %s, quota %d a 1 (monte delle puntate %s sesterzi)." % [Dati.NOMI_FAZIONI[vinc], quota, _mig(monte)])
		for x in paga:
			dati.fazioni[x[0]].soldi = int(dati.fazioni[x[0]].soldi) + x[1]
			if x[1] > 0:
				righe.append("%s incassa %s sesterzi." % [Dati.NOMI_FAZIONI[x[0]], _mig(x[1])])
		dati.fazioni[vinc].vittorie = int(dati.fazioni[vinc].vittorie) + 1
	elif vinc != "":
		righe.append("Vince %s, ma nessuno aveva puntato su di lei: il banco si tiene tutto." % Dati.NOMI_FAZIONI[vinc])
	else:
		righe.append("Nessuna biga al traguardo: il banco si tiene le puntate.")
	# danni, morti ed esperienza
	for bm in m.st.bighe:
		var f: String = bm.f
		var b: Dictionary = dati.fazioni[f].bighe[int(_piano(f).biga)]
		b.corse = int(b.corse) + 1
		if f == vinc:
			b.vittorie = int(b.vittorie) + 1
		var ferite := int(bm.ferite)
		if ferite >= int(bm.ferite_max) or str(bm.auriga).begins_with("morto"):
			b.auriga_morto = true
			b.ferite = 0
			righe.append("%s: l'auriga %s è morto nell'arena." % [Dati.NOMI_FAZIONI[f], b.auriga])
		else:
			b.ferite = mini(ferite, int(b.ferite_max) - 1)
		for i in mini(4, bm.cavalli.size()):
			var c: Dictionary = bm.cavalli[i]
			if c.morto:
				b.cavalli[i].morto = true
				righe.append("%s: perso il cavallo %d." % [Dati.NOMI_FAZIONI[f], i + 1])
			else:
				b.cavalli[i].persi = maxi(0, int(c.persi) - int(c.get("drogato", 0)))
		if bm.stato in ["eliminata", "libera", "relitto"] or not bm.carro_presente:
			if not (bm.stato == "arrivata" and bm.carro_presente):
				b.carro_perso = true
		var pos := cl.find(f)
		if pos >= 0 and pos < 4:
			var e: Array = Dati.ESPERIENZA[pos]
			var punti: int = e[0]
			var dist: int = m.distacco(f, cl[pos + 1]) if pos + 1 < cl.size() else 99
			if dist >= 6:
				punti += e[1]
			if dist >= 11:
				punti += e[2]
			b.esp_a = int(b.esp_a) + punti
			b.esp_s = int(b.esp_s) + punti
			righe.append("%s %d°: %d punti esperienza." % [Dati.NOMI_FAZIONI[f], pos + 1, punti])
	# guarigione di un punto per tutte le bighe di tutte le scuderie (22.2)
	for f in Dati.FAZIONI:
		for b in dati.fazioni[f].bighe:
			b.ferite = maxi(0, int(b.ferite) - 1)
			for c in b.cavalli:
				c.persi = maxi(0, int(c.persi) - 1)
		dati.fazioni[f].piano = {}
	dati.storia.append({"corsa": int(dati.corsa), "vincitore": vinc, "classifica": cl})
	dati.corsa = int(dati.corsa) + 1
	if int(dati.corsa) > CORSE:
		dati.fase = "finita"
	_salva()
	# pagina del resoconto
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := Tema.pannello()
	p.custom_minimum_size.x = 1100
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Tema.etichetta("Dopo la corsa %d" % (int(dati.corsa) - 1), 40, Tema.PORPORA, Tema.titolo(), false, 1000))
	var n := 0
	for r in righe:
		if n >= 16:
			break
		v.add_child(Tema.etichetta(r, 21, Tema.INCHIOSTRO, Tema.lungo(), true, 1040))
		n += 1
	var bt := Tema.pulsante("Classifica finale" if dati.fase == "finita" else "Prepara la corsa %d" % int(dati.corsa), 28, 420)
	bt.pressed.connect(_pagina)
	v.add_child(bt)

func _pagina_finale() -> void:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := Tema.pannello()
	p.custom_minimum_size.x = 900
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Tema.etichetta("Fine della stagione", 46, Tema.PORPORA, Tema.titolo(), false, 820))
	var ord: Array = Dati.FAZIONI.duplicate()
	ord.sort_custom(func(a, b): return int(dati.fazioni[a].soldi) > int(dati.fazioni[b].soldi))
	for i in ord.size():
		var f: String = ord[i]
		v.add_child(Tema.etichetta("%d. %s%s: %s sesterzi, %d vittorie" % [i + 1, Dati.NOMI_FAZIONI[f], " (tu)" if dati.fazioni[f].chi == "schermo" else "", _mig(int(dati.fazioni[f].soldi)), int(dati.fazioni[f].vittorie)], 26, Tema.INCHIOSTRO, Tema.testo(), false, 820))
	var bt := Tema.pulsante("Menu", 28, 300)
	bt.pressed.connect(func(): main.rete.salva("cm_stagione", ""); main.torna_menu())
	v.add_child(bt)
