class_name Regolamento
extends Control
## Il regolamento completo in italiano: gioco base, gioco avanzato, campagna, regole facoltative del General
## e la guida alla versione digitale. Ogni capitolo viene diviso in pagine che stanno nella finestra (niente
## barre di scorrimento); le tabelle sono costruite dai dati del gioco, così sono sempre quelle usate dal motore.

var capitoli := []          # [{titolo, pagine: [bbcode]}]
var cap := 0
var pag := 0
var testo: RichTextLabel
var titolo: Label
var numero: Label
var indice: VBoxContainer
var misura: RichTextLabel
var area: Control
var _larghezza := 0.0

const INK := "#2a1c10"
const ROSSO := "#8c2a16"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fondo := ColorRect.new()
	fondo.color = Tema.NOTTE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 18)
	add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	m.add_child(h)
	# indice dei capitoli
	var sx := Tema.pannello(Tema.MARMO)
	sx.custom_minimum_size.x = 400
	h.add_child(sx)
	indice = VBoxContainer.new()
	indice.add_theme_constant_override("separation", 6)
	sx.add_child(indice)
	indice.add_child(Tema.etichetta("Regolamento", 34, Tema.PORPORA, Tema.titolo(), false, 360))
	# pagina
	var dx := Tema.pannello(Tema.PERGAMENA)
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dx)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	dx.add_child(v)
	titolo = Tema.etichetta("", 36, Tema.PORPORA, Tema.titolo(), false, 600)
	v.add_child(titolo)
	area = Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.clip_contents = true
	v.add_child(area)
	testo = _rtl()
	testo.set_anchors_preset(Control.PRESET_FULL_RECT)
	area.add_child(testo)
	misura = _rtl()
	misura.visible = false
	misura.fit_content = true
	area.add_child(misura)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	v.add_child(bar)
	var prec := Tema.pulsante("Pagina precedente", 22, 240)
	prec.pressed.connect(func(): _sfoglia(-1))
	bar.add_child(prec)
	numero = Tema.etichetta("", 22, Tema.INCHIOSTRO, Tema.testo(), false, 200)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(numero)
	var succ := Tema.pulsante("Pagina successiva", 22, 240)
	succ.pressed.connect(func(): _sfoglia(1))
	bar.add_child(succ)
	var chiudi := Tema.pulsante("Chiudi", 22, 160)
	chiudi.pressed.connect(queue_free)
	bar.add_child(chiudi)
	for i in CAPITOLI.size():
		var b := Tema.pulsante(CAPITOLI[i][0], 20, 360)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var k := i
		b.pressed.connect(func(): _vai(k, 0))
		indice.add_child(b)
	area.resized.connect(_impagina)
	_impagina.call_deferred()

func _rtl() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", Tema.lungo())
	var b := FontVariation.new()
	b.base_font = Tema.lungo()
	b.variation_embolden = 0.9
	r.add_theme_font_override("bold_font", b)
	var it := FontVariation.new()
	it.base_font = Tema.lungo()
	it.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	r.add_theme_font_override("italics_font", it)
	r.add_theme_font_size_override("normal_font_size", 24)
	r.add_theme_font_size_override("bold_font_size", 24)
	r.add_theme_font_size_override("italics_font_size", 24)
	r.add_theme_color_override("default_color", Tema.INCHIOSTRO)
	r.add_theme_color_override("table_border", Tema.BRONZO)
	r.add_theme_constant_override("table_h_separation", 10)
	r.add_theme_constant_override("table_v_separation", 2)
	return r

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		if e.keycode in [KEY_RIGHT, KEY_PAGEDOWN, KEY_SPACE]:
			_sfoglia(1)
		elif e.keycode in [KEY_LEFT, KEY_PAGEUP]:
			_sfoglia(-1)
		elif e.keycode == KEY_ESCAPE:
			queue_free()
		get_viewport().set_input_as_handled()

## Vai a un capitolo (per titolo): lo usa il tutorial e il pulsante «Regole» durante la corsa.
func apri_capitolo(nome: String) -> void:
	for i in CAPITOLI.size():
		if CAPITOLI[i][0].findn(nome) >= 0:
			_vai(i, 0)
			return

# ------------------------------------------------------------------ impaginazione

func _impagina() -> void:
	if area.size.x < 100 or absf(area.size.x - _larghezza) < 1 and not capitoli.is_empty():
		return
	_larghezza = area.size.x
	misura.size.x = area.size.x
	misura.custom_minimum_size.x = area.size.x
	var alt := area.size.y - 6
	capitoli = []
	for c in CAPITOLI:
		var blocchi := _blocchi(c[1])
		var pagine := []
		var cur := ""
		for bl in blocchi:
			var prova: String = bl if cur == "" else cur + "\n" + bl
			misura.text = prova
			if misura.get_content_height() > alt and cur != "":
				pagine.append(cur)
				cur = bl
			else:
				cur = prova
		if cur != "":
			pagine.append(cur)
		capitoli.append({"titolo": c[0], "pagine": pagine})
	_vai(cap, mini(pag, capitoli[cap].pagine.size() - 1))

## Divide il testo in blocchi (paragrafi e tabelle) e sostituisce i segnaposto delle tabelle.
func _blocchi(t: String) -> Array:
	var out := []
	for p in t.strip_edges().split("\n\n"):
		var s := p.strip_edges()
		if s.begins_with("{{") and s.ends_with("}}"):
			out.append(_tabella(s.substr(2, s.length() - 4)))
		elif s.begins_with("# "):
			out.append("[font_size=28][color=%s][b]%s[/b][/color][/font_size]" % [ROSSO, s.substr(2)])
		elif s.begins_with("- "):
			var righe := []
			for r in s.split("\n"):
				righe.append(r.substr(2) if r.begins_with("- ") else r)
			out.append("[ul]" + "\n".join(righe) + "[/ul]")
		else:
			out.append(s.replace("\n", " "))
	return out

func _vai(c: int, p: int) -> void:
	if capitoli.is_empty():
		cap = c
		return
	cap = clampi(c, 0, capitoli.size() - 1)
	pag = clampi(p, 0, capitoli[cap].pagine.size() - 1)
	titolo.text = capitoli[cap].titolo
	testo.text = capitoli[cap].pagine[pag]
	numero.text = "Pagina %d di %d" % [pag + 1, capitoli[cap].pagine.size()]
	for i in indice.get_child_count() - 1:
		var b: Button = indice.get_child(i + 1)
		b.add_theme_color_override("font_color", Tema.ORO if i == cap else Tema.MARMO)

func _sfoglia(d: int) -> void:
	var p := pag + d
	if p >= capitoli[cap].pagine.size():
		if cap + 1 < capitoli.size():
			_vai(cap + 1, 0)
		return
	if p < 0:
		if cap > 0:
			_vai(cap - 1, capitoli[cap - 1].pagine.size() - 1)
		return
	_vai(cap, p)

# ------------------------------------------------------------------ tabelle dai dati

