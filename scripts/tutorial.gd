class_name Tutorial
extends CanvasLayer
## La prima corsa guidata: tu guidi la Russata contro due bighe del computer, con le regole base.
## Un riquadro di pergamena spiega ogni passo nel momento in cui serve: prima della corsa (registro, pista,
## segnalini), poi alla prima velocità, alla frusta, al primo movimento, ai cambi di corsia, alle curve,
## alla prima tabella, agli attacchi, alle difese, ai giri e all'arrivo. Finché un messaggio «da leggere»
## è aperto la corsa si ferma (anche le bighe del computer aspettano).

var main
const MIA := "russata"
var coda := []              # messaggi in attesa: {t, testo, blocca}
var aperto := {}            # messaggio mostrato
var visto := {}             # argomenti già spiegati
var pannello: PanelContainer
var lab_titolo: Label
var lab_testo: RichTextLabel
var bt_ok: Button
var bt_regole: Button
var lab_passo: Label
var n_msg := 0

func _ready() -> void:
	layer = 5
	pannello = PanelContainer.new()
	pannello.add_theme_stylebox_override("panel", Tema.box(Tema.PERGAMENA, Tema.ORO, 4, 14))
	pannello.position = Vector2(18, 78)
	pannello.custom_minimum_size = Vector2(560, 0)
	pannello.visible = false
	var radice := Control.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if main and main.theme:
		radice.theme = main.theme
	add_child(radice)
	radice.add_child(pannello)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pannello.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	lab_titolo = Tema.etichetta("", 26, Tema.PORPORA, Tema.titolo(), false, 400)
	lab_titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lab_titolo)
	lab_passo = Tema.etichetta("", 18, Tema.BRONZO, Tema.testo(), false, 120)
	lab_passo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(lab_passo)
	lab_testo = RichTextLabel.new()
	lab_testo.bbcode_enabled = true
	lab_testo.fit_content = true
	lab_testo.scroll_active = false
	lab_testo.custom_minimum_size.x = 530
	lab_testo.add_theme_font_override("normal_font", Tema.lungo())
	var b := FontVariation.new()
	b.base_font = Tema.lungo()
	b.variation_embolden = 0.9
	lab_testo.add_theme_font_override("bold_font", b)
	lab_testo.add_theme_font_size_override("normal_font_size", 23)
	lab_testo.add_theme_font_size_override("bold_font_size", 23)
	lab_testo.add_theme_color_override("default_color", Tema.INCHIOSTRO)
	v.add_child(lab_testo)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	v.add_child(hb)
	bt_regole = Tema.pulsante("Leggi la regola", 20, 200)
	hb.add_child(bt_regole)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	bt_ok = Tema.pulsante("Ho capito", 22, 200)
	bt_ok.pressed.connect(_chiudi)
	hb.add_child(bt_ok)

func _process(_d: float) -> void:
	if main == null or not is_instance_valid(main) or main.schermo != "corsa" or main.m == null:
		queue_free()

## Il tutorial mette in pausa tutte le fazioni finché c'è un messaggio da leggere.
func controlla(_f: String) -> String:
	if _blocca():
		return "tutorial"
	return ""

func _blocca() -> bool:
	if not aperto.is_empty() and aperto.blocca:
		return true
	for x in coda:
		if x.blocca:
			return true
	return false

func di(id: String, titolo: String, testo: String, blocca := true, regola := "") -> void:
	if visto.has(id):
		return
	visto[id] = true
	coda.append({"t": titolo, "testo": testo, "blocca": blocca, "regola": regola})
	if aperto.is_empty():
		_prossimo()

func _prossimo() -> void:
	if coda.is_empty():
		aperto = {}
		pannello.visible = false
		return
	aperto = coda.pop_front()
	n_msg += 1
	lab_titolo.text = aperto.t
	lab_testo.text = aperto.testo
	lab_passo.text = "Lezione %d" % n_msg
	bt_ok.text = "Avanti" if not coda.is_empty() else ("Ho capito" if aperto.blocca else "Chiudi")
	bt_regole.visible = aperto.regola != ""
	for c in bt_regole.pressed.get_connections():
		bt_regole.pressed.disconnect(c.callable)
	var reg: String = aperto.regola
	bt_regole.pressed.connect(func(): _apri_regola(reg))
	pannello.visible = true
	pannello.reset_size()

func _chiudi() -> void:
	var era_bloccante: bool = not aperto.is_empty() and aperto.blocca
	_prossimo()
	if era_bloccante and not _blocca():
		main._richiesta_mostrata = "?"
		main._mostra_richiesta(true)

func _apri_regola(nome: String) -> void:
	var r = Regolamento.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	cl.add_child(r)
	r.tree_exited.connect(cl.queue_free)
	r.apri_capitolo.call_deferred(nome)

# ------------------------------------------------------------------ le lezioni

