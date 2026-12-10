class_name Motore
extends RefCounted
## Il regolamento di Circus Maximus (2a edizione) come macchina a stati, senza interfaccia.
## Lo stato è un Dictionary che si salva in JSON. Quando serve una decisione il motore si ferma e lascia una
## «richiesta» (st.richiesta); chi gioca (schermo, telefono, ospite online o computer) risponde con rispondi().
## Tutti i dadi vengono da un generatore con seme salvato nello stato: la stessa partita si può rigiocare.

const VERSIONE := 1

var st: Dictionary = {}
var P: Pista

func _init(stato := {}) -> void:
	P = Pista.carica()
	st = stato

# ============================================================== creazione

## opzioni: livello ("base" | "avanzato"), accelerazione2 (prima mossa con 2 dadi meno il modificatore),
## sforzo_scritto, meteo, critici_cavalli, carcasse, specifiche (32 punti), armi, tempo_reazione.
## bighe: Array di {f: fazione, nome: auriga, giocatore: posto}
static func nuova(opzioni: Dictionary, bighe: Array, seme: int) -> Motore:
	var m := Motore.new()
	m.st = {
		"versione": VERSIONE, "opzioni": opzioni.duplicate(true), "rng": (seme & 0x7fffffff) | 1,
		"turno": 0, "fase": "preparazione", "ordine": [], "ordine_i": 0, "attiva": "",
		"bighe": [], "relitti": [], "segnalini": {"delfini": 3, "uova": 3}, "turno_finale": false,
		"arrivi": [], "cronaca": [], "eventi": [], "richiesta": {}, "meteo": "sereno", "pioggia_curve": 0,
		"classifica": [], "finita": false, "replay": [], "estratti": [],
	}
	var corsie_libere := [1, 2, 3, 4, 5, 6, 7, 8]
	m._mescola(corsie_libere)
	for i in bighe.size():
		var d: Dictionary = bighe[i]
		var L: int = corsie_libere[i % 8]
		var b := {
			"f": d.f, "nome": d.get("nome", ""), "giocatore": d.get("giocatore", 0), "corsia_partenza": L,
			"dm": 0, "cdm": 0, "ferite_max": 6, "ferite": 0, "frusta": true, "frusta_lunga": false, "carro": 1,
			"ruote": [0, 0], "ruote_max": [10, 10], "falci": "", "cavalli": [], "res_max": 40, "res": 40,
			"stato": "corre", "auriga": "carro", "sq": -1, "s_tot": 0.0, "carro_presente": true,
			"scritta": 0, "sforzo_s": false, "mf_tot": 0, "mf": 0, "mf_usati": 0, "extra_prossimo": 0,
			"extra_facoltativo": 0, "meno_prossimo": 0, "calo": 0, "esaurita": false, "niente_sforzo_fino": 0,
			"niente_interno": false, "pagato_curva": 0, "curva_min": 99, "attacchi_da": [], "cavallo_a_terra": false,
			"braccio": false, "occhio": 0, "armi": {}, "lancia_usata_turno": 0, "corrotto_vel": 0, "non_attacca": [],
			"sul_relitto": {}, "app_sq": -1, "app_turno": 0, "percorso_flip": [], "flip_sq": -1, "trascinato_tentato": true,
			"preparata": false, "mosso": false, "velocita_corrente": 0, "arrivo": {}, "uccise": 0,
			"punti": {}, "dm_base": 0, "spinto_da_curva": false,
		}
		# auriga e squadra già pronti (campagna) oppure da preparare
		if d.has("scheda"):
			m._applica_scheda(b, d.scheda)
			b.preparata = true
		var g: Array = m.P.griglia[L]
		b.sq = g[1]                       # la squadra nella casella davanti a «Lane»
		b.s_tot = m.P.mezzo(b.sq)
		m.st.bighe.append(b)
	m._log("Le bighe si allineano alla partenza.")
	m._evento({"k": "schieramento"})
	m.avanza()
	return m

func _applica_scheda(b: Dictionary, s: Dictionary) -> void:
	b.dm = int(s.dm); b.cdm = int(s.dm); b.dm_base = int(s.dm)
	b.ferite_max = int(s.ferite_max); b.ferite = int(s.get("ferite", 0))
	b.carro = int(s.carro)
	b.cavalli = []
	for v in s.cavalli:
		if v is Dictionary:
			b.cavalli.append({"v": int(v.v), "persi": int(v.get("persi", 0)), "morto": false, "via": false})
		else:
			b.cavalli.append({"v": int(v), "persi": 0, "morto": false, "via": false})
	b.res_max = int(s.res); b.res = int(s.res)
	b.ruote = s.get("ruote", [0, 0]).duplicate()
	b.ruote_max = s.get("ruote_max", [10, 10]).duplicate()
	b.frusta = bool(s.get("frusta", true)); b.frusta_lunga = bool(s.get("frusta_lunga", false))
	b.falci = str(s.get("falci", ""))
	b.armi = s.get("armi", {}).duplicate()
	b.corrotto_vel = int(s.get("corrotto_vel", 0))
	b.non_attacca = s.get("non_attacca", []).duplicate()
	b.punti = s.get("punti", {}).duplicate()
	if s.has("droga"):
		b.droga = s.droga.duplicate()
	if s.has("sabotaggio"):
		b.sabotaggio = s.sabotaggio.duplicate()

# ============================================================== dadi e cronaca

func _rnd() -> int:
	var x: int = st.rng
	x ^= (x << 13) & 0xffffffff
	x ^= (x >> 17)
	x ^= (x << 5) & 0xffffffff
	x &= 0xffffffff
	if x == 0:
		x = 2463534242
	st.rng = x
	return x

func d6() -> int:
	return int(_rnd() % 6) + 1

func dadi(n: int, motivo := "", f := "") -> Array:
	var r := []
	for i in n:
		r.append(d6())
	_evento({"k": "dadi", "v": r, "motivo": motivo, "f": f})
	return r

static func somma(a: Array) -> int:
	var t := 0
	for x in a:
		t += int(x)
	return t