func _cella(t: String, intest := false) -> String:
	if intest:
		return "[cell bg=#c9a86a border=#8c6130 padding=6,2,6,2][b]%s[/b][/cell]" % t
	return "[cell border=#b89a6a padding=6,2,6,2]%s[/cell]" % t

func _griglia(intest: Array, righe: Array) -> String:
	var s := "[font_size=21][table=%d]" % intest.size()
	for x in intest:
		s += _cella(str(x), true)
	for r in righe:
		for i in r.size():
			s += _cella(str(r[i]), i == 0)
	return s + "[/table][/font_size]"

func _tabella(k: String) -> String:
	match k:
		"ferite_auriga":
			var r := ["Ferite"]
			for i in range(1, 9):
				r.append(Dati.FERITE_AURIGA[i])
			return _griglia(["Dado + modificatore", 1, 2, 3, 4, 5, 6, 7, "8+"], [r])
		"velocita":
			var righe := []
			for c in [2, 1, 0]:
				var r := ["%d punti" % c]
				for x in Dati.VELOCITA_SQUADRA[c]:
					r.append("-".join(Array(x.split(""))))
				righe.append(r)
			return _griglia(["Categoria", 1, 2, 3, 4, 5, 6], righe)
		"resistenza":
			var righe := []
			for c in [2, 1, 0]:
				var r := ["%d punti" % c]
				r.append_array(Dati.RESISTENZA[c])
				righe.append(r)
			return _griglia(["Categoria", 1, 2, 3, 4, 5, 6], righe)
		"sicure":
			var r := ["Velocità sicura"]
			r.append_array(Dati.SICURE)
			return _griglia(["Corsia", 1, 2, 3, 4, 5, 6, 7, 8], [r])
		"sforzo":
			var righe := []
			for t in range(4, 19):
				var r := ["%s" % ("4 o meno" if t == 4 else ("18 o più" if t == 18 else str(t)))]
				for p in range(1, 10):
					r.append(Dati.sforzo_curva(t, p).replace("-", "–"))
				righe.append(r)
			return _griglia(["3 dadi − mod.", 1, 2, 3, 4, 5, 6, 7, 8, "9+"], righe)
		"frustata":
			var righe := []
			for t in range(2, 13):
				var r := [str(t)]
				for f in range(-4, 6):
					r.append(Dati.frustata(t, f).replace("-", "–"))
				righe.append(r)
			return _griglia(["2 dadi", "−4", "−3", "−2", "−1", "0", "+1", "+2", "+3", "+4", "+5"], righe)
		"ferite_cavalli":
			return _griglia(["2 dadi (±3)", "5 o meno", "6-8", "9-10", "11", "12", "13", "14", "15+"],
				[["Ferite al cavallo", 0, 1, 2, 3, 4, 5, 6, 8]])
		"danni_carri":
			return _griglia(["3 dadi + mod. att. − mod. dif.", "6 o meno", "7-9", "10-12", "13 o più"],
				[["Carro danneggiato", "dell'attaccante", "entrambi", "nessuno", "del difensore"]])
		"ruota":
			return _griglia(["2 dadi (±3)", "4 o meno", "5-7", "8-9", "10-11", "12", "13", "14", "15+"],
				[["Danni alla ruota", 1, 2, 3, 4, 5, 6, 7, 8]])
		"relitto":
			var righe := []
			for t in range(2, 13):
				var d: Array = Dati.RELITTO[t]
				var lato := "stessa corsia"
				if d[0] < 0:
					lato = "%d corsi%s verso la spina" % [-d[0], "a" if d[0] == -1 else "e"]
				elif d[0] > 0:
					lato = "%d corsi%s verso l'esterno" % [d[0], "a" if d[0] == 1 else "e"]
				righe.append([str(t), lato, "%d caselle avanti" % d[1] if d[1] != 1 else "1 casella avanti"])
			return _griglia(["2 dadi", "Corsia", "Distanza"], righe)
		"sul_relitto":
			return _griglia(["3 dadi − mod.", "Risultato"], [
				["8 o meno", "passa indenne"], ["9-10", "scossone (come J)"],
				["11", "carro danneggiato: un dado − 3 per ruota"], ["12-13", "cavalli azzoppati: un dado − 3 per cavallo"],
				["14", "cavalli azzoppati gravemente: un dado per cavallo"],
				["15-16", "pericolo di ribaltamento: sforzo in curva con velocità sicura 1"], ["17 o più", "la biga si ribalta"]])
		"critici":
			return _griglia(["2 dadi", "Colpo critico"], [
				["2", "impigliato nella frusta e tirato giù dal carro: trascinato (16)"],
				["3", "ferita grave: modificatore permanente −1"],
				["4", "braccio ferito: le sue frustate valgono la metà"],
				["5", "colpito all'occhio: non può schivare dal lato del colpo"],
				["6", "preso di sorpresa: l'attaccante frusta di nuovo, gratis, con −1"],
				["7", "ferita profonda: una ferita in più"],
				["8-11", "nessun colpo critico"],
				["12", "le fruste si impigliano: tira-molla, chi perde viene tirato giù; l'attaccante perde la frusta"]])
		"esperienza":
			var righe := []
			var pos := ["Primo", "Secondo", "Terzo", "Quarto"]
			for i in 4:
				var e: Array = Dati.ESPERIENZA[i]
				righe.append([pos[i], e[0], "+%d" % e[1], "+%d" % e[2]])
			return _griglia(["Arrivo", "Punti", "Distacco 6+", "Distacco 11+"], righe)
		"cavallo_nuovo":
			var righe := []
			for t in range(2, 13):
				var r := [str(t)]
				r.append_array(Dati.CAVALLO_NUOVO[t - 2])
				righe.append(r)
			return _griglia(["2 dadi", 500, 1000, 1500, 2000, 2500, 3000, 3500, 4000], righe)
		"polvere":
			return _griglia(["2 dadi + mod. dif.", "Effetto"], [["2 o meno", "il difensore cade dal carro (trascinato)"],
				["3-5", "sbanda contro l'attaccante: entrambe le ruote vicine si danneggiano"], ["6-8", "polvere in un occhio: non schiva da quel lato"],
				["9-10", "sbanda via: due scarti forzati lontano dall'attaccante"], ["11", "accecato: due ferite e metà velocità"],
				["12 o più", "il vento la riporta indietro: l'attaccante ha la polvere in un occhio"]])
		"coltello":
			return _griglia(["2 dadi + mod. dif.", "Effetto"], [["2 o meno", "auriga ucciso"], ["3-6", "ferita grave (un dado di ferite)"],
				["7-9", "ferita leggera (una)"], ["10", "cavallo vicino ferito di 1"], ["11", "cavallo vicino ferito di un dado"], ["12 o più", "cavallo vicino ucciso"]])
	return "[tabella %s]" % k

# ------------------------------------------------------------------ testo