func inizia() -> void:
	var b: Dictionary = main.m.biga(MIA)
	di("benvenuto", "Benvenuto nel Circo Massimo",
		"Oggi guidi la biga [b]rossa della Russata[/b] contro due bighe del computer: l'Albata (bianca) e la Prasina (verde). Si usano le regole del gioco base: chi si ribalta è fuori. Vince chi completa per primo [b]tre giri[/b] della pista.\n\nTi spiegherò ogni cosa quando serve. Quando leggi «Ho capito» la corsa riprende.")
	di("registro", "Il registro della tua biga",
		"A destra c'è il [b]registro[/b]. Il tuo auriga ha modificatore [b]%+d[/b]: si aggiunge a quasi tutti i tiri. Può sopportare %d ferite. Il carro è leggero (fa meno danni speronando), le ruote reggono 10 danni ciascuna. I quattro cavalli valgono %s: sommati fanno la [b]velocità della squadra[/b], %d. La [b]resistenza[/b] è %d: è il fiato dei cavalli, non si recupera e serve per la frusta, per le curve prese troppo forte e per frenare." %
		[int(b.dm), int(b.ferite_max), "-".join(b.cavalli.map(func(c): return str(c.v))), main.m.vel_squadra(b), int(b.res)], true, "Preparare")
	di("pista", "La pista",
		"La pista ha [b]8 corsie[/b]: la 1 è la più interna, accanto alla spina. Nelle curve ogni corsia ha una [b]velocità sicura[/b], scritta sulle caselle all'ingresso e all'uscita: 8 nella corsia 1, poi 9, 12, 15, 17, 20, 24, 28 nella corsia 8. Dentro si fa meno strada, ma bisogna rallentare.\n\nSulla spina ci sono tre [b]uova[/b] e tre [b]delfini[/b]: ogni mezzo giro se ne toglie uno. Puoi spostare la vista trascinando, ingrandire con la rotella o pizzicando, e ruotare con due dita.", true, "Il movimento")

func richiesta(q: Dictionary, f: String) -> void:
	if f != MIA:
		return
	var b: Dictionary = main.m.biga(MIA)
	var P = main.m.P
	match q.tipo:
		"velocita":
			if main.m.st.turno == 1:
				var cons := ""
				if main.ia:
					cons = " Il computer al tuo posto scriverebbe [b]%d[/b]." % main.ia.velocita(b)
				di("velocita1", "Scrivi la velocità",
					"All'inizio di ogni turno tutti scrivono in segreto la [b]velocità[/b]: sono i passi (punti movimento) che la biga dovrà usare tutti nella sua mossa. Il massimo è velocità della squadra più modificatore.\n\nNel primo turno si parte da fermi: al momento di muovere si toglie un dado. La prima curva è lontana, quindi conviene andare forte.%s Usa − e + e poi conferma." % cons, false, "Il turno")
			else:
				var dc: int = P.alla_curva(b.sq)
				var sic: int = Dati.SICURE[P.corsia(b.sq) - 1]
				if dc > 0 and dc <= 22:
					var vm: int = main.m.vel_massima(b)
					var p_max := vm - sic
					var testo := "La curva è a [b]%d caselle[/b] e nella tua corsia (%d) la velocità sicura è [b]%d[/b]. Ecco perché non si va sempre al massimo: in curva conta la velocità di [b]tutto il turno[/b], e i passi scritti vanno spesi tutti.\n\n" % [dc, P.corsia(b.sq), sic]
					if p_max > 0 and vm >= dc:
						var pr: Vector2 = main._prob_sforzo(p_max, int(b.cdm))
						testo += "Se scrivi il massimo, %d, entri in curva con [b]%d punti di sforzo[/b]: paghi %d di resistenza e hai il %d%% di guai e il %d%% di ribaltarti.\n\n" % [vm, p_max, p_max, int(round(pr.x * 100)), int(round(pr.y * 100))]
					testo += "Le scelte buone: fermarti appena prima della curva (scrivi meno di %d) ed entrarci piano nel turno dopo, entrare sotto %d, oppure spostarti verso l'esterno dove la curva è più veloce ma più lunga. Nella finestra, mentre cambi il numero, ti dico in verde, arancio o rosso che cosa succede." % [dc, sic]
					di("curva", "Perché non andare sempre al massimo", testo, true, "Come si vince")
				elif main.m.st.turno == 3:
					di("resistenza", "Gestire il fiato",
						"La tua resistenza ora è [b]%d[/b]. La squadra ideale arriva al traguardo con l'ultimo punto di fiato. Se scende a zero niente più frusta né frenate, la velocità cala di 1 ogni turno e le curve vanno prese esattamente alla velocità sicura, pena il ribaltamento." % int(b.res), false, "La resistenza")
		"sforzo":
			di("frusta", "La frusta",
				"Prima di muovere puoi [b]frustare i cavalli[/b]: tiri un dado e aggiungi quel numero ai passi di questo turno, pagando altrettanta resistenza. Serve per sorpassare o per arrivare prima a una buona posizione, ma consuma il fiato e, in curva, aumenta lo sforzo. Ora hai %d di resistenza." % int(b.res), false, "Il movimento")
		"passo":
			var opz: Array = main.m.opzioni_passo(b)
			if not visto.has("passo"):
				di("passo", "Muovere la biga",
					"Ora muovi la biga. Le caselle [b]azzurrine[/b] sono tutte quelle che raggiungi in questo turno: passaci sopra con il mouse e vedi la [b]rotta d'oro[/b] con i passi che costa (e l'avviso se ti porta in sforzo). Un clic e la biga ci va da sola. Con il dito: un tocco per vedere la rotta, il secondo per partire. Le caselle colorate vicine sono i singoli passi.\n\n- Avanti nella stessa corsia: 1 passo.\n- Verso l'esterno: 1 passo (avanti e di lato).\n- Verso la spina: 2 passi.\n- Frenare: consuma un passo e un punto di resistenza.\n\nDevi usare [b]tutti[/b] i passi scritti. Le corsie interne fanno risparmiare strada, ma in curva sono più lente.", false, "Il movimento")
				return
			for o in opz:
				if o.k == "attacco" and not visto.has("attacco"):
					di("attacco", "Puoi attaccare!",
						"Il tuo carro è accanto a un avversario: compaiono i pulsanti degli [b]attacchi[/b], ognuno costa un passo.\n\n- Accanto ai suoi [b]cavalli[/b]: frustarli (perdono fiato e sono costretti ad accelerare) o speronarli (ferite ai cavalli).\n- Accanto al suo [b]carro[/b]: frustare l'auriga (tabella delle frustate) o speronare il carro (danni alle ruote).\n\nIl difensore può tenere, frenare o schivare se vince un tiro di dadi. Attaccare costa passi: a volte conviene solo correre.", false, "Il combattimento")
					return
			if P.alla_curva(b.sq) == 0 and not visto.has("in_curva"):
				di("in_curva", "In curva",
					"Sei in curva. Spostarti verso la spina qui ti porta in una corsia con velocità sicura più bassa: se la superi devi rifare il controllo dello sforzo. Spostarti verso l'esterno invece non comporta nuovi controlli.", false, "Curve e ribaltamenti")
		"difesa":
			di("difesa", "Ti attaccano!",
				"Un avversario ti attacca. Puoi [b]tenere[/b] e subire, [b]frenare[/b] (2 di resistenza, indietro di una casella) o [b]schivare[/b] spostandoti di corsia (i passi si tolgono dalla tua prossima mossa). Per frenare o schivare serve vincere un tiro: due dadi più il modificatore, contro l'attaccante.", false, "Il combattimento")