func _mescola(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := int(_rnd() % (i + 1))
		var t = a[i]; a[i] = a[j]; a[j] = t

func _log(t: String) -> void:
	st.cronaca.append(t)
	if st.cronaca.size() > 400:
		st.cronaca = st.cronaca.slice(st.cronaca.size() - 400)
	_evento({"k": "cronaca", "t": t})

func _evento(e: Dictionary) -> void:
	st.eventi.append(e)
	if e.k == "muovi":
		st.replay.append({"t": st.turno, "f": e.f, "sq": e.a})

## Un tiro su una tabella: l'interfaccia la mostra con le righe che scorrono fino al risultato.
func _tabella(t: String, tiro: int, colonna: int, f: String) -> void:
	_evento({"k": "tabella", "t": t, "v": tiro, "c": colonna, "f": f})

## Per la tabella dei danni alla ruota: un tiro che dà quei danni (i danni arrivano già calcolati).
static func _tiro_ruota(p: int) -> int:
	return [0, 2, 6, 8, 10, 12, 13, 14, 15][clampi(p, 1, 8)]

func preleva_eventi() -> Array:
	var e: Array = st.eventi
	st.eventi = []
	return e

# ============================================================== bighe: lettura

func biga(f: String) -> Dictionary:
	for b in st.bighe:
		if b.f == f:
			return b
	return {}

func nome(b: Dictionary) -> String:
	var n: String = Dati.NOMI_FAZIONI.get(b.f, b.f)
	return n + (" (" + b.nome + ")" if b.nome != "" else "")

func vel_squadra(b: Dictionary) -> int:
	var t := 0
	for c in b.cavalli:
		if not c.morto and not c.via:
			t += maxi(0, int(c.v) - int(c.persi))
	t -= int(b.calo) + int(b.corrotto_vel)
	if st.meteo == "pioggia":
		t -= 1
	elif st.meteo == "fango":
		t -= 2
	return maxi(0, t)

## Velocità massima scrivibile per il turno: squadra + modificatore attuale (6.12).
func vel_massima(b: Dictionary) -> int:
	return maxi(0, vel_squadra(b) + int(b.cdm))

func cavalli_vivi(b: Dictionary) -> int:
	var n := 0
	for c in b.cavalli:
		if not c.morto and not c.via:
			n += 1
	return n

func ferite_rimaste(b: Dictionary) -> int:
	return int(b.ferite_max) - int(b.ferite)

func carro_sq(b: Dictionary) -> int:
	if b.stato == "corre" or (b.stato == "libera" and b.carro_presente):
		return dietro(b.sq, float(b.s_tot))
	return -1

## Casella dietro a sq per una biga che è a s_tot: appena uscita dalla griglia il carro è ancora sul grigio.
func dietro(sq: int, s_tot: float) -> int:
	if sq < 0:
		return -1
	if s_tot < 0.5 and not P.in_griglia(sq):
		var L := P.corsia(sq)
		if P.corsie[L][0] == sq:
			return P.griglia[L].back()
	return P.indietro(sq)

func in_gara(b: Dictionary) -> bool:
	return b.stato == "corre" or b.stato == "libera"

## Chi occupa le caselle: id -> {t: squadra|carro|trascinato, f}. Relitti e aurighi a piedi a parte.
func occupazione(salta := "") -> Dictionary:
	var o := {}
	for b in st.bighe:
		if b.f == salta or not in_gara(b) or b.sq < 0:
			continue
		o[b.sq] = {"t": "squadra", "f": b.f}
		var c := carro_sq(b)
		if c >= 0:
			o[c] = {"t": "carro", "f": b.f}
		elif b.stato == "libera" and b.auriga == "trascinato":
			var d := P.indietro(b.sq)
			if d >= 0:
				o[d] = {"t": "trascinato", "f": b.f}
	return o

func relitto_in(sq: int) -> Dictionary:
	for r in st.relitti:
		if int(r.sq) == sq:
			return r
	return {}

func appiedati_in(sq: int) -> Array:
	var a := []
	for b in st.bighe:
		if b.auriga == "appiedato" and int(b.app_sq) == sq:
			a.append(b)
	return a

func libera(sq: int, f := "") -> bool:
	if sq < 0:
		return false
	return not occupazione(f).has(sq)

# ============================================================== flusso del gioco

func avanza() -> void:
	var giri := 0
	while st.richiesta.is_empty() and not st.finita and giri < 5000:
		giri += 1
		match st.fase:
			"preparazione":
				_fase_preparazione()
			"velocita":
				_fase_velocita()
			"movimento":
				_fase_movimento()
			"fine_turno":
				_fine_turno()

func _attive() -> Array:
	var a := []
	for b in st.bighe:
		if in_gara(b):
			a.append(b)
	return a

func _fase_preparazione() -> void:
	var attese := []
	for b in st.bighe:
		if not b.preparata:
			attese.append(b.f)
	if attese.size() > 0:
		st.richiesta = {"tipo": "preparazione", "attese": attese, "specifiche": bool(st.opzioni.get("specifiche", false))}
		return
	# meteo (facoltativo) prima della corsa
	if st.opzioni.get("meteo", false):
		var t := d6()
		if t == 1:
			st.meteo = "pioggia"
			if d6() == 1:
				st.meteo = "fango"
		_log("Il cielo sopra il Circo: %s." % {"sereno": "sereno", "pioggia": "piove", "fango": "piove e la pista è già fangosa"}[st.meteo])
		_evento({"k": "meteo", "m": st.meteo})
	st.fase = "velocita"
	_nuovo_turno()

func _nuovo_turno() -> void:
	st.turno += 1
	_log("— Turno %d —" % st.turno)
	_evento({"k": "turno", "n": st.turno})
	for b in st.bighe:
		if not in_gara(b):
			continue
		# 7.354 il modificatore si riprende di +1 a ogni turno
		if int(b.cdm) < int(b.dm):
			b.cdm = int(b.cdm) + 1
		elif int(b.cdm) > int(b.dm):
			b.cdm = int(b.dm)
		# 8.43 squadra esausta: -1 alla velocità a ogni turno
		if b.esaurita:
			b.calo = int(b.calo) + 1
		b.mosso = false
		b.scritta = 0
		b.sforzo_s = false
		b.lancia_usata_turno = 0
	# meteo variabile: ogni due turni dal secondo
	if st.opzioni.get("meteo", false) and st.meteo == "pioggia" and st.turno >= 2 and st.turno % 2 == 0:
		if d6() == 1:
			st.meteo = "sereno"
			_log("Smette di piovere.")
			_evento({"k": "meteo", "m": st.meteo})
	var attese := []
	for b in _attive():
		if b.stato == "corre":
			attese.append(b.f)
	if attese.size() > 0:
		st.richiesta = {"tipo": "velocita", "attese": attese}

func _fase_velocita() -> void:
	# tutte le velocità scritte: si estrae l'ordine
	var ordine := []
	for b in _attive():
		ordine.append(b.f)
	_mescola(ordine)
	st.ordine = ordine
	st.ordine_i = 0
	_evento({"k": "ordine", "o": ordine})
	_log("Ordine di estrazione: " + ", ".join(ordine.map(func(x): return Dati.NOMI_FAZIONI[x])))
	st.fase = "movimento"
	st.attiva = ""

func _fase_movimento() -> void:
	if st.attiva == "":
		if st.ordine_i >= st.ordine.size():
			st.fase = "fine_turno"
			return
		var f: String = st.ordine[st.ordine_i]
		st.ordine_i += 1
		var b := biga(f)
		if not in_gara(b):
			return
		st.attiva = f
		st.estratti.append(f)
		_inizio_fase(b)
		return
	var b := biga(st.attiva)
	if not in_gara(b) or b.get("_fase", "") == "fatto":
		_fine_fase(b)
		return
	_continua_fase(b)

# ============================================================== fase di movimento di una biga

func _inizio_fase(b: Dictionary) -> void:
	b._fase = "inizio"
	b.attacchi_da = []
	b.pagato_curva = 0
	b.curva_min = 99
	b.mf_usati = 0
	b.percorso = [b.sq]
	b.niente_interno = false
	_evento({"k": "attiva", "f": b.f})
	if b.stato == "libera":
		_muovi_libera(b)
		b._fase = "fatto"
		return
	# skullduggery rivelata prima della prima mossa
	if b.has("droga") and not b.droga.is_empty():
		_applica_droga(b)
	if b.has("sabotaggio") and not b.sabotaggio.is_empty():
		_applica_sabotaggio(b)
	# relitto caduto sulla biga (12.4): deve passarci sopra
	b._fase = "sforzo?"

func _continua_fase(b: Dictionary) -> void:
	match b._fase:
		"sforzo?":
			var puo := _puo_sforzare(b)
			if st.opzioni.get("sforzo_scritto", false):
				puo = puo and b.sforzo_s
			if puo and not b.cavallo_a_terra:
				st.richiesta = {"tipo": "sforzo", "f": b.f, "turno1": st.turno == 1}
				b._fase = "sforzo_risposta"
				return
			b._sforzo = false
			b._fase = "parti"
		"parti":
			_parti(b)
		"passi":
			if b.mf - b.mf_usati <= 0:
				_chiudi_fase(b)
				return
			var opz := opzioni_passo(b)
			if opz.is_empty():
				_bloccata(b)
				return
			st.richiesta = {"tipo": "passo", "f": b.f}
		_:
			pass

func _puo_sforzare(b: Dictionary) -> bool:
	return b.frusta and int(b.res) > 0 and int(b.cdm) >= 0 and st.turno > int(b.niente_sforzo_fino) and not b.cavallo_a_terra

func _parti(b: Dictionary) -> void:
	var mf: int = int(b.scritta)
	# limiti per il turno (scarto e risultati M sono già sottratti dalla velocità massima)
	var cap := vel_massima(b) - int(b.meno_prossimo)
	b.meno_prossimo = 0
	if mf > cap:
		_log("%s non può tenere %d: scende a %d." % [nome(b), mf, maxi(0, cap)])
		mf = maxi(0, cap)
	# cavallo a terra: bisogna tagliarlo (9.53)
	if b.cavallo_a_terra:
		var n := cavalli_vivi(b)
		var tiro := dadi(n, "liberare il cavallo", b.f)
		var resto := mf - (somma(tiro) - int(b.cdm))
		if resto < 0:
			_log("%s non riesce a liberare il cavallo morto: resta ferma." % nome(b))
			b.mf = 0
			b.mf_tot = 0
			b._fase = "passi"
			b.mosso = true
			return
		for c in b.cavalli:
			if c.morto:
				c.via = true
		b.cavallo_a_terra = false
		_log("%s taglia le redini del cavallo morto e riparte con %d." % [nome(b), resto])
		_evento({"k": "cavallo_via", "f": b.f})
		if st.opzioni.get("carcasse", false):
			st.relitti.append({"sq": b.sq, "tipo": "carcassa", "f": b.f, "turno": st.turno})
		mf = resto
	# prima mossa: partenza da fermi
	if st.turno == 1:
		var calo := 0
		if st.opzioni.get("accelerazione2", false):
			calo = maxi(0, somma(dadi(2, "partenza", b.f)) - int(b.dm))
		else:
			calo = somma(dadi(1, "partenza", b.f))
		mf = maxi(0, mf - calo)
		_log("%s parte da ferma: -%d." % [nome(b), calo])
	# sforzo volontario (6.52)
	var sf := 0
	if b._sforzo:
		var t := d6()
		_evento({"k": "dadi", "v": [t], "motivo": "frusta i cavalli", "f": b.f})
		if b.braccio:
			t = ceili(t / 2.0)
		sf = mini(t, int(b.res))
		b.res = int(b.res) - sf
		_log("%s frusta i cavalli: +%d (resistenza %d)." % [nome(b), sf, b.res])
		_evento({"k": "frusta", "f": b.f})
		if int(b.res) <= 0:
			_esaurita(b)
	mf += sf
	# frustate subite: velocità in più obbligatoria (9.41) e facoltativa
	if int(b.extra_prossimo) > 0:
		mf += int(b.extra_prossimo)
		_log("%s ha i cavalli imbizzarriti dalle frustate: +%d." % [nome(b), b.extra_prossimo])
	mf += int(b.extra_facoltativo)
	b.extra_prossimo = 0
	b.extra_facoltativo = 0
	b.mf = mf
	b.mf_tot = mf
	b.velocita_corrente = mf
	b.mosso = true
	b._fase = "passi"
	b._ruote_controllate = false
	b._ruote_curva = false
	# 7.41 ruota già danneggiata: controllo a ogni movimento da 14 passi in su
	if mf >= 14:
		_controlla_ruote_danneggiate(b)
		if b.stato != "corre":
			return
	# relitto sulla casella: si deve superare
	var r := relitto_in(b.sq)
	if not r.is_empty():
		b.sul_relitto = {"sq": b.sq, "pagato": 0, "tiro": 0, "tipo": r.tipo}
	_controlla_curva(b)

func rispondi_sforzo(si: bool) -> void:
	var b := biga(st.richiesta.f)
	b._sforzo = si
	b._fase = "parti"
	st.richiesta = {}

func _chiudi_fase(b: Dictionary) -> void:
	# fine della mossa ancora sopra un relitto: si ribalta (14.2)
	if not b.sul_relitto.is_empty() and b.stato == "corre" and int(b.sul_relitto.sq) == b.sq:
		_log("%s non riesce a superare il relitto e si ribalta." % nome(b))
		_ribalta(b)
	b._fase = "fatto"

func _fine_fase(b: Dictionary) -> void:
	if not b.is_empty():
		_fine_fase_avanzata(b)
		b._fase = ""
	_piazza_relitti()
	st.attiva = ""
	_evento({"k": "fine_fase", "f": b.get("f", "")})
	_controlla_arrivo_turno()

# ============================================================== passi

## Le mosse possibili ora per la biga che si muove. Ogni opzione: {k, costo, sq (nuova casella squadra), ...}
func opzioni_passo(b: Dictionary) -> Array:
	var o := []
	var resto: int = int(b.mf) - int(b.mf_usati)
	if resto <= 0 or b.stato != "corre":
		return o
	var occ := occupazione(b.f)
	var car := carro_sq(b)
	# avanti
	var a := P.avanti(b.sq)
	if _entrabile(a, occ) and _curva_permessa(b, a):
		o.append({"k": "avanti", "costo": 1, "sq": a})
	# cambi di corsia
	for v in [-1, 1]:
		var costo := 2 if v < 0 else 1
		if costo > resto:
			continue
		if v < 0 and b.niente_interno:
			continue
		var t := P.cambio_corsia(b.sq, v)
		if t < 0:
			continue
		var tc := dietro(t, float(b.s_tot))
		if _entrabile(t, occ) and tc >= 0 and _entrabile(tc, occ, true) and _curva_permessa(b, t):
			o.append({"k": "interna" if v < 0 else "esterna", "costo": costo, "sq": t})
	# frenare: consuma resistenza invece di muoversi
	if int(b.res) > 0 and not b.esaurita:
		o.append({"k": "freno", "costo": 1, "sq": b.sq})
	# sbandata laterale (6.7): solo se bloccata davanti
	if resto >= 3 and _bloccata_davanti(b, occ):
		for v in [-1, 1]:
			var t := P.di_lato(b.sq, v)
			if t < 0:
				continue
			var tc := P.indietro(t)
			if _entrabile(t, occ) and tc >= 0 and _entrabile(tc, occ, true):
				o.append({"k": "sbandata", "verso": v, "costo": 3, "sq": t})
	# attacchi (9.1): non dalla griglia grigia, uno per casella del carro
	if car >= 0 and not P.in_griglia(b.sq) and not P.in_griglia(car) and not b.attacchi_da.has(car):
		for d in st.bighe:
			if d.f == b.f or not in_gara(d) or d.sq < 0:
				continue
			if _stesso_giocatore(b, d) or b.non_attacca.has(d.f):
				continue
			var dc := carro_sq(d)
			if P.puo_colpire(car, d.sq) and not _lato_cavallo_morto(d, car):
				if b.frusta:
					o.append({"k": "attacco", "tipo": "frusta_cavalli", "costo": 1, "bersaglio": d.f, "sq": b.sq})
				if d.stato == "corre":
					o.append({"k": "attacco", "tipo": "sperona_cavalli", "costo": 1, "bersaglio": d.f, "sq": b.sq})
			if dc >= 0 and d.stato == "corre" and P.puo_colpire(car, dc):
				if b.frusta:
					o.append({"k": "attacco", "tipo": "frusta_auriga", "costo": 1, "bersaglio": d.f, "sq": b.sq})
				o.append({"k": "attacco", "tipo": "sperona_carro", "costo": 1, "bersaglio": d.f, "sq": b.sq})
			# armi speciali (facoltative)
			if dc >= 0 and d.stato == "corre":
				if b.armi.get("polvere", false) and P.puo_colpire(car, dc):
					o.append({"k": "attacco", "tipo": "polvere", "costo": 1, "bersaglio": d.f, "sq": b.sq})
				if b.armi.get("lancia", false) and resto >= 2 and int(b.lancia_usata_turno) != st.turno and (P.puo_colpire(car, dc) or P.puo_colpire(car, d.sq)):
					o.append({"k": "attacco", "tipo": "lancia", "costo": 2, "bersaglio": d.f, "sq": b.sq})
				if b.armi.get("coltello", false):
					var dist := _distanza(car, dc)
					if dist > 0 and dist <= 6:
						o.append({"k": "attacco", "tipo": "coltello", "costo": 1, "bersaglio": d.f, "sq": b.sq, "dist": dist})
		# speronare un auriga trascinato (16.5): la squadra entra nella sua casella
		for d in st.bighe:
			if d.f == b.f or d.stato != "libera" or d.auriga != "trascinato" or _stesso_giocatore(b, d):
				continue
			if not d.carro_presente:
				if a == P.indietro(d.sq) and resto >= 2:
					o.append({"k": "attacco", "tipo": "travolgi", "costo": 2, "bersaglio": d.f, "sq": a})
			elif a == carro_sq(d):
				o.append({"k": "attacco", "tipo": "travolgi", "costo": 1, "bersaglio": d.f, "sq": b.sq})
	return o.filter(func(x): return int(x.costo) <= resto)

func _stesso_giocatore(a: Dictionary, b: Dictionary) -> bool:
	return int(a.giocatore) == int(b.giocatore) and int(a.giocatore) >= 0 and st.opzioni.get("squadre_alleate", true)

func _distanza(a: int, b: int) -> int:
	# distanza in caselle senza diagonali, contando la casella del bersaglio
	if a < 0 or b < 0:
		return -1
	var dl := absi(P.corsia(a) - P.corsia(b))
	var ia := P.intervallo(a)
	var ib := P.intervallo(b, (ia.x + ia.y) * 0.5)
	var w := (ia.y - ia.x)
	var dl2 := int(round(absf((ib.x + ib.y) * 0.5 - (ia.x + ia.y) * 0.5) / maxf(w, 0.001)))
	return dl + dl2

func _entrabile(sq: int, occ: Dictionary, per_carro := false) -> bool:
	if sq < 0:
		return false
	if occ.has(sq):
		return false
	return true

## 8.41 senza resistenza le curve vanno prese alla velocità sicura; dopo uno scossone niente curve oltre la sicura.
func _curva_permessa(b: Dictionary, sq: int) -> bool:
	if not P.in_curva(sq):
		return true
	var vieta = int(b.cdm) < 0 or st.turno <= int(b.niente_sforzo_fino)
	if not vieta:
		return true
	return int(b.mf_tot) <= _sicura(sq) or _sicura(sq) >= int(b.curva_min)

func _sicura(sq: int) -> int:
	var s := P.sicura(sq)
	if st.meteo == "fango":
		s -= 3
	return s

func _bloccata_davanti(b: Dictionary, occ: Dictionary) -> bool:
	var a := P.avanti(b.sq)
	if not occ.has(a):
		return false
	return occ[a].t == "carro" or occ[a].t == "trascinato" or occ[a].t == "squadra"

func _lato_cavallo_morto(d: Dictionary, car: int) -> bool:
	# 9.52 non si attacca la squadra dal lato del cavallo caduto finché non è stato tagliato
	if not d.cavallo_a_terra:
		return false
	var lato := -1 if P.corsia(car) < P.corsia(d.sq) else 1
	var idx = 0 if lato < 0 else d.cavalli.size() - 1
	return d.cavalli[idx].morto and not d.cavalli[idx].via

func rispondi_passo(op: Dictionary) -> void:
	var b := biga(st.richiesta.f)
	st.richiesta = {}
	var valide := opzioni_passo(b)
	var scelta := {}
	for v in valide:
		if v.k == op.k and int(v.get("sq", -1)) == int(op.get("sq", v.get("sq", -1))) and v.get("tipo", "") == op.get("tipo", "") \
				and v.get("bersaglio", "") == op.get("bersaglio", "") and int(v.get("verso", 0)) == int(op.get("verso", v.get("verso", 0))):
			scelta = v
			break
	if scelta.is_empty():
		_log("Mossa non valida.")
		return
	_esegui_passo(b, scelta)

func _esegui_passo(b: Dictionary, op: Dictionary) -> void:
	b.mf_usati = int(b.mf_usati) + int(op.costo)
	match op.k:
		"avanti":
			_sposta(b, op.sq, "avanti")
		"interna", "esterna":
			_sposta(b, op.sq, op.k)
			if op.k == "interna" and P.in_curva(op.sq):
				pass
		"sbandata":
			_sposta(b, op.sq, "sbandata")
		"freno":
			b.res = int(b.res) - 1
			_evento({"k": "freno", "f": b.f})
			if int(b.res) <= 0:
				_esaurita(b)
		"attacco":
			_attacca(b, op)
	if b.stato == "corre" or b.stato == "libera":
		_controlla_curva(b)

## Sposta la squadra in sq; il carro va nella casella dietro.
func _sposta(b: Dictionary, sq: int, come: String) -> void:
	var da: int = b.sq
	# relitto lasciato alle spalle: tiro per vedere come lo si è passato (14.2)
	if not b.sul_relitto.is_empty() and int(b.sul_relitto.sq) == da and come != "indietro":
		_supera_relitto(b)
		if b.stato != "corre":
			return
	b.s_tot = float(b.s_tot) + _delta(da, sq)
	b.sq = sq
	b.percorso.append(sq)
	_evento({"k": "muovi", "f": b.f, "da": da, "a": sq, "come": come})
	# relitto davanti
	var r := relitto_in(sq)
	if not r.is_empty() and b.stato == "corre":
		b.sul_relitto = {"sq": sq, "pagato": 0, "tipo": r.tipo, "chiedi": true}
		st.richiesta = {"tipo": "relitto", "f": b.f}
	# auriga a piedi travolto (17.4)
	for d in appiedati_in(sq):
		var p := d6()
		_evento({"k": "dadi", "v": [p], "motivo": "travolge un auriga", "f": b.f})
		d.auriga = "morto"
		_log("%s travolge l'auriga a piedi di %s, che muore. Perde %d di velocità." % [nome(b), nome(d), p])
		_evento({"k": "travolto", "f": d.f})
		var resto := int(b.mf) - int(b.mf_usati)
		var tolto := mini(p, resto)
		b.mf = int(b.mf) - tolto
		b.meno_prossimo = int(b.meno_prossimo) + (p - tolto)
	_segnalini(b)
	_controlla_arrivo(b)

func _delta(da: int, a: int) -> float:
	var d := P.mezzo(a) - P.mezzo(da)
	if d < -2.0:
		d += 4.0
	elif d > 2.0:
		d -= 4.0
	return d

func rispondi_relitto(paga: bool) -> void:
	var b := biga(st.richiesta.f)
	st.richiesta = {}
	var t := d6()
	_evento({"k": "dadi", "v": [t], "motivo": "salto del relitto", "f": b.f})
	b.sul_relitto.tiro = t
	if paga:
		var p := mini(t, int(b.res))
		b.res = int(b.res) - p
		b.sul_relitto.pagato = p
		_log("%s si prepara a saltare il relitto (resistenza -%d)." % [nome(b), p])
		if int(b.res) <= 0:
			_esaurita(b)
	else:
		_log("%s si lancia sul relitto senza rallentare." % nome(b))

func _supera_relitto(b: Dictionary) -> void:
	var sr: Dictionary = b.sul_relitto
	b.sul_relitto = {}
	var tiro := somma(dadi(3, "sopra il relitto", b.f)) - int(b.cdm)
	tiro += maxi(0, int(sr.get("tiro", 0)) - int(sr.get("pagato", 0)))
	if sr.get("tipo", "") == "squadra":
		tiro += 3
	elif sr.get("tipo", "") == "carcassa":
		tiro -= 1
	var r := Dati.sul_relitto(tiro)
	_tabella("sul_relitto", tiro, 0, b.f)
	_log("%s passa sopra il relitto: %s." % [nome(b), {"-": "indenne", "J": "scossone", "ruote": "danni alle ruote", "zoppi": "cavalli azzoppati", "zoppi_gravi": "cavalli azzoppati gravemente", "pericolo": "rischia di ribaltarsi", "FP": "si ribalta"}[r]])
	match r:
		"J":
			_scossone(b)
		"ruote":
			for w in 2:
				var x := d6() - 3
				if x > 0:
					_danno_ruota(b, w, x)
		"zoppi", "zoppi_gravi":
			for i in b.cavalli.size():
				if b.cavalli[i].morto or b.cavalli[i].via:
					continue
				var x := d6() - (3 if r == "zoppi" else 0)
				if x > 0:
					_ferisci_cavallo(b, i, x, "")
		"pericolo":
			_tabella_sforzo(b, maxi(1, int(b.mf_tot) - 1))
		"FP":
			_ribalta(b)

# ============================================================== curve e sforzo

func _controlla_curva(b: Dictionary) -> void:
	if b.stato != "corre" and not (b.stato == "libera" and b.carro_presente):
		return
	var minimo := 99
	for sq in [b.sq, carro_sq(b)]:
		if sq >= 0 and P.in_curva(sq):
			minimo = mini(minimo, _sicura(sq))
	if minimo == 99:
		return
	var tot := int(b.mf_tot)
	if tot <= minimo:
		return
	if b.stato == "corre" and int(b.res) <= 0 and b.esaurita:
		_log("%s, senza più resistenza, prende la curva troppo forte e si ribalta (8.41)." % nome(b))
		_ribalta(b)
		return
	var eccesso := tot - minimo
	var paga := eccesso - int(b.pagato_curva)
	if paga > 0 and b.stato == "corre":
		b.res = int(b.res) - paga
		b.pagato_curva = eccesso
		_log("%s è in sforzo in curva (velocità %d, sicura %d): resistenza -%d." % [nome(b), tot, minimo, paga])
		if int(b.res) <= 0:
			_esaurita(b)
	if minimo < int(b.curva_min):
		b.curva_min = minimo
		# 7.41 sforzo in curva con una ruota danneggiata: anche il controllo della ruota (una volta per movimento)
		if b.stato == "corre" and not b.get("_ruote_curva", false):
			b._ruote_curva = true
			_controlla_ruote_danneggiate(b)
			if b.stato != "corre":
				return
		_tabella_sforzo(b, eccesso)

func _tabella_sforzo(b: Dictionary, punti: int) -> void:
	var tiro := somma(dadi(3, "sforzo in curva", b.f)) - int(b.cdm)
	if st.meteo == "pioggia" or st.meteo == "fango":
		tiro += [3, 2, 1][int(b.carro)] + (1 if st.meteo == "fango" else 0)
	if b.falci in ["sinistra", "destra", "lunghe_sinistra", "lunghe_destra"]:
		tiro += 2
	var r := Dati.sforzo_curva(tiro, punti)
	_tabella("sforzo", tiro, punti, b.f)
	_log("%s: sforzo %d, tiro %d: %s." % [nome(b), punti, tiro, Dati.NOMI_SFORZO[r]])
	_evento({"k": "sforzo", "f": b.f, "r": r})
	match r:
		"S":
			b.niente_interno = true
			_sbandata_forzata(b, 1, -3)
		"SS":
			b.niente_interno = true
			b.niente_sforzo_fino = st.turno + 1
			_sbandata_forzata(b, 2, -3)
		"J":
			_scossone(b)
		"LH":
			_ferita_tabella(b, 0)
		"RH":
			_ferita_tabella(b, b.cavalli.size() - 1)
		"FP":
			_ribalta(b)

func _ferita_tabella(b: Dictionary, i: int) -> void:
	var t := somma(dadi(2, "ferita al cavallo", b.f))
	var p := Dati.ferita_cavallo(t)
	_tabella("ferite_cavalli", t, 0, b.f)
	if p > 0:
		_ferisci_cavallo(b, i, p, "")

## Sbandata verso l'esterno senza costo; se bloccata, speronamento involontario (7.34).
func _sbandata_forzata(b: Dictionary, n: int, pen: int) -> void:
	for k in n:
		var t := P.di_lato(b.sq, 1)
		if t < 0:
			_log("%s sbanda contro il muro delle tribune e si ribalta." % nome(b))
			_ribalta(b)
			return
		var tc := P.indietro(t)
		var occ := occupazione(b.f)
		if occ.has(t) or (tc >= 0 and occ.has(tc)):
			var colpito: String = occ[t].f if occ.has(t) else occ[tc].f
			var pen2 := pen * (2 if (n == 2 and k == 0) else 1)
			_log("%s sbanda addosso a %s!" % [nome(b), nome(biga(colpito))])
			_speronamento_involontario(b, biga(colpito), pen2, t, tc)
			return
		var da: int = b.sq
		b.s_tot = float(b.s_tot) + _delta(da, t)
		b.sq = t
		_evento({"k": "muovi", "f": b.f, "da": da, "a": t, "come": "sbanda"})

func _scossone(b: Dictionary) -> void:
	b.cdm = int(b.cdm) - 3
	_log("%s: l'auriga è scosso (modificatore %d)." % [nome(b), b.cdm])
	_evento({"k": "scossone", "f": b.f})
	# 7.353: perde i passi oltre la nuova velocità massima
	if b.stato == "corre" and st.attiva == b.f:
		var nuovo_max := vel_squadra(b) + int(b.cdm)
		var oltre := int(b.mf) - maxi(nuovo_max, int(b.mf_usati))
		if oltre > 0:
			b.mf = int(b.mf) - oltre
			_log("%s perde %d passi." % [nome(b), oltre])

# ============================================================== resistenza

func _esaurita(b: Dictionary) -> void:
	if b.esaurita:
		return
	b.res = 0
	b.esaurita = true
	b.dm = int(b.dm) - 1
	b.cdm = int(b.cdm) - 1
	_log("%s ha i cavalli sfiniti: niente più frusta né frenate, l'auriga perde 1 al modificatore." % nome(b))
	_evento({"k": "esaurita", "f": b.f})

# ============================================================== combattimento

func _attacca(a: Dictionary, op: Dictionary) -> void:
	var d := biga(op.bersaglio)
	var car := carro_sq(a)
	a.attacchi_da.append(car)
	var t: String = op.tipo
	if t == "lancia":
		a.lancia_usata_turno = st.turno
	_evento({"k": "attacco", "f": a.f, "d": d.f, "tipo": t})
	var nomi := {"frusta_cavalli": "frusta i cavalli di", "frusta_auriga": "frusta l'auriga di", "sperona_cavalli": "sperona i cavalli di",
		"sperona_carro": "sperona il carro di", "polvere": "getta polvere negli occhi all'auriga di", "coltello": "lancia il coltello contro",
		"lancia": "colpisce con la lancia", "travolgi": "travolge l'auriga trascinato di"}
	_log("%s %s %s." % [nome(a), nomi[t], nome(d)])
	if t == "travolgi":
		_travolgi(a, d, op)
		return
	if t in ["coltello", "polvere", "lancia"]:
		_arma(a, d, t, op)
		return
	# il difensore sceglie: tenere, frenare, scartare (9.3)
	st.richiesta = {"tipo": "difesa", "f": d.f, "attaccante": a.f, "attacco": t, "opzioni": difese_possibili(d, a)}
	st._attacco = {"a": a.f, "d": d.f, "tipo": t}
	if st.richiesta.opzioni.size() <= 1 or d.stato == "libera":
		var r := "tieni"
		if d.stato == "libera" and "scarta" in st.richiesta.opzioni:
			r = "scarta"   # 15.25 la squadra in fuga scarta da sola
		st.richiesta = {}
		_risolvi_difesa(r)

func difese_possibili(d: Dictionary, a: Dictionary) -> Array:
	var o := ["tieni"]
	if d.cavallo_a_terra:
		return o
	var occ := occupazione(d.f)
	if d.stato == "corre" and int(d.res) > 0 and not d.esaurita and carro_sq(d) >= 0:
		var dietro := P.indietro(carro_sq(d))
		if dietro >= 0 and not occ.has(dietro) and relitto_in(dietro).is_empty():
			o.append("frena")
	var ca = carro_sq(a) if carro_sq(a) >= 0 else a.sq
	var verso := 1 if P.corsia(ca) < P.corsia(d.sq) else -1
	if int(d.occhio) != 0 and int(d.occhio) == -verso:
		return o
	var t := P.cambio_corsia(d.sq, verso)
	if t >= 0:
		var tc := P.indietro(t)
		if not occ.has(t) and tc >= 0 and not occ.has(tc):
			o.append("scarta")
	return o

func rispondi_difesa(r: String) -> void:
	st.richiesta = {}
	_risolvi_difesa(r)

func _risolvi_difesa(r: String) -> void:
	var at: Dictionary = st._attacco
	var a := biga(at.a)
	var d := biga(at.d)
	var t: String = at.tipo
	var pen: int = int(at.get("pen", 0))
	if r != "tieni":
		var ok := true
		if d.stato == "corre":
			var ta := somma(dadi(2, "attaccante", a.f)) + int(a.cdm) + pen
			var td := somma(dadi(2, "difensore", d.f)) + _cdm_difesa(d)
			ok = td >= ta
		if ok:
			if r == "frena":
				var c := carro_sq(d)
				var da: int = d.sq
				d.sq = c
				d.s_tot = float(d.s_tot) + _delta(da, c)
				d.res = int(d.res) - 2
				_log("%s frena e schiva." % nome(d))
				_evento({"k": "muovi", "f": d.f, "da": da, "a": c, "come": "indietro"})
				if int(d.res) <= 0:
					_esaurita(d)
			else:
				var verso := 1 if P.corsia(carro_sq(a)) < P.corsia(d.sq) else -1
				var nuovo := P.cambio_corsia(d.sq, verso)
				var da2: int = d.sq
				d.s_tot = float(d.s_tot) + _delta(da2, nuovo)
				d.sq = nuovo
				d.meno_prossimo = int(d.meno_prossimo) + (2 if verso < 0 else 1)
				_log("%s scarta di lato e schiva." % nome(d))
				_evento({"k": "muovi", "f": d.f, "da": da2, "a": nuovo, "come": "scarta"})
				if verso < 0 and P.in_curva(nuovo) and d.stato == "corre":
					_sforzo_fuori_turno(d)
			st.erase("_attacco")
			return
		_log("%s non riesce a sottrarsi." % nome(d))
	st.erase("_attacco")
	match t:
		"frusta_cavalli":
			_frusta_cavalli(a, d)
		"frusta_auriga":
			_frusta_auriga(a, d, 0)
		"sperona_cavalli":
			_sperona_cavalli(a, d, pen)
		"sperona_carro":
			_sperona_carro(a, d, pen)

func _cdm_difesa(d: Dictionary) -> int:
	if d.cavallo_a_terra:
		return mini(0, int(d.cdm))
	return int(d.cdm)

## Sforzo in curva fuori dal proprio turno (scarto o scarto forzato verso l'interno).
func _sforzo_fuori_turno(d: Dictionary) -> void:
	var v: int = int(d.velocita_corrente) if d.mosso else int(d.scritta)
	var s := _sicura(d.sq)
	if v > s:
		var ecc := v - s
		d.res = int(d.res) - ecc
		if int(d.res) <= 0:
			_esaurita(d)
		_tabella_sforzo(d, ecc)

func _frusta_cavalli(a: Dictionary, d: Dictionary) -> void:
	var ta := somma(dadi(1, "frustata", a.f)) + int(a.cdm)
	var td := somma(dadi(1, "difesa", d.f)) + _cdm_difesa(d)
	if int(d.res) <= 0:
		_log("I cavalli di %s sono già sfiniti: la frustata non fa nulla." % nome(d))
		return
	if td >= ta:
		d.res = int(d.res) - 1
		_log("I cavalli di %s si spaventano appena (resistenza -1)." % nome(d))
		if d.stato == "corre":
			st.richiesta = {"tipo": "extra", "f": d.f}
	else:
		var diff := ta - td
		d.res = int(d.res) - diff
		d.extra_prossimo = int(d.extra_prossimo) + diff
		_log("I cavalli di %s si imbizzarriscono: resistenza -%d e +%d obbligatori al prossimo movimento." % [nome(d), diff, diff])
	_evento({"k": "frustata", "f": a.f, "d": d.f})
	if int(d.res) <= 0:
		_esaurita(d)

func rispondi_extra(si: bool) -> void:
	var d := biga(st.richiesta.f)
	st.richiesta = {}
	if si:
		d.extra_facoltativo = int(d.extra_facoltativo) + 1

func _frusta_auriga(a: Dictionary, d: Dictionary, meno: int) -> void:
	var ta := somma(dadi(2, "frustata", a.f)) + int(a.cdm)
	var td := somma(dadi(2, "difesa", d.f)) + _cdm_difesa(d)
	var fattore := ta - td - meno
	if a.frusta_lunga:
		fattore += 2
	var tiro := somma(dadi(2, "tabella frustate", a.f))
	var r := Dati.frustata(tiro, fattore)
	_tabella("frustata", tiro, clampi(fattore, -4, 5), d.f)
	_log("Frustata all'auriga di %s (fattore %+d, tiro %d): %s." % [nome(d), clampi(fattore, -4, 5), tiro, Dati.NOMI_FRUSTATA[r]])
	_evento({"k": "frustata", "f": a.f, "d": d.f, "r": r})
	match r:
		"B":
			var occ := occupazione(d.f)
			var dietro := P.indietro(carro_sq(d))
			if int(d.res) > 0 and dietro >= 0 and not occ.has(dietro):
				var da: int = d.sq
				d.sq = carro_sq(d)
				d.s_tot = float(d.s_tot) + _delta(da, d.sq)
				d.res = int(d.res) - 2
				_evento({"k": "muovi", "f": d.f, "da": da, "a": d.sq, "come": "indietro"})
				if int(d.res) <= 0:
					_esaurita(d)
			else:
				_ferito(a, d, true)
		"S":
			var verso := 1 if P.corsia(carro_sq(a)) < P.corsia(d.sq) else -1
			_scarto_forzato(d, verso)
		"M":
			var p := d6()
			_evento({"k": "dadi", "v": [p], "motivo": "velocità persa", "f": d.f})
			d.meno_prossimo = int(d.meno_prossimo) + p
		"W":
			_ferito(a, d, true)
		"G":
			a.frusta = false
			if not d.frusta:
				d.frusta = true
				_log("%s strappa la frusta e la tiene!" % nome(d))
			_evento({"k": "frusta_persa", "f": a.f})

## Scarto (S della tabella frustate): di lato, lontano dall'attaccante, senza costo.
func _scarto_forzato(d: Dictionary, verso: int) -> void:
	var t := P.di_lato(d.sq, verso)
	if t < 0:
		_log("%s viene spinta contro il muro e si ribalta!" % nome(d))
		_ribalta(d)
		return
	var tc := P.indietro(t)
	var occ := occupazione(d.f)
	if occ.has(t) or (tc >= 0 and occ.has(tc)):
		var colpito: String = occ[t].f if occ.has(t) else occ[tc].f
		_speronamento_involontario(d, biga(colpito), -3, t, tc)
		return
	var da: int = d.sq
	d.sq = t
	d.s_tot = float(d.s_tot) + _delta(da, t)
	_evento({"k": "muovi", "f": d.f, "da": da, "a": t, "come": "sbanda"})
	if verso < 0 and P.in_curva(t) and d.stato == "corre":
		_sforzo_fuori_turno(d)

func _ferito(a: Dictionary, d: Dictionary, critico: bool) -> void:
	_colpi_auriga(d, 1)
	if d.stato != "corre":
		return
	var p := d6()
	_evento({"k": "dadi", "v": [p], "motivo": "velocità persa", "f": d.f})
	d.meno_prossimo = int(d.meno_prossimo) + p
	if critico and st.opzioni.get("livello", "base") == "avanzato":
		_critico(a, d)

func _colpi_auriga(d: Dictionary, n: int) -> void:
	var prima := ferite_rimaste(d)
	d.ferite = mini(int(d.ferite_max), int(d.ferite) + n)
	var ora := ferite_rimaste(d)
	_evento({"k": "ferita", "f": d.f, "n": n})
	if ora <= 0:
		if d.auriga == "carro":
			_log("L'auriga di %s crolla: la biga si ribalta." % nome(d))
			_ribalta(d)
		else:
			d.auriga = "morto"
			_log("L'auriga di %s muore." % nome(d))
		return
	var meta := ceili(int(d.ferite_max) / 2.0)
	if int(d.ferite) >= meta and int(d.ferite) - n < meta:
		d.dm = int(d.dm) - 1; d.cdm = int(d.cdm) - 1
		_log("%s, ferito gravemente, perde 1 al modificatore." % nome(d))
	if ora * 3 <= int(d.ferite_max) and prima * 3 > int(d.ferite_max):
		d.dm = int(d.dm) - 1; d.cdm = int(d.cdm) - 1
		_log("%s è allo stremo: perde un altro punto di modificatore." % nome(d))

func _critico(a: Dictionary, d: Dictionary) -> void:
	var t := somma(dadi(2, "colpo critico", d.f))
	var r: String = Dati.CRITICI[t]
	_tabella("critici", t, 0, d.f)
	var nomi := {"trascinato": "impigliato nella frusta e tirato giù dal carro", "ferita_grave": "ferita grave (modificatore -1)",
		"braccio": "ferito al braccio (frusta dimezzata)", "occhio": "colpito all'occhio", "sorpresa": "preso di sorpresa: nuova frustata",
		"ferita_profonda": "ferita profonda", "-": "nessun colpo critico", "impigliato": "le fruste si impigliano"}
	_log("Colpo critico su %s: %s." % [nome(d), nomi[r]])
	match r:
		"trascinato":
			a.frusta = false
			_tirato_giu(d)
		"ferita_grave":
			d.dm = int(d.dm) - 1; d.cdm = int(d.cdm) - 1
		"braccio":
			d.braccio = true
		"occhio":
			d.occhio = -1 if P.corsia(carro_sq(a)) < P.corsia(d.sq) else 1
		"sorpresa":
			_frusta_auriga(a, d, 1)
		"ferita_profonda":
			_colpi_auriga(d, 1)
		"impigliato":
			var x := somma(dadi(2, "tira-molla", a.f)) + ferite_rimaste(a)
			var y := somma(dadi(2, "tira-molla", d.f)) + ferite_rimaste(d)
			a.frusta = false
			if x > y:
				_tirato_giu(d)
			elif y > x and a.stato == "corre":
				_tirato_giu(a)

## 16.7 tirato giù dal carro: la squadra va da sola con il carro vuoto, l'auriga trascinato.
func _tirato_giu(d: Dictionary) -> void:
	if d.stato != "corre":
		return
	_log("L'auriga di %s viene tirato giù e trascinato!" % nome(d))
	d.stato = "libera"
	d.carro_presente = true
	d.auriga = "trascinato"
	d.flip_sq = d.sq
	d.percorso_flip = [d.sq]
	d.trascinato_tentato = true
	_evento({"k": "trascinato", "f": d.f})

func _sperona_cavalli(a: Dictionary, d: Dictionary, pen: int, scegli := false) -> void:
	var tiro := somma(dadi(2, "speronata", a.f))
	tiro += _mod_falci(a)
	var p := Dati.ferita_cavallo(tiro)
	_tabella("ferite_cavalli", tiro, 0, d.f)
	var car := carro_sq(a)
	var idx := 0
	if car >= 0 and P.corsia(car) > P.corsia(d.sq):
		idx = d.cavalli.size() - 1
	if scegli:
		idx = _cavallo_piu_robusto(d)
	else:
		idx = _cavallo_vicino(d, idx)
	_evento({"k": "speronata", "f": a.f, "d": d.f})
	if p <= 0:
		_log("I cavalli di %s non si fanno nulla." % nome(d))
		return
	_ferisci_cavallo(d, idx, p, a.f)

func _mod_falci(a: Dictionary) -> int:
	if st.opzioni.get("specifiche", false) and a.falci != "":
		return 4 if a.falci.begins_with("lunghe") else 2
	if int(a.carro) == 2:
		return 3
	if int(a.carro) == 0:
		return -3
	return 0

func _cavallo_vicino(d: Dictionary, idx: int) -> int:
	var passo := 1 if idx == 0 else -1
	var i := idx
	while i >= 0 and i < d.cavalli.size():
		if not d.cavalli[i].morto and not d.cavalli[i].via:
			return i
		i += passo
	return idx

func _cavallo_piu_robusto(d: Dictionary) -> int:
	var best := 0
	var bv := -1
	for i in d.cavalli.size():
		var c: Dictionary = d.cavalli[i]
		if c.morto or c.via:
			continue
		var r := int(c.v) - int(c.persi)
		if r > bv:
			bv = r; best = i
	return best

func _ferisci_cavallo(d: Dictionary, i: int, p: int, attaccante: String) -> void:
	var c: Dictionary = d.cavalli[i]
	if c.morto or c.via:
		return
	# colpi critici ai cavalli (facoltativo)
	if st.opzioni.get("critici_cavalli", false) and attaccante != "":
		var t := somma(dadi(2, "colpo critico al cavallo", attaccante))
		var extra := Dati.critico_cavallo(t)
		if extra > 0:
			p += extra
	var resto := int(c.v) - int(c.persi)
	c.persi = mini(int(c.v), int(c.persi) + p)
	_log("Il cavallo %d di %s è ferito (%d)." % [i + 1, nome(d), mini(p, resto)])
	_evento({"k": "cavallo_ferito", "f": d.f, "i": i, "p": p})
	if int(c.persi) >= int(c.v):
		c.morto = true
		var morti := 0
		for x in d.cavalli:
			if x.morto:
				morti += 1
		var frazione: int = [4, 3, 2, 1][mini(morti, 4) - 1]
		var perdita := int(d.res) / frazione
		d.res = int(d.res) - perdita
		_log("Il cavallo %d di %s stramazza a terra! Resistenza -%d." % [i + 1, nome(d), perdita])
		_evento({"k": "cavallo_morto", "f": d.f, "i": i})
		if d.stato == "libera":
			# 15.25 la squadra in fuga si ferma e diventa un relitto
			_squadra_relitto(d)
			return
		d.cavallo_a_terra = true
		if cavalli_vivi(d) == 0:
			_log("%s non ha più cavalli: è fuori corsa." % nome(d))
			_ritira(d)

func _sperona_carro(a: Dictionary, d: Dictionary, pen: int) -> void:
	var tiro := somma(dadi(3, "speronata al carro", a.f)) + int(a.cdm) + pen - _cdm_difesa(d)
	var r := Dati.danni_carri(tiro)
	_tabella("danni_carri", tiro, 0, a.f)
	_evento({"k": "speronata", "f": a.f, "d": d.f})
	var la := 0 if P.corsia(carro_sq(a)) > P.corsia(carro_sq(d)) else 1   # ruota di a verso d
	var ld := 1 - la
	match r:
		"attaccante":
			_log("La speronata si ritorce contro %s." % nome(a))
			_danno_ruota(a, la, Dati.danno_ruota(somma(dadi(2, "ruota", a.f)) + _mod_falci(d)))
		"entrambi":
			_log("I due carri si urtano.")
			_danno_ruota(a, la, Dati.danno_ruota(somma(dadi(2, "ruota", a.f)) + _mod_falci(d)))
			_danno_ruota(d, ld, Dati.danno_ruota(somma(dadi(2, "ruota", d.f)) + _mod_falci(a)))
		"nessuno":
			_log("I carri si sfiorano senza danni.")
		"difensore":
			_danno_ruota(d, ld, Dati.danno_ruota(somma(dadi(2, "ruota", d.f)) + _mod_falci(a)))

func _danno_ruota(b: Dictionary, w: int, p: int) -> void:
	if b.stato != "corre":
		return
	_tabella("danno_ruota", _tiro_ruota(p), 0, b.f)
	b.ruote[w] = int(b.ruote[w]) + p
	var nome_r := "sinistra" if w == 0 else "destra"
	_log("La ruota %s di %s prende %d danni (in tutto %d)." % [nome_r, nome(b), p, b.ruote[w]])
	_evento({"k": "ruota", "f": b.f, "w": w, "p": p})
	if int(b.ruote[w]) >= int(b.ruote_max[w]):
		_log("La ruota %s di %s va in pezzi!" % [nome_r, nome(b)])
		_ribalta(b)
		return
	if p >= 2:
		_controlla_ruota(b, w)

func _controlla_ruote_danneggiate(b: Dictionary) -> void:
	b._ruote_controllate = true
	for w in 2:
		if int(b.ruote[w]) > 0 and b.stato == "corre":
			_log("%s controlla la ruota %s danneggiata." % [nome(b), "sinistra" if w == 0 else "destra"])
			_controlla_ruota(b, w)

## 7.43 controllo della ruota danneggiata.
func _controlla_ruota(b: Dictionary, w: int) -> void:
	if b.stato != "corre":
		return
	var t := somma(dadi(2, "tiene la ruota?", b.f))
	if st.opzioni.get("specifiche", false) and b.falci in ["sinistra", "destra", "lunghe_sinistra", "lunghe_destra"]:
		t -= 1
	var danno := int(b.ruote[w])
	if t > danno:
		return
	if t == danno:
		b.ruote[w] = danno + 1
		_log("La ruota di %s scricchiola (danni %d)." % [nome(b), b.ruote[w]])
		return
	_log("La ruota di %s si stacca!" % nome(b))
	_ribalta(b)

## 9.6 speronamento involontario: b viene spinta contro d (t_sq dove andrebbe la squadra, c_sq il carro).
func _speronamento_involontario(b: Dictionary, d: Dictionary, pen: int, t_sq: int, c_sq: int) -> void:
	b.meno_prossimo = int(b.meno_prossimo) + 1
	var occ := occupazione(b.f)
	if occ.has(t_sq) and occ[t_sq].t == "carro" and d.stato == "corre":
		_log("La squadra di %s finisce contro il carro di %s." % [nome(b), nome(d)])
		_sperona_cavalli(d, b, 0)
		return
	var contro_carro: bool = (occ.has(c_sq) and occ[c_sq].t == "carro") or (occ.has(t_sq) and occ[t_sq].t == "carro")
	# il difensore può tenere, frenare o scartare come sempre
	var tipo := "sperona_carro" if contro_carro and d.stato == "corre" else "sperona_cavalli"
	st._attacco = {"a": b.f, "d": d.f, "tipo": tipo, "pen": pen}
	var opz := difese_possibili(d, b)
	if opz.size() > 1 and d.stato == "corre":
		st.richiesta = {"tipo": "difesa", "f": d.f, "attaccante": b.f, "attacco": tipo, "opzioni": opz, "involontario": true}
	else:
		_risolvi_difesa("scarta" if d.stato == "libera" and opz.has("scarta") else "tieni")

## 6.74 bloccata senza via d'uscita: frena quel che può, poi la squadra davanti la colpisce.
func _bloccata(b: Dictionary) -> void:
	var resto := int(b.mf) - int(b.mf_usati)
	var frena := mini(resto, int(b.res))
	if frena > 0:
		b.res = int(b.res) - frena
		b.mf_usati = int(b.mf_usati) + frena
		_log("%s è chiusa e frena (%d)." % [nome(b), frena])
		if int(b.res) <= 0:
			_esaurita(b)
	resto = int(b.mf) - int(b.mf_usati)
	if resto > 0:
		b.mf_usati = b.mf
		var occ := occupazione(b.f)
		var a := P.avanti(b.sq)
		if occ.has(a):
			var d := biga(occ[a].f)
			_log("%s finisce addosso a %s." % [nome(b), nome(d)])
			if d.stato == "corre":
				_sperona_cavalli(d, b, 0, true)
	_chiudi_fase(b)

# ============================================================== armi del General (facoltative)

## 16.5 la squadra travolge l'auriga trascinato: tabella dei danni ai carri, i danni alla ruota diventano
## il doppio delle ferite; l'attaccante non subisce danni.
func _travolgi(a: Dictionary, d: Dictionary, op: Dictionary) -> void:
	if int(op.sq) != a.sq:
		var da: int = a.sq
		a.s_tot = float(a.s_tot) + _delta(da, int(op.sq))
		a.sq = int(op.sq)
		_evento({"k": "muovi", "f": a.f, "da": da, "a": a.sq, "come": "avanti"})
	var r := Dati.danni_carri(somma(dadi(3, "travolge il trascinato", a.f)) + int(a.cdm))
	if r == "difensore" or r == "entrambi":
		var p := Dati.danno_ruota(somma(dadi(2, "ferite", a.f)))
		_log("L'auriga trascinato di %s viene calpestato (%d ferite)." % [nome(d), p * 2])
		_colpi_auriga(d, p * 2)
	else:
		_log("L'auriga trascinato di %s riesce a scansarsi." % nome(d))

func _arma(a: Dictionary, d: Dictionary, t: String, op: Dictionary) -> void:
	match t:
		"polvere":
			a.armi.erase("polvere")
			var ta := somma(dadi(2, "polvere", a.f)) + int(a.cdm)
			if ta < 10 or st.meteo != "sereno":
				_log("La polvere si disperde nel vento.")
				return
			var r := Dati.polvere(somma(dadi(2, "polvere negli occhi", d.f)) + int(d.cdm))
			match r:
				"cade":
					_tirato_giu(d)
				"sbanda_contro":
					var la := 0 if P.corsia(carro_sq(a)) > P.corsia(carro_sq(d)) else 1
					_danno_ruota(a, la, Dati.danno_ruota(somma(dadi(2, "ruota", a.f)) + _mod_falci(d)))
					_danno_ruota(d, 1 - la, Dati.danno_ruota(somma(dadi(2, "ruota", d.f)) + _mod_falci(a)))
				"occhio":
					d.occhio = -1 if P.corsia(carro_sq(a)) < P.corsia(d.sq) else 1
				"sbanda_via":
					_scarto_forzato(d, 1 if P.corsia(carro_sq(a)) < P.corsia(d.sq) else -1)
					if d.stato == "corre":
						_scarto_forzato(d, 1 if P.corsia(carro_sq(a)) < P.corsia(d.sq) else -1)
				"accecato":
					_colpi_auriga(d, 2)
					d.corrotto_vel = int(d.corrotto_vel) + vel_squadra(d) / 2
				"ritorno":
					a.occhio = 1
		"coltello":
			a.armi.erase("coltello")
			var dist: int = int(op.get("dist", 1))
			var tot := somma(dadi(dist, "coltello", a.f)) - int(a.cdm)
			if tot > 3:
				_log("Il coltello manca il bersaglio.")
				return
			var r := Dati.coltello(somma(dadi(2, "coltello", d.f)) + int(d.cdm))
			_effetto_ferita_arma(a, d, r)
		"lancia":
			var ta := somma(dadi(2, "lancia", a.f)) + int(a.cdm)
			if ta < 10:
				_log("La lancia non va a segno.")
				return
			var r := Dati.lancia(somma(dadi(2, "lancia", d.f)))
			_effetto_ferita_arma(a, d, {"grave": "grave", "leggera": "leggera", "ucciso": "ucciso"}[r])

func _effetto_ferita_arma(a: Dictionary, d: Dictionary, r: String) -> void:
	match r:
		"ucciso":
			_log("L'auriga di %s è ucciso!" % nome(d))
			d.ferite = d.ferite_max
			_tirato_giu(d)
			d.auriga = "morto_trascinato"
		"grave":
			_colpi_auriga(d, d6())
		"leggera":
			_colpi_auriga(d, 1)
		"cavallo_leggera":
			_ferisci_cavallo(d, _cavallo_vicino(d, 0), 1, "")
		"cavallo_grave":
			_ferisci_cavallo(d, _cavallo_vicino(d, 0), d6(), "")
		"cavallo_ucciso":
			var i := _cavallo_vicino(d, 0)
			_ferisci_cavallo(d, i, 99, "")

# ============================================================== ribaltamento (base e avanzato)

func _ribalta(b: Dictionary) -> void:
	if b.stato != "corre" and not (b.stato == "libera" and b.carro_presente):
		return
	_evento({"k": "ribalta", "f": b.f, "sq": b.sq})
	if st.opzioni.get("livello", "base") != "avanzato":
		_log("%s si ribalta ed è fuori corsa." % nome(b))
		b.stato = "eliminata"
		b.auriga = "fuori"
		return
	_log("%s si ribalta! Il carro vola via, i cavalli continuano da soli." % nome(b))
	var c := carro_sq(b)
	_da_piazzare({"da": b.sq, "f": b.f})
	var era_trascinato: bool = b.auriga in ["trascinato", "morto_trascinato"]
	b.stato = "libera"
	b.carro_presente = false
	if b.auriga == "carro" or era_trascinato:
		b.auriga = "trascinato" if b.auriga != "morto_trascinato" else "morto_trascinato"
		b.trascinato_tentato = false
	b.flip_sq = b.sq
	b.percorso_flip = [b.sq]
	b.sul_relitto = {}
	if st.attiva == b.f:
		b._in_fuga_resto = int(b.mf) - int(b.mf_usati)
		b._fase = "fuga"
		_continua_fuga(b)
		b._fase = "fatto"

func _da_piazzare(x: Dictionary) -> void:
	if not st.has("relitti_da_piazzare"):
		st.relitti_da_piazzare = []
	st.relitti_da_piazzare.append(x)

func _ritira(b: Dictionary) -> void:
	if b.stato == "corre" and st.opzioni.get("livello", "base") == "avanzato":
		_da_piazzare({"da": b.sq, "f": b.f, "solo": true})
	b.stato = "eliminata"

func _squadra_relitto(b: Dictionary) -> void:
	st.relitti.append({"sq": b.sq, "tipo": "squadra", "f": b.f, "turno": st.turno})
	if b.auriga == "trascinato":
		var d := P.indietro(b.sq)
		b.auriga = "appiedato"
		b.app_sq = d if d >= 0 else b.sq
		b.app_turno = st.turno
	b.stato = "eliminata"
	_evento({"k": "squadra_relitto", "f": b.f})

func _piazza_relitti() -> void:
	var l: Array = st.get("relitti_da_piazzare", [])
	st.erase("relitti_da_piazzare")
	for x in l:
		var b := biga(x.f)
		var t := somma(dadi(2, "dove cade il carro", x.f))
		var mv: Array = Dati.RELITTO[t]
		_tabella("relitto", t, 0, x.f)
		var sq: int = int(x.da)
		var L := P.corsia(sq) + int(mv[0])
		L = clampi(L, 1, 8)
		var s := P.intervallo(sq).x + 0.002
		var dest := P.casella_a(L, s, P.in_griglia(sq))
		if dest < 0:
			dest = sq
		for i in int(mv[1]):
			dest = P.avanti(dest)
		st.relitti.append({"sq": dest, "tipo": "carro", "f": x.f, "turno": st.turno})
		_log("Il carro di %s si schianta più avanti." % nome(b))
		_evento({"k": "relitto", "f": x.f, "sq": dest})
		# 12.4 se cade su una biga, la colpisce
		var occ := occupazione()
		if occ.has(dest):
			var d := biga(occ[dest].f)
			if d.stato == "corre":
				var tiro := somma(dadi(2, "il relitto colpisce", d.f))
				if occ[dest].t == "squadra":
					var p := Dati.ferita_cavallo(tiro)
					if p > 0:
						_ferisci_cavallo(d, _cavallo_robusto_o(d), p, "")
				else:
					var r := Dati.danni_carri(somma(dadi(3, "il relitto colpisce", d.f)) - int(d.cdm))
					if r == "difensore" or r == "entrambi":
						_danno_ruota(d, 0, Dati.danno_ruota(tiro))

func _cavallo_robusto_o(d: Dictionary) -> int:
	return _cavallo_piu_robusto(d)

# ============================================================== squadre in fuga e trascinati (avanzato)

func _muovi_libera(b: Dictionary) -> void:
	b._in_fuga_resto = vel_squadra(b)
	b.mf_tot = b._in_fuga_resto
	b.mf = b._in_fuga_resto
	b.mf_usati = 0
	b.percorso_flip = [b.sq]
	b.flip_sq = b.sq
	_continua_fuga(b)

func _continua_fuga(b: Dictionary) -> void:
	var n: int = int(b.get("_in_fuga_resto", 0))
	b._in_fuga_resto = 0
	for i in n:
		if b.stato != "libera":
			return
		var occ := occupazione(b.f)
		var a := P.avanti(b.sq)
		var dest := -1
		if not occ.has(a) and relitto_in(a).is_empty():
			dest = a
		else:
			for v in [1, -1]:
				var t := P.cambio_corsia(b.sq, v)
				if t >= 0 and not occ.has(t) and not occ.has(P.indietro(t)) and relitto_in(t).is_empty():
					dest = t
					break
			if dest < 0 and not occ.has(a):
				dest = a      # deve passare sul relitto
		if dest < 0:
			break
		var da: int = b.sq
		b.s_tot = float(b.s_tot) + _delta(da, dest)
		b.sq = dest
		b.percorso_flip.append(dest)
		if b.auriga == "trascinato":
			b._trascinato_mosso = true
		_evento({"k": "muovi", "f": b.f, "da": da, "a": dest, "come": "fuga"})
		if not relitto_in(dest).is_empty():
			if b.auriga == "trascinato":
				_log("L'auriga di %s, trascinato sopra il relitto, muore." % nome(b))
				b.auriga = "morto_trascinato"
			var t := somma(dadi(3, "la squadra sul relitto", b.f)) + (3 if relitto_in(dest).tipo == "squadra" else 0)
			var r := Dati.sul_relitto(t)
			if r == "zoppi" or r == "zoppi_gravi":
				for k in b.cavalli.size():
					var x := d6() - (3 if r == "zoppi" else 0)
					if x > 0:
						_ferisci_cavallo(b, k, x, "")
		for d in appiedati_in(dest):
			d.auriga = "morto"
			_log("I cavalli di %s travolgono l'auriga a piedi di %s." % [nome(b), nome(d)])
		if b.carro_presente:
			_controlla_curva(b)
		_segnalini(b)
		_controlla_arrivo(b)

func _fine_fase_avanzata(b: Dictionary) -> void:
	# trascinati (16.2-16.3): nella fase del ribaltamento l'auriga prova a tagliare le redini, poi in ogni fase
	# in cui viene trascinato prende metà di un dado di colpi
	for d in st.bighe:
		if d.stato != "libera" or d.auriga != "trascinato":
			continue
		if not d.trascinato_tentato:
			d.trascinato_tentato = true
			var t := somma(dadi(2, "tagliare le redini", d.f)) - int(d.dm)
			if t <= ferite_rimaste(d):
				var dist: int = d.percorso_flip.size() - 1
				var k := clampi(t, 0, maxi(0, dist))
				var pos: int = d.percorso_flip[mini(k, d.percorso_flip.size() - 1)]
				d.auriga = "appiedato"
				d.app_sq = P.indietro(pos) if P.indietro(pos) >= 0 else pos
				d.app_turno = st.turno
				d._trascinato_mosso = false
				_log("L'auriga di %s taglia le redini e rotola sulla sabbia." % nome(d))
				_evento({"k": "libero", "f": d.f, "sq": d.app_sq})
				continue
		if d.get("_trascinato_mosso", false):
			d._trascinato_mosso = false
			var p := d6()
			_evento({"k": "dadi", "v": [p], "motivo": "trascinato", "f": d.f})
			var colpi := ceili(p / (3.0 if st.meteo == "fango" else 2.0))
			_log("L'auriga di %s, trascinato, prende %d colpi." % [nome(d), colpi])
			_colpi_auriga(d, colpi)

func _fine_turno() -> void:
	# aurighi a piedi (17.2-17.3): verso il muro più vicino, poi provano a scavalcarlo
	for b in st.bighe:
		if b.auriga != "appiedato" or int(b.app_turno) >= st.turno:
			continue
		var passi := ceili(ferite_rimaste(b) / (3.0 if st.meteo == "fango" else 2.0))
		var verso := -1 if P.corsia(b.app_sq) <= 4 else 1
		for i in passi:
			var L := P.corsia(b.app_sq)
			if (verso < 0 and L == 1) or (verso > 0 and L == 8):
				b.app_sq = P.avanti(b.app_sq)
				var t := d6()
				if t % 2 == 0:
					b.auriga = "salvo"
					_log("L'auriga di %s scavalca il muro e si mette in salvo." % nome(b))
					_evento({"k": "salvo", "f": b.f})
					break
			else:
				var t2 := P.di_lato(b.app_sq, verso)
				if t2 >= 0:
					b.app_sq = t2
		_evento({"k": "appiedato", "f": b.f, "sq": b.app_sq})
	if st.turno_finale:
		_classifica_finale()
		return
	# controllo di partecipanti
	var vive := 0
	for b in st.bighe:
		if in_gara(b) and _puo_vincere(b):
			vive += 1
	if vive == 0:
		_classifica_finale()
		return
	st.fase = "velocita"
	_nuovo_turno()

# ============================================================== giri e arrivo

## Delfini e uova (10.1): la prima biga che lascia un rettilineo ed entra in curva toglie un segnalino.
func _segnalini(b: Dictionary) -> void:
	var s: float = b.s_tot
	var soglie := [1.0, 3.0, 5.0, 7.0, 9.0]
	var tolti: int = 6 - int(st.segnalini.delfini) - int(st.segnalini.uova)
	if tolti < soglie.size() and s >= soglie[tolti]:
		if tolti % 2 == 0:
			st.segnalini.delfini = int(st.segnalini.delfini) - 1
			_log("%s entra per prima in curva: si gira un delfino (ne restano %d)." % [nome(b), st.segnalini.delfini])
			_evento({"k": "segnalino", "tipo": "delfino", "resta": st.segnalini.delfini})
		else:
			st.segnalini.uova = int(st.segnalini.uova) - 1
			_log("%s entra per prima in curva: si toglie un uovo (ne restano %d)." % [nome(b), st.segnalini.uova])
			_evento({"k": "segnalino", "tipo": "uovo", "resta": st.segnalini.uova})
		if int(st.segnalini.delfini) == 0 and int(st.segnalini.uova) == 1:
			_log("Ultimo rettilineo!")

const TRAGUARDO := 11.0

func _puo_vincere(b: Dictionary) -> bool:
	return b.auriga in ["carro", "trascinato"]

func _controlla_arrivo(b: Dictionary) -> void:
	if not in_gara(b) or not b.arrivo.is_empty():
		return
	if float(b.s_tot) < TRAGUARDO:
		return
	if not _puo_vincere(b):
		# squadra senza auriga: esce di pista
		b.stato = "eliminata"
		return
	var resto: int = int(b.mf) - int(b.mf_usati) if b.stato == "corre" else int(b.get("_in_fuga_resto", 0))
	b.arrivo = {"turno": st.turno, "resto": resto, "estrazione": st.ordine.find(b.f)}
	b.stato = "arrivata"
	if not st.turno_finale:
		st.turno_finale = true
		_log("%s taglia per prima il traguardo! Questo è l'ultimo turno." % nome(b))
	else:
		_log("%s taglia il traguardo." % nome(b))
	_evento({"k": "arrivo", "f": b.f})
	st.arrivi.append(b.f)
	if st.attiva == b.f:
		b.mf_usati = b.mf
		b._fase = "fatto"

func _controlla_arrivo_turno() -> void:
	pass

func _classifica_finale() -> void:
	var arrivate := []
	var altre := []
	for b in st.bighe:
		if not b.arrivo.is_empty():
			# l'auriga trascinato deve essere vivo alla fine del turno (16.4)
			if b.auriga in ["carro", "trascinato"] or b.stato == "arrivata":
				arrivate.append(b)
		elif in_gara(b) and _puo_vincere(b):
			altre.append(b)
	arrivate.sort_custom(func(x, y):
		if int(x.arrivo.turno) != int(y.arrivo.turno):
			return int(x.arrivo.turno) < int(y.arrivo.turno)
		if int(x.arrivo.resto) != int(y.arrivo.resto):
			return int(x.arrivo.resto) > int(y.arrivo.resto)
		return int(x.arrivo.estrazione) < int(y.arrivo.estrazione))
	altre.sort_custom(func(x, y): return float(x.s_tot) > float(y.s_tot))
	var cl := []
	for b in arrivate + altre:
		cl.append(b.f)
	st.classifica = cl
	st.finita = true
	st.fase = "finita"
	if cl.size() > 0:
		_log("Vince %s! Tra gli applausi del Circo Massimo." % nome(biga(cl[0])))
	else:
		_log("Nessuna biga arriva al traguardo.")
	_evento({"k": "fine", "classifica": cl})

## Distacco in caselle tra due bighe in classifica (esperienza della campagna, 23.1).
func distacco(a: String, b: String) -> int:
	var x := biga(a)
	var y := biga(b)
	if y.is_empty():
		return 99
	if not x.arrivo.is_empty() and not y.arrivo.is_empty() and int(x.arrivo.turno) == int(y.arrivo.turno):
		return int(x.arrivo.resto) - int(y.arrivo.resto)
	var ds := float(x.s_tot) - float(y.s_tot)
	return int(round(ds / 0.0295)) + (int(x.arrivo.get("resto", 0)) if not x.arrivo.is_empty() else 0)

# ============================================================== preparazione

## Preparazione con i 4 punti (3.6): pp = {auriga, carro, velocita, resistenza} ciascuno 0..2, somma 4.
func prepara(f: String, pp: Dictionary) -> void:
	var b := biga(f)
	var ka: int = clampi(int(pp.get("auriga", 1)), 0, 2)
	var kc: int = clampi(int(pp.get("carro", 1)), 0, 2)
	var kv: int = clampi(int(pp.get("velocita", 1)), 0, 2)
	var kr: int = clampi(int(pp.get("resistenza", 1)), 0, 2)
	b.dm = ka; b.cdm = ka; b.dm_base = ka
	var t := d6()
	b.ferite_max = Dati.FERITE_AURIGA[mini(8, t + ka)]
	b.carro = kc
	var tv := d6()
	b.cavalli = []
	for ch in Dati.VELOCITA_SQUADRA[kv][tv - 1]:
		b.cavalli.append({"v": int(ch), "persi": 0, "morto": false, "via": false})
	var tr := d6()
	b.res_max = Dati.RESISTENZA[kr][tr - 1]
	b.res = b.res_max
	b.punti = {"auriga": ka, "carro": kc, "velocita": kv, "resistenza": kr}
	b.preparata = true
	_evento({"k": "dadi", "v": [t, tv, tr], "motivo": "preparazione", "f": f})
	_log("%s: auriga %+d (%d ferite), carro %s, cavalli %s, resistenza %d." % [nome(b), ka, b.ferite_max,
		["leggero", "normale", "pesante"][kc], Dati.VELOCITA_SQUADRA[kv][tv - 1], b.res_max])

## Preparazione dettagliata del General (32 punti): sp = {cavalli:[4], dm, ferite, frusta, ruote:[2], res, falci, armi:{}}
func prepara_dettagliata(f: String, sp: Dictionary) -> void:
	var b := biga(f)
	b.cavalli = []
	for v in sp.cavalli:
		b.cavalli.append({"v": int(v), "persi": 0, "morto": false, "via": false})
	b.dm = int(sp.dm); b.cdm = b.dm; b.dm_base = b.dm
	b.ferite_max = int(sp.ferite)
	b.frusta = sp.frusta != ""
	b.frusta_lunga = sp.frusta == "lunga"
	b.ruote_max = [int(sp.ruote[0]), int(sp.ruote[1])]
	b.res_max = int(sp.res); b.res = b.res_max
	b.falci = str(sp.falci)
	b.carro = 2 if b.falci != "" else 1
	b.armi = sp.get("armi", {}).duplicate()
	b.punti = sp.duplicate(true)
	b.preparata = true
	_log("%s si prepara con le specifiche dettagliate." % nome(b))

static func costo_dettagliato(sp: Dictionary) -> int:
	var c := 0
	for v in sp.cavalli:
		c += Dati.costo_cavallo(int(v))
	c += Dati.COSTO_MODIFICATORE[int(sp.dm)]
	c += Dati.FERITE_SPEC.get(int(sp.ferite), 0)
	c += Dati.COSTO_FRUSTA.get(sp.frusta, 0)
	c += Dati.RUOTA_SPEC.get(int(sp.ruote[0]), 0) + Dati.RUOTA_SPEC.get(int(sp.ruote[1]), 0)
	c += Dati.costo_resistenza(int(sp.res))
	c += Dati.COSTO_FALCI.get(sp.falci, 0)
	for k in sp.get("armi", {}):
		if sp.armi[k]:
			c += Dati.COSTO_ARMI[k]
	return c

static func dettagliata_valida(sp: Dictionary) -> String:
	var v: Array = sp.cavalli
	if v.size() != 4:
		return "Servono quattro cavalli."
	if int(v[3]) > int(v[0]):
		return "Il quarto cavallo non può essere più veloce del primo."
	if int(v[1]) > int(v[3]):
		return "Il secondo cavallo non può essere più veloce del quarto."
	if int(v[2]) > int(v[1]):
		return "Il terzo cavallo non può essere più veloce del secondo."
	if costo_dettagliato(sp) > 32:
		return "Hai speso %d punti su 32." % costo_dettagliato(sp)
	return ""

# ============================================================== risposte

func rispondi(r: Dictionary) -> String:
	var q: Dictionary = st.richiesta
	if q.is_empty():
		return "nessuna richiesta"
	match q.tipo:
		"preparazione":
			var f: String = r.f
			if not q.attese.has(f):
				return "non tocca a te"
			if r.has("dettagliata"):
				prepara_dettagliata(f, r.dettagliata)
			else:
				prepara(f, r.get("pp", {}))
			q.attese.erase(f)
			if q.attese.is_empty():
				st.richiesta = {}
		"velocita":
			var f: String = r.f
			if not q.attese.has(f):
				return "non tocca a te"
			var b := biga(f)
			b.scritta = clampi(int(r.v), 0, vel_massima(b))
			b.sforzo_s = bool(r.get("s", false))
			q.attese.erase(f)
			if q.attese.is_empty():
				st.richiesta = {}
		"sforzo":
			rispondi_sforzo(bool(r.get("si", false)))
		"passo":
			rispondi_passo(r.op)
		"difesa":
			rispondi_difesa(str(r.get("r", "tieni")))
		"extra":
			rispondi_extra(bool(r.get("si", false)))
		"relitto":
			rispondi_relitto(bool(r.get("si", true)))
	avanza()
	return ""

## Chi deve rispondere alla richiesta in corso (fazioni).
func in_attesa() -> Array:
	var q: Dictionary = st.richiesta
	if q.is_empty():
		return []
	if q.has("attese"):
		return q.attese.duplicate()
	return [q.f]

# ============================================================== skullduggery (campagna)

func _applica_droga(b: Dictionary) -> void:
	var dr: Dictionary = b.droga
	b.droga = {}
	var netto := int(dr.speso) - int(dr.sicurezza)
	if netto < 500:
		_log("Qualcuno ha provato a drogare i cavalli di %s, ma le guardie vegliavano." % nome(b))
		return
	var punti := netto / 500
	for k in punti:
		var i := _cavallo_piu_robusto(b)
		b.cavalli[i].persi = int(b.cavalli[i].persi) + 1
		b.cavalli[i].drogato = int(b.cavalli[i].get("drogato", 0)) + 1
	_log("I cavalli di %s sono stati drogati! (%d punti di ferita)" % [nome(b), punti])

func _applica_sabotaggio(b: Dictionary) -> void:
	var sb: Dictionary = b.sabotaggio
	b.sabotaggio = {}
	var diff := int(sb.speso) - int(sb.sicurezza)
	if diff <= 0:
		_log("Un sabotaggio del carro di %s è stato sventato." % nome(b))
		return
	var t := d6()
	if t * 100 > diff:
		_log("Il sabotatore non è riuscito a mettere le mani sul carro di %s." % nome(b))
		return
	var punti := 2 + maxi(0, (diff - 1000) / 1000)
	_danno_ruota(b, 0, punti)
	_log("La ruota di %s è stata manomessa!" % nome(b))