const CAPITOLI := [
["1. Il gioco in breve", """
Circus Maximus simula le corse delle bighe nell'antica Roma. Da due a otto giocatori guidano le otto fazioni del Circo (Russata, Albata, Prasina, Veneta, Aurata, Purpurea, Flammea, Caerulea); in questa versione ogni fazione che non è di un giocatore può essere affidata al computer, così si gioca anche da soli.

Ogni biga è formata da due pedine: la [b]squadra[/b] di quattro cavalli davanti e il [b]carro[/b] con l'auriga dietro. Si muovono insieme sulla griglia di caselle della pista, che gira intorno alla [b]spina[/b], il lungo basamento centrale con gli obelischi.

All'inizio di ogni turno tutti scrivono in segreto la velocità della propria biga. Poi le fazioni muovono una alla volta, in un ordine estratto a caso, spendendo esattamente i punti movimento scritti: avanzare, cambiare corsia, frenare, attaccare gli avversari. Si corrono tre giri; vince chi taglia per primo il traguardo.

Serve pianificare: entrare troppo veloci in curva fa sbandare e ribaltare, la frusta dà velocità ma consuma la resistenza dei cavalli, e gli avversari possono frustarti, speronarti e spingerti contro il muro. Come dice il manuale: è una corsa, e attaccare non sempre conviene.

# Tre livelli di regole

- [b]Gioco base[/b] (capitoli 2-8, più i consigli del 9): chi si ribalta esce dalla corsa.
- [b]Gioco avanzato[/b] (capitolo 10): il carro distrutto resta sulla pista come relitto, i cavalli continuano da soli, l'auriga viene trascinato o scappa a piedi, e arrivano i colpi critici.
- [b]Campagna[/b] (capitolo 11): una stagione di dieci corse con scuderia, sesterzi, scommesse, esperienza e colpi bassi.

Le [b]regole facoltative[/b] pubblicate sulla rivista The General (capitolo 12) si accendono una per una nella preparazione della corsa. Il capitolo 13 spiega i comandi di questa versione digitale.
"""],
["2. Preparare la corsa", """
# Fazioni e posizioni di partenza (3.2-3.4)

Le otto bighe partono dalle corsie grigie del cancello di partenza (le carceres): il carro sulla casella grigia con il numero della corsia, i cavalli nella casella davanti. Le corsie sono assegnate a caso. Ogni giocatore prende una o più fazioni; chi guida più fazioni non può attaccare le proprie (in questa versione l'opzione «squadre alleate» vale anche per le fazioni dello stesso giocatore).

# I punti di preparazione (3.6)

Ogni biga parte con le caratteristiche minime e riceve [b]4 punti di preparazione[/b] da dividere fra quattro categorie, da 0 a 2 punti ciascuna: auriga, carro, velocità dei cavalli e resistenza. Le scelte sono segrete e vengono rivelate insieme; poi si tirano i dadi per completare la scheda.

- [b]Auriga[/b]: il modificatore dell'auriga vale quanto i punti spesi (0, +1, +2). È l'abilità del guidatore e si somma o si sottrae a molti tiri.
- [b]Carro[/b]: 0 punti = carro leggero, 1 = normale, 2 = pesante con le falci. Il carro leggero sottrae 3 ai danni che infligge speronando, quello pesante aggiunge 3. Ogni ruota ha sempre 10 caselle di danno (3.62).
- [b]Velocità[/b]: si tira un dado sulla riga della categoria scelta; i quattro numeri sono le velocità dei cavalli, dal primo (a sinistra, verso la spina) al quarto.
- [b]Resistenza[/b]: si tira un dado sulla riga della categoria per sapere quanti punti di resistenza ha la squadra.

# Ferite dell'auriga (3.61)

Si tira un dado e si aggiunge il modificatore dell'auriga: il risultato dice quante ferite può sopportare (mai più di 10).

{{ferite_auriga}}

# Velocità della squadra (3.63)

{{velocita}}

Ogni cavallo ha tante caselle di danno quanta è la sua velocità; la velocità della squadra è la somma dei quattro cavalli e scende di uno per ogni ferita.

# Resistenza della squadra (3.64)

{{resistenza}}

# Il registro della corsa (3.5)

Ogni biga ha il suo registro: modificatore dell'auriga e modificatore attuale (CDM), caselle delle ferite, frusta, tipo di carro e danni alle due ruote, velocità e ferite dei quattro cavalli, velocità della squadra, resistenza e velocità scritta di ogni turno. Le caselle in più si anneriscono subito; quelle perse durante la corsa si segnano con una croce. Durante la corsa il registro è pubblico: in questa versione si vede nel pannello a destra (o sul telefono) e toccando una biga si apre il suo.

# Segnalini dei giri (3.7)

Sulla spina ci sono tre uova vicino al traguardo e tre delfini dall'altra parte. Ogni volta che la prima biga lascia un rettilineo ed entra in curva, si toglie un segnalino da quella parte: segnano i mezzi giri. La partenza è in fondo al rettilineo di destra, il traguardo alla fine del rettilineo opposto dopo tre giri (3.8).
"""],
["3. Il turno di gioco", """
# Sequenza (5)

Ogni turno si gioca in questo ordine:

- [b]Velocità[/b] (5.1): tutti scrivono in segreto la velocità della propria biga per il turno.
- [b]Ordine[/b] (5.2): i segnalini colorati delle fazioni vanno nell'urna e vengono mescolati.
- [b]Fasi di movimento[/b] (5.3-5.5): si estrae un colore e quella fazione muove tutta la sua mossa, attaccando se vuole. Gli altri non muovono, salvo per difendersi da un attacco o per gli effetti obbligati dei combattimenti. Poi si estrae il colore successivo, fino all'ultimo.
- [b]Fine del turno[/b]: nel gioco avanzato si muovono ora gli aurighi a piedi; poi si ricomincia con un nuovo turno.

Nella barra in alto si vedono il turno, la fase, i segnalini rimasti sulla spina e l'ordine estratto: il colore che muove è evidenziato, quelli che hanno già mosso sono spenti.

# La velocità scritta (6.1)

La velocità del turno è il numero di [b]punti movimento[/b] (PM) che la biga deve spendere nella sua fase. Non può superare la velocità della squadra più il modificatore attuale dell'auriga (6.12); può essere qualsiasi numero inferiore, anche zero. La biga non torna mai indietro, salvo frenando per evitare un attacco.

Tutti i PM scritti vanno spesi (6.22): se ne avanzano, bisogna frenare (pagando resistenza). Per questo la velocità va scelta guardando la prossima curva, gli avversari intorno e la resistenza rimasta.

# Partenza da fermi (6.9)

Nel primo turno ogni fazione, all'inizio della sua fase, tira un dado e lo toglie dalla velocità scritta: è lo spunto da fermi. Si può comunque frustare i cavalli, ma va annunciato prima di vedere il dado. Nel primo turno non si può attaccare dalle caselle grigie della partenza (3.8, 9.1).
"""],
["4. Il movimento", """
# Che cosa si fa con i punti movimento (6.21)

I PM si spendono, in qualsiasi ordine e ripetendo le azioni quanto si vuole:

- [b]Avanti[/b] (6.3): una casella nella propria corsia costa 1 PM.
- [b]Cambio corsia verso la spina[/b] (6.4): costa 2 PM.
- [b]Cambio corsia verso l'esterno[/b]: costa 1 PM.
- [b]Frenata[/b] (6.6): 1 PM consumato senza muoversi, pagando 1 punto di resistenza.
- [b]Scarto di lato[/b] (6.7): 3 PM, solo se la biga è bloccata.
- [b]Attacco[/b] (6.8): 1 PM per ogni attacco.
- [b]Schivata[/b] (6.9): 1 o 2 PM tolti dalla fase successiva.

Due pedine non stanno mai nella stessa casella (6.23).

# Cambiare corsia (6.41-6.45)

In rettilineo la biga avanza di una casella e poi si sposta di lato; niente diagonali. In curva il cambio verso l'interno porta avanti di una casella e poi di lato e un po' indietro; quello verso l'esterno avanti, di lato e un po' avanti. Nelle caselle di curva affiancate (parallele) lo spostamento è solo laterale. Per cambiare corsia servono due caselle libere nella corsia nuova, una per i cavalli e una per il carro: la biga non resta mai a metà fra due corsie. Chi dalla corsia 1 va verso la spina, o dalla corsia 8 verso il muro, si schianta e si ribalta (6.44).

Nella versione digitale le mosse possibili sono i pulsanti a destra e le caselle evidenziate sul tavolo: si tocca la casella dove si vuole andare.

# Le curve e le velocità sicure (6.31)

Ogni corsia di curva ha una velocità massima sicura, scritta sulla prima e sull'ultima casella:

{{sicure}}

Conta la velocità di [b]tutta la fase[/b] (la velocità scritta più i PM della frusta e quelli imposti dalle frustate subite), non i PM spesi in curva. Vale finché i cavalli o il carro sono in curva (6.32). Chi la supera è in [b]sforzo in curva[/b]: perde un punto di resistenza per ogni PM in più rispetto alla corsia più lenta in cui è entrato (6.511) e tira sulla tabella dello sforzo (capitolo 5). Spostandosi verso l'interno in curva si guarda la velocità sicura della corsia nuova (6.43). Anche i PM di una schivata verso l'interno contano come velocità del turno.

# La frusta: sforzo volontario (6.52)

Prima di muovere, chi ha ancora la frusta, resistenza e un modificatore non negativo può frustare i cavalli: tira un dado e aggiunge il risultato ai PM della fase, pagando altrettanti punti di resistenza (6.523-6.524). Si può superare la velocità massima della squadra, ma non si aggiungono più PM della resistenza rimasta (6.525). Non si frusta mentre si tagliano le redini di un cavallo morto.

# Frenare (6.6)

Frenare consuma PM senza muoversi, un punto di resistenza per ogni PM. Per evitare un attacco si frena nella fase dell'attaccante: costa 2 punti di resistenza e la biga torna indietro di una casella, che deve essere libera (6.62). Senza resistenza non si frena più.

# Bloccati: lo scarto di lato (6.7)

Una biga è bloccata quando un'altra le sta davanti e non può né avanzare né cambiare corsia normalmente. Può allora scartare di lato, in una corsia adiacente, per 3 PM; in curva la casella nuova deve essere accanto o un po' indietro. Si può scartare anche per non finire bloccati più avanti nello stesso turno. Se non si può scartare si frena; se non si può nemmeno frenare, la biga perde tutta la resistenza rimasta e subisce uno speronamento involontario da quella davanti contro i propri cavalli (6.74).
"""],
["5. Curve e ribaltamenti", """
# Quando si tira (7.1-7.2)

Una biga rischia di ribaltarsi quando supera la velocità sicura in curva o quando ha una ruota danneggiata. Sono due controlli separati. Lo sforzo in curva si controlla appena si entra nella prima casella di curva troppo veloci; superato il controllo, per quella corsia non si tira più nel turno. Spostandosi verso l'interno, in una corsia più lenta, si rifà subito il controllo con i punti aggiornati; spostandosi verso l'esterno no (7.22).

# La tabella dello sforzo in curva (7.31-7.32)

I [b]punti di sforzo[/b] sono la velocità totale della fase meno la velocità sicura della corsia (12 in una corsia da 8 fa 4 punti). Si tirano tre dadi, si toglie il modificatore attuale dell'auriga e si incrocia con i punti di sforzo. Nella versione digitale la tabella sale dal fondo dello schermo, le righe scorrono e si fermano sul tiro uscito.

{{sforzo}}

# I risultati (7.33)

- [b]–[/b]: nessun effetto.
- [b]S, sbandata[/b]: la biga si sposta gratis di una corsia verso l'esterno e per il resto del turno non può spostarsi volontariamente verso l'interno.
- [b]J, scossone[/b]: il modificatore attuale scende di 3. Per il resto del turno e finché resta negativo la biga non può più sforzare: niente frusta e niente curve oltre la velocità sicura. I PM della frusta già presi si perdono (salvo quelli serviti per arrivare dove è avvenuto lo scossone), ma la resistenza resta pagata.
- [b]SS, doppia sbandata[/b]: due corsie verso l'esterno, e niente sforzo per il resto del turno e per il turno dopo.
- [b]LH / RH[/b]: ferito il cavallo esterno di sinistra o di destra: si tira sulla tabella delle ferite ai cavalli.
- [b]FP[/b]: la biga si ribalta. Nel gioco base esce dalla corsa; nel gioco avanzato vedi il capitolo 10.

Se la sbandata è impedita da un'altra biga, si sperona involontariamente quella biga (7.34); se la doppia sbandata è bloccata subito, lo speronamento si fa con −6 invece che −3. Chi deve sbandare contro il muro esterno si ribalta.

# Lo scossone e il modificatore (7.35)

La velocità massima scende di 3 insieme al modificatore. A ogni nuovo turno il modificatore attuale risale di 1 fino a tornare quello normale (7.354). Gli scossoni si sommano.

# Le ruote danneggiate (7.4)

Quando una ruota subisce 2 o più danni in uno speronamento, si controlla subito se tiene. Una biga con una ruota già danneggiata controlla anche all'inizio di ogni fase in cui userà 14 PM o più, e ogni volta che è in sforzo in curva (7.41). Si tirano due dadi: se il totale è maggiore dei danni della ruota non succede nulla; se è uguale la ruota prende un altro danno; se è minore la ruota vola via e la biga si ribalta (7.43). Con due ruote danneggiate si controllano entrambe. Una ruota con tutte le caselle segnate si rompe e la biga si ribalta (9.56).
"""],
["6. La resistenza", """
# Come si perde (8.2)

La resistenza misura il fiato dei cavalli e non si recupera durante la corsa (8.3). Si perde:

- un punto per ogni PM preso con la frusta;
- un punto per ogni PM oltre la velocità sicura in curva;
- un punto per ogni PM consumato frenando;
- due punti per ogni frenata che evita un attacco;
- da uno a sei punti per ogni frustata ricevuta dai cavalli (9.41);
- una parte della resistenza rimasta quando muore un cavallo: un quarto al primo, un terzo al secondo, metà al terzo (9.52).

# Squadra senza fiato (8.4)

Quando la resistenza arriva a zero:

- niente più frusta e niente sforzo: le curve vanno prese alla velocità sicura, altrimenti la biga si ribalta (8.41);
- niente più frenate, nemmeno per evitare gli attacchi (8.42);
- la velocità della squadra scende di 1 all'inizio di ogni turno successivo, fino alla fine della corsa (8.43);
- il modificatore permanente dell'auriga scende subito di 1, anche sotto zero (8.44).

Il manuale consiglia: la squadra perfetta brucia l'ultimo punto di resistenza tagliando il traguardo, non prima.
"""],
["7. Il combattimento", """
# Regole generali (9.1)

Solo la biga che muove può attaccare, in qualsiasi momento della sua mossa, spendendo 1 PM per attacco (9.11). Può attaccare più volte lo stesso avversario o avversari diversi, ma il suo carro fa un solo attacco per casella (9.14). Non si attacca dalle caselle grigie della partenza.

# Chi si può attaccare (9.2)

Il carro dell'attaccante deve stare proprio accanto al bersaglio, nella corsia vicina. Accanto ai [b]cavalli[/b] dell'avversario si attaccano i cavalli; accanto al [b]carro[/b] si attaccano l'auriga o il carro. In curva il carro dell'attaccante non deve essere neppure in parte dietro la pedina attaccata. Gli attacchi sono la [b]frustata[/b] e lo [b]speronamento[/b].

# Difendersi (9.3)

Annunciato l'attacco, il difensore sceglie:

- [b]Tenere[/b]: subisce l'attacco.
- [b]Frenare[/b]: 2 punti di resistenza e indietro di una casella libera.
- [b]Schivare[/b]: un cambio di corsia immediato lontano dall'attaccante, con le regole normali; 1 o 2 PM si tolgono dalla sua prossima fase. In curva verso l'interno può causare sforzo in curva (9.31).

Per frenare o schivare i due contendenti tirano due dadi e aggiungono il modificatore attuale: se il difensore fa almeno quanto l'attaccante, la manovra riesce; altrimenti deve tenere e subire (9.32).

# Frustata ai cavalli (9.41)

Ognuno tira un dado e aggiunge il modificatore. Se il difensore fa almeno quanto l'attaccante, perde 1 punto di resistenza e, se vuole, guadagna 1 PM nella sua prossima fase. Se l'attaccante fa di più, il difensore perde tanta resistenza quanta è la differenza e deve aggiungere altrettanti PM alla sua prossima fase. Una squadra senza resistenza non subisce più effetti dalle frustate.

# Frustata all'auriga (9.42)

Entrambi tirano due dadi più il modificatore; la differenza (attaccante meno difensore) è il [b]fattore di frustata[/b], da −4 a +5. Poi l'attaccante tira due dadi e incrocia sulla tabella:

{{frustata}}

- [b]–[/b]: nessun effetto.
- [b]B, frena[/b]: il difensore torna indietro di una casella pagando 2 di resistenza; se non può, è una W.
- [b]S, scarta[/b]: il difensore si sposta di una corsia lontano dall'attaccante, gratis. Verso l'interno in curva può causare sforzo; se la casella è occupata, sperona involontariamente; dalle corsie 1 e 8 finisce contro il muro e si ribalta.
- [b]M, perde velocità[/b]: un dado in meno sulla velocità massima della prossima fase.
- [b]W, ferito[/b]: una ferita all'auriga e in più la perdita di velocità M. Quando ha perso metà delle ferite il modificatore permanente scende di 1, e di nuovo quando gliene resta un terzo; quando le perde tutte crolla e la biga si ribalta.
- [b]G, frusta afferrata[/b]: l'attaccante perde la frusta (niente più frustate né frusta volontaria, ma può ancora sforzare in curva). Se il difensore era senza frusta, la tiene lui.

# Speronamento dei cavalli (9.5)

Si tirano due dadi (+3 se il carro dell'attaccante ha le falci, −3 se è leggero): il risultato sono le ferite al cavallo più vicino all'attaccante. Ogni ferita toglie subito 1 alla velocità della squadra; se la velocità scritta diventa troppo alta si riduce.

{{ferite_cavalli}}

# Il cavallo morto (9.52-9.53)

Quando un cavallo ha perso tutte le caselle cade: la biga è ferma finché non lo si libera, e da quel lato non può essere attaccata. All'inizio della propria fase si tira un dado per ogni cavallo rimasto, si toglie il modificatore e si sottrae il totale dalla velocità scritta: se resta qualcosa, il cavallo è liberato e con quei PM si muove; se il risultato è negativo si riprova il turno dopo. Mentre è ferma la biga difende con modificatore 0 e non frena né schiva.

# Speronamento del carro (9.54-9.56)

L'attaccante tira tre dadi, aggiunge il suo modificatore e toglie quello del difensore:

{{danni_carri}}

Per ogni carro danneggiato si tirano due dadi (+3 se l'avversario ha le falci, −3 se ha il carro leggero) per sapere i danni alla ruota rivolta verso l'avversario; poi si controlla subito se la ruota tiene.

{{ruota}}

# Speronamenti involontari (9.6)

Una sbandata o uno scarto bloccati da un'altra biga diventano uno speronamento involontario. Se sono i cavalli a finire contro un carro, è come se quel carro speronasse i cavalli; se l'attacco viene da una biga ferma proprio davanti (6.74), il proprietario sceglie quale cavallo ferire. Se è il carro a finire contro cavalli o carro, è un normale speronamento con il modificatore dell'involontario ridotto di 3. La biga attaccata può difendersi normalmente. Chi sperona involontariamente non cambia corsia e ha 1 in meno di velocità massima nella fase seguente.
"""],
["8. L'arrivo", """
# Giri e ultimo turno (10)

Quando la prima biga lascia un rettilineo ed entra in curva, si toglie un uovo o un delfino da quella parte della spina: mezzo giro compiuto (10.1). Tolti i tre delfini e due uova si è nell'ultimo rettilineo: la prima biga che lo percorre e toglie l'ultimo uovo rende quel turno l'[b]ultimo turno[/b] della corsa (10.2).

Il traguardo è alla fine di quel rettilineo, prima della curva: non serve affrontare la curva (10.3). Chi lo taglia esce dalla pista e si annotano i PM che gli restavano.

# Classifica (10.4-10.5)

Fra chi arriva nello stesso turno vince chi aveva più PM rimasti; a parità, chi è stato estratto prima nell'ordine del turno. Chi non arriva entro l'ultimo turno è classificato dopo, secondo la distanza dal traguardo.

# Il replay

A fine corsa si può rivedere tutta la gara come una corsa continua, senza pause fra un turno e l'altro: le bighe scorrono insieme, gli attacchi e gli schianti avvengono senza fermare il movimento. Si può accelerare o rallentare.
"""],
["9. Come si vince: velocità e strategia", """
# Perché non si va sempre al massimo

Sul rettilineo andare al massimo non costa niente. Il freno è la [b]curva[/b]: conta la velocità di tutto il turno, non i passi fatti in curva, e tutti i passi scritti vanno spesi. Chi scrive 22 a 10 caselle dalla curva ci entra comunque a 22.

[b]Esempio.[/b] La tua squadra fa 20, il modificatore è +1: puoi scrivere fino a 21. Sei nella corsia 3 (sicura 12) e la curva è a 8 caselle.

- Scrivi 21: entri in curva con 9 punti di sforzo. Paghi 9 di resistenza e tiri tre dadi meno 1: con 9 punti il ribaltamento esce già con 11 o più, quasi una volta su due. Follia.
- Scrivi 14: entri in curva con 2 punti di sforzo e paghi 2 di resistenza. Con 13 o più ai dadi (una volta su quattro) sbandi o peggio; il ribaltamento esce solo con 18.
- Scrivi 7: ti fermi una casella prima della curva, senza rischi; nel turno dopo puoi entrare a 12 nella corsia 3, e finire la curva senza sforzo.
- Oppure ti sposti nella corsia 5 (sicura 17, 1 passo per corsia verso l'esterno): con 17 entri in curva senza sforzo, ma la curva è più lunga di 6 caselle.

La finestra della velocità ti dice, mentre scegli il numero, se entrerai in curva, quanti punti di sforzo avrai e la probabilità di guai e di ribaltamento.

# La geometria della pista

Ogni curva è lunga 6 caselle nella corsia 1, poi 9, 12, 15, 18, 21, 24 e 27 nella corsia 8. Le corsie interne fanno risparmiare molta strada (una curva interna contro una esterna sono 21 caselle, quasi un turno), ma sono lente: 8 e 9. Le corsie centrali (3-5) sono spesso il compromesso migliore: curve a 12-17 con poca strada in più. Le corsie esterne (7-8) si prendono quasi a tutta velocità, ma allungano; e contro il muro una sbandata o uno scarto ti ribaltano.

Tre giri sono sei curve: risparmiare due caselle a curva vale quanto un turno di frusta, senza consumare fiato.

# Il ritmo del turno

- In rettilineo, lontano dalla curva: velocità massima.
- Uno o due turni prima della curva: scegli la velocità perché la mossa finisca appena prima della curva, oppure ci entri sotto la sicura della corsia che vuoi.
- In curva: tieni la velocità sotto la sicura; cambia corsia verso l'esterno se ti serve correre (non serve un nuovo controllo), verso l'interno solo se resti sotto la sicura della corsia nuova.
- All'uscita della curva: di nuovo al massimo, e spostati dove la prossima curva ti conviene.

Poco sforzo in curva si può accettare: 1-3 punti costano poca resistenza e quasi mai fanno danni seri, soprattutto con un buon modificatore. Oltre 5 punti la tabella diventa crudele.

# La resistenza

La resistenza è il tuo budget per tutta la corsa: frusta, curve forzate e frenate la consumano e non torna. Con 40-50 punti puoi permetterti qualche frustata nei rettilinei e qualche curva con 1-2 punti di sforzo. La squadra ideale finisce il fiato tagliando il traguardo. Restare a zero a metà corsa è disastroso: -1 al modificatore, -1 alla velocità ogni turno, niente più frenate e curve solo alla velocità sicura.

Frena il meno possibile: un passo frenato è un passo di resistenza buttato. Meglio scrivere una velocità giusta.

# La frusta

La frusta conviene sul rettilineo, quando la curva è lontana: un dado di passi in più per un dado di resistenza. Non conviene quando porta in curva sopra la sicura: si paga due volte, frusta e sforzo. Ricorda che dopo uno scossone (J) e finché il modificatore è negativo non si può più frustare né sforzare.

# Traffico e posizione

- Chi muove per ultimo nel turno vede dove sono finiti gli altri: l'ordine è a caso, quindi tieni sempre qualche margine.
- Una biga davanti ti blocca: per superarla devi cambiare corsia, e lo scarto di lato costa 3 passi. Non scrivere velocità che ti farebbero finire contro qualcuno.
- La corsia interna in uscita dalla curva è preziosa: chi la tiene costringe gli altri a girare largo.

# Attaccare e difendersi

Ogni attacco costa un passo, e in curva i passi sono contati. Gli attacchi rendono di più:

- [b]frustare l'auriga[/b] con un buon modificatore: le W feriscono, le S possono mandare l'avversario contro il muro (corsie 1 e 8) o in sforzo in curva;
- [b]frustare i cavalli[/b] di chi sta per entrare in curva: è costretto ad aggiungere passi nella sua prossima mossa, magari proprio in curva;
- [b]speronare i cavalli[/b] con il carro pesante (+3): un cavallo morto ferma la biga per un turno o più;
- [b]speronare il carro[/b] solo se il tuo carro è pesante o il suo leggero: con 6 o meno ai dadi si danneggia il tuo.

Nei primi giri attaccare toglie tempo; nell'ultimo giro, accanto a chi ti precede, può decidere la corsa.

Per difendersi, frenare costa 2 di resistenza e una casella; schivare costa passi del turno dopo. Con un buon modificatore si schiva spesso; senza resistenza non si frena più.

# Nel gioco avanzato

- I [b]relitti[/b] restano sulla pista: passarci sopra si paga con un dado di resistenza e un tiro pericoloso. Guarda dove cadono e scegli la corsia per tempo.
- I [b]cavalli in fuga[/b] corrono al massimo e non frenano: non metterti davanti a loro in rettilineo.
- Gli [b]aurighi a piedi[/b] vanno evitati: investirne uno costa un dado di passi.
- I [b]colpi critici[/b] rendono la frustata all'auriga più pericolosa: con un auriga fragile (poche ferite) tieniti lontano dagli avversari aggressivi.

# Dai tornei e dai giocatori esperti

- [b]Ruota danneggiata? Sotto i 14 passi.[/b] Con una ruota danneggiata ogni fase da 14 passi o più, e ogni sforzo in curva, fa controllare la ruota: con 5 danni cede una volta su sei. Meglio correre a 13 finché non si è vicini al traguardo, e niente frusta che porti a 14.
- [b]Il trucco della corsia 1.[/b] Fermarsi appena prima della curva nella corsia interna e attraversarla tutta in un turno a 8: sei caselle e la curva è fatta. Conviene soprattutto alle squadre lente.
- [b]Se non serve, non stare contro il muro.[/b] Nelle corsie 1 e 8 una frustata che fa scartare, o una sbandata, ti manda contro il muro. Nelle corsie 7 e 8 anche la doppia sbandata della tabella dello sforzo è un ribaltamento.
- [b]Frusta i cavalli di chi sta per entrare in curva.[/b] Al turno dopo deve aggiungere passi alla sua velocità e prende la curva troppo forte. Allo stesso modo, se frustano i tuoi vicino a una curva, conviene schivare o frenare.
- [b]La frusta porta in curva lo sforzo.[/b] I passi presi con la frusta contano per la tabella dello sforzo: molti ribaltamenti dei tornei vengono da una frustata data prima di una curva.
- [b]Bighe leggere schivano, bighe pesanti colpiscono.[/b] Nelle finali dei tornei vincono spesso i carri pesanti con le falci, che fanno da guardiani: si mettono di traverso nella corsia giusta e speronano i cavalli di chi passa. Il carro leggero veloce invece evita gli scambi di colpi.
- [b]Lasciarsi passare e colpire.[/b] Quando una biga veloce scappa, chi è dietro può aspettare di essere doppiato o superato e attaccarla mentre passa.

# Nella stagione

Non vince chi vince più corse ma chi ha più sesterzi: scommetti sulla tua biga quando è sana e forte, fai riposare quelle ferite (guariscono di un punto a corsa), spendi l'esperienza per alzare il modificatore dell'auriga (25 punti), che migliora quasi ogni tiro. Un po' di sorveglianza protegge dalle fazioni che ti invidiano.
"""],
["10. Gioco avanzato", """
Il gioco avanzato aggiunge quello che succede quando una biga si ribalta: il carro diventa un relitto, i cavalli corrono da soli trascinando l'auriga, e l'auriga può liberarsi e scappare a piedi. Si aggiungono anche i colpi critici alla frustata.

# Tempo di reazione (11)

Nel gioco da tavolo ognuno ha cinque secondi per cominciare la mossa. Nella versione digitale il commissario è il computer: per non far aspettare il tavolo si può usare «Finisci la mossa col computer» o «Decidi tu al suo posto».

# Dove cade il relitto (12)

Quando una biga si ribalta, cavalli e carro si separano. Il carro vola e atterra alla fine della fase di chi sta muovendo: si tirano due dadi.

{{relitto}}

Se il relitto finirebbe fuori pista sbatte sul muro e resta nella corsia del bordo (12.3). Se cade su una biga, le dà uno speronamento senza modificatori (contro cavalli o carro) che si può schivare o evitare frenando; chi resta nella casella del relitto deve passarci sopra all'inizio della sua mossa (12.4).

# Colpi critici (13)

Ogni volta che una frustata all'auriga dà W, oltre agli effetti normali il difensore tira due dadi:

{{critici}}

# Passare sopra un relitto (14)

Un relitto occupa la sua casella. Ci si può passare sopra per scelta o perché non c'è altra via, al costo normale: conviene pagare un dado di resistenza per prepararsi al salto. Superata la casella si tirano tre dadi meno il modificatore, aggiungendo 1 per ogni punto di resistenza non pagato. Chi non ha PM per superare il relitto si ribalta.

{{sul_relitto}}

# Cavalli in fuga (15)

La squadra di una biga ribaltata finisce la sua mossa e da quel momento corre da sola, quando esce il suo colore. Cambia corsia solo per evitare ostacoli o schivare, va sempre alla velocità massima, non frena, non frusta, non attacca e prende le curve a qualsiasi velocità. Si può attaccare solo la squadra; se un cavallo muore, la squadra resta ferma e diventa un ostacolo (chi ci passa sopra aggiunge 3 al tiro).

# Aurighi trascinati (16)

Quando la biga si ribalta, l'auriga resta legato alle redini e viene trascinato dietro i cavalli. Alla fine della fase può provare a tagliare le redini: due dadi meno il modificatore; se il risultato non supera le ferite che gli restano, è libero, ma viene comunque trascinato per tante caselle quanto il tiro (16.2). Alla fine di ogni fase in cui è trascinato subisce metà di un dado di ferite (arrotondato per eccesso); quando le perde tutte muore (16.3). Un trascinato che taglia il traguardo vivo vale come arrivato (16.4). Può essere speronato solo dai cavalli di un avversario che entrano nella sua casella: niente difesa, modificatore 0, il tiro della tabella delle ruote diventa il doppio delle ferite (16.5). Se i cavalli lo trascinano sopra un relitto muore (16.6). Chi viene tirato giù da un colpo critico è trascinato dietro il carro vuoto, e i cavalli in quel caso controllano ancora lo sforzo in curva (16.7).

# Di corsa al riparo (17)

L'auriga liberato è a piedi. Alla fine di ogni turno si muove di una casella ogni due ferite rimaste (per eccesso), in qualsiasi direzione ma non in diagonale. Dalle corsie 1 e 8 può arrampicarsi sul muro: per ogni casella percorsa lungo il muro tira un dado e con un pari è in salvo, sulla spina o fra il pubblico. Una biga che lo investe perde un dado di PM e l'auriga muore. Gli aurighi a piedi non attaccano e non possono essere attaccati; più di uno può stare nella stessa casella.
"""],
["11. La campagna", """
Una stagione di [b]dieci corse[/b]. Non vince chi vince più corse, ma chi alla fine ha più sesterzi: conta far rendere la scuderia e scommettere bene.

# La scuderia (20.1)

Ogni fazione parte con [b]10.000 sesterzi[/b] e [b]cinque bighe[/b] (auriga, carro, squadra) preparate come nel gioco base, con i 4 punti di preparazione. Le parti non si scambiano fra una biga e l'altra.

# Prima di ogni corsa (20.2-20.3)

- si spende in segreto: cavalli, aurighi e carri nuovi, colpi bassi e sorveglianza;
- ogni fazione sceglie quale biga schierare (una sola in questa versione) e le corsie sono tirate a caso; si può anche saltare una corsa;
- si scommette; la corsa si corre con tutte le regole del gioco avanzato;
- si pagano le vincite, si curano le ferite e si assegna l'esperienza.

# Comprare (21)

Un cavallo nuovo si compra solo per sostituirne uno morto, spendendo un multiplo di 500 sesterzi fra 500 e 4.000: si tirano due dadi e la tabella dà la velocità. La squadra perde un dado di resistenza e non torna mai al valore di prima (21.43).

{{cavallo_nuovo}}

Un auriga nuovo sostituisce solo uno morto o ferito: 1.500 sesterzi con modificatore 0, 2.500 con +1, 4.000 con +2; la squadra che guida perde un dado di resistenza (21.5). Un carro nuovo costa 500 sesterzi e sostituisce uno distrutto dello stesso tipo (21.6). Non si va mai in rosso (21.3).

# Ferite e riparazioni (22)

Dopo ogni corsa aurighi e cavalli recuperano un punto di ferita. Gli effetti di droghe e corruzione spariscono. Il carro che ha finito con entrambe le ruote viene riparato del tutto; quello distrutto è perso. Normalmente gareggia solo chi è sano; se non ci sono bighe sane si schiera la meno ferita.

# Esperienza (23)

I primi quattro guadagnano punti esperienza, sia l'auriga sia la squadra, con un bonus se il distacco dalla biga dietro è di 6 o più caselle, e un altro se è di 11 o più (anche quando dietro non c'è nessuno).

{{esperienza}}

Con 25 punti l'auriga guadagna +1 al modificatore (le ferite non crescono). Con 10 punti la squadra aumenta di 1 la velocità di un cavallo (massimo 10, e nessuno oltre 8 finché tutti non sono almeno 6), oppure guadagna due dadi di resistenza.

# Colpi bassi (24)

Contro una fazione rivale, prima della corsa e in segreto:

- [b]Corruzione[/b] dell'auriga, per non attaccare chi paga o per rallentare: se la somma netta (tolta la sorveglianza) è almeno 500, si tira un dado e la corruzione riesce se il dado per 500 non supera la somma; il rallentamento è di 1 ogni 500 sesterzi, fino a 3.000.
- [b]Droga[/b] ai cavalli, da 500 sesterzi: ogni 500 oltre la sorveglianza è una ferita, solo per quella corsa.
- [b]Sabotaggio[/b] del carro, da 1.000 sesterzi: riesce se il dado per 100 non supera la differenza; due danni a una ruota, più uno ogni altri 1.000. Il danno è permanente.

# Sorveglianza (25)

Si paga a ogni corsa, separatamente contro corruzione, droga e sabotaggio. Non protegge del tutto: rende i colpi bassi più cari. Vale contro tutti i tentativi della stessa corsa.

# Scommesse (26)

Tutti devono scommettere a ogni corsa, a multipli di 100, prima di tutto sulla propria fazione; sulle altre si può puntare in tutto al massimo quanto sulla propria. La quota di una fazione è il totale scommesso sulla corsa diviso il totale puntato su di lei, arrotondato per difetto. Paga solo la vincitrice: la puntata per la quota. Se il banco non basta, chi riceve meno viene pagato per ultimo e ci rimette; il denaro non vinto va ai cambiavalute. Alla fine del primo e del secondo giro si può puntare ancora, al massimo quanto puntato prima sulla stessa fazione, alla stessa quota.
"""],
["12. Regole facoltative", """
Pubblicate sulla rivista The General (Avalon Hill); si accendono nella preparazione della corsa.

# Partenza con due dadi

Nel primo turno lo spunto da fermi si calcola con due dadi meno il modificatore dell'auriga invece che con un dado: gli aurighi bravi partono meglio.

# La frusta si decide scrivendo la velocità

Chi vuole frustare i cavalli lo dichiara insieme alla velocità (la «S» sul registro), non all'inizio della propria fase: non si può più aspettare di vedere come si muovono gli altri.

# Pioggia e fango

Prima della corsa si tira un dado: con 1 piove, e con un altro 1 la pista è già fangosa. Dal secondo turno, ogni due turni, con un 1 smette di piovere. Con la pioggia la squadra va più piano di 1 e lo sforzo in curva è più rischioso (+3 al tiro con il carro leggero, +2 normale, +1 pesante); con il fango la squadra va più piano di 2, le velocità sicure in curva scendono di 3, il tiro di sforzo prende un altro +1 e gli aurighi a piedi si muovono di una casella ogni tre ferite. La polvere negli occhi non funziona sul bagnato.

# Colpi critici ai cavalli

Ogni volta che un attacco ferisce un cavallo, l'attaccante tira due dadi: 9 = una ferita in più, 10 = due, 11 = tre, 12 = il cavallo muore.

# Carcasse dei cavalli

Il cavallo morto liberato dalle redini resta sulla pista come ostacolo, da superare come un relitto.

# Biga su misura (32 punti)

Invece dei 4 punti di preparazione si hanno 32 punti da spendere voce per voce: ogni cavallo costa la sua velocità meno 1 (il quarto non può superare il primo); il modificatore +1, +2, +3 costa 5, 10, 15; le ferite dell'auriga da 2 a 12 costano da 0 a 5; ogni ruota da 2 a 10 caselle costa da 0 a 4; la resistenza da 20 a 80 costa 1 punto ogni 5; la frusta normale 2, quella lunga 4 (+2 al fattore di frustata). Le falci su una ruota costano 4 (+2 ai danni che infliggono), su entrambe 7; le falci lunghe 6 o 11 (+4). Le falci su un solo lato sbilanciano il carro: +2 allo sforzo in curva e −1 al controllo della ruota. Ci sono quattro modelli pronti: Zoccoli lampo, Lunga durata, Tuttofare e Piè di tuono.

# Armi

Con la biga su misura si possono comprare armi da usare una volta, al posto di un attacco, contro un auriga accanto:

- [b]Polvere negli occhi[/b] (1 punto): l'attaccante tira due dadi più il modificatore e deve fare almeno 10; poi il difensore tira due dadi più il suo modificatore:

{{polvere}}

- [b]Coltello[/b] (2 punti), lanciabile fino a qualche casella di distanza: tanti dadi quanta la distanza meno il modificatore, deve fare 3 o meno; poi il difensore tira due dadi più il modificatore:

{{coltello}}

- [b]Lancia[/b] (4 punti, costa 2 PM): due dadi più il modificatore, almeno 10 per colpire; poi due dadi senza modifiche: 6 o meno ferita grave, 7-9 leggera, 10 o più auriga ucciso.
"""],
["13. Questa versione digitale", """
# Modi di gioco

- [b]Corsa su questo schermo[/b]: tutti allo stesso schermo; per ogni fazione si sceglie chi la guida: questo schermo, il computer, un telefono, un giocatore online, oppure nessuno.
- [b]TV e telefoni[/b]: lo schermo grande è il tavolo, in 2D o in 3D; ognuno inquadra il codice QR con il telefono, scrive il nome e prende una biga. Sul telefono non c'è la pista, solo le decisioni e il registro.
- [b]Corsa online[/b]: si apre una stanza con un codice di quattro lettere e gli altri entrano dal loro computer; la corsa viene salvata e si può riprendere.
- [b]Stagione[/b]: la campagna di dieci corse.
- [b]Tutorial[/b]: una corsa guidata passo per passo.

# Comandi

Le decisioni sono nel pannello a destra: velocità con − e + (sotto, in verde, arancio o rosso, che cosa succede in curva con quel numero), frusta sì o no, poi il movimento. Le caselle azzurrine sono tutte quelle che la biga raggiunge nel turno: passandoci sopra con il mouse compare la [b]rotta d'oro[/b] con i passi che costa e l'avviso di sforzo; un clic e la biga ci va da sola, passo per passo (se qualcosa la ferma, come una sbandata, si torna a scegliere). Con il dito: un tocco mostra la rotta, il secondo la conferma. Le caselle colorate accanto alla biga sono i singoli passi. Gli attacchi compaiono come pulsanti con il colore del bersaglio. Sul telefono ci sono i pulsanti «il più avanti possibile in una corsia». Toccando una biga si vede il suo registro.

Per spostare la vista si trascina con un dito (o con il mouse), si pizzica con due dita (o si usa la rotella) per lo zoom e si ruota con due dita. Nella vista 3D il trascinamento fa girare la camera intorno al Circo. Il pulsante «Vista» passa da 2D a 3D e viceversa.

# Il computer

Le fazioni del computer hanno ognuna un carattere: più aggressivo o più prudente, squadre veloci o resistenti. Pianificano la mossa guardando la curva successiva, il rischio della tabella dello sforzo e la resistenza da conservare fino al traguardo, e attaccano soprattutto negli ultimi giri, come consigliano gli articoli del General.

# Salvataggi

La corsa si salva da sola a ogni mossa: dal menu «Riprendi la corsa salvata». Le corse online e le stagioni sono salvate anche in rete.
"""],
]