func eventi(ev: Array) -> void:
	for e in ev:
		match e.k:
			"attiva":
				if e.f != MIA and main.m.st.turno == 1:
					di("ordine", "L'ordine di movimento",
						"Le bighe muovono una alla volta, in un ordine estratto a caso a ogni turno: lo vedi in alto, con il colore che muove evidenziato. Ora muove %s. Chi muove dopo vede dove sono finiti gli altri: è un vantaggio." % Dati.NOMI_FAZIONI[e.f], false)
			"tabella":
				if not visto.has("tabella"):
					di("tabella", "Le tabelle",
						"Quando serve una tabella, sale dal fondo dello schermo: le righe scorrono e si fermano sul [b]tiro uscito[/b], la colonna giusta è evidenziata e l'esito è cerchiato. Poi la tabella scende di nuovo. Nella cronaca in basso trovi sempre il racconto di cosa è successo.", false)
			"segnalino":
				di("segnalino", "Mezzo giro",
					"La prima biga è entrata in curva: si toglie un segnalino dalla spina. Tre delfini e tre uova sono i sei mezzi giri: quando la prima biga toglie l'ultimo uovo inizia l'[b]ultimo turno[/b], e vince chi taglia il traguardo con più passi avanzati.", false, "L'arrivo")
			"sforzo":
				if e.get("f", "") == MIA:
					di("sforzo_mio", "Sforzo in curva",
						"Sei entrato in curva troppo veloce: tre dadi meno il modificatore, incrociati con i punti di sforzo (velocità meno velocità sicura). Più punti, più rischi.", false, "Curve e ribaltamenti")
			"ribalta":
				di("ribalta", "Una biga si ribalta",
					"Una biga si è ribaltata. Nel gioco base esce dalla corsa; nel gioco avanzato il carro resta sulla pista come relitto, i cavalli corrono da soli e l'auriga viene trascinato.", false, "Gioco avanzato")
			"arrivo":
				if e.get("f", "") == MIA:
					di("fine", "Al traguardo!",
						"Hai finito la tua prima corsa. Ora puoi rivederla con il replay continuo, leggere il regolamento completo, oppure provare una corsa con le regole avanzate, otto bighe o una stagione intera.", false, "Il gioco in breve")
