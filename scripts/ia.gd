class_name IA
extends RefCounted
## Gli aurighi guidati dal computer. Seguono i consigli dell'articolo «Flipping Out» (The General, vol. 17 n. 5)
## e del regolamento:
## - quattro costruzioni tipiche del carro (Flashing Hooves, Lasting Pleasure, Horse With No Name, Thunderfoot);
## - curve: meglio passarle tutte in un turno; dentro e poi larghi, non la corsia 1 a ogni costo;
## - in mezzo al gruppo vicino a una curva si scrivono uno o due passi in più, da spendere frenando o attaccando;
## - la resistenza va finita sul traguardo, non prima; la frusta solo se la resistenza basta;
## - niente vendette: si attacca chi può battere, quando i passi avanzano o il bersaglio è vulnerabile
##   (corsie 1 e 8, in curva, appena uscito da una curva interna, modificatore negativo, senza vie di fuga);
## - la frustata ai cavalli è l'attacco più sicuro; quella all'auriga rischia la frusta.
## Ogni auriga ha un carattere (prudenza e aggressività) che varia le scelte.

const PASSO_S := 0.0295     # avanzamento medio di una casella in rettilineo

var m: Motore
var P: Pista
var _memo := {}
var _occ := {}
var _b: Dictionary
var _M := 0
var _w := 0.5
var _relitti := {}
var _vm := 0
var _car := {}

func _init(motore: Motore) -> void:
	m = motore
	P = m.P

static func carattere(f: String) -> Dictionary:
	# fisso per fazione, così ogni colore ha il suo stile
	var tab := {
		"russata": {"aggr": 0.75, "prud": 0.45, "tipo": "veloce"},
		"albata": {"aggr": 0.35, "prud": 0.70, "tipo": "resistente"},
		"prasina": {"aggr": 0.55, "prud": 0.55, "tipo": "equilibrato"},
		"veneta": {"aggr": 0.60, "prud": 0.50, "tipo": "veloce"},
		"aurata": {"aggr": 0.85, "prud": 0.40, "tipo": "falciatore"},
		"purpurea": {"aggr": 0.45, "prud": 0.60, "tipo": "resistente"},
		"flammea": {"aggr": 0.70, "prud": 0.35, "tipo": "veloce"},
		"caerulea": {"aggr": 0.50, "prud": 0.65, "tipo": "equilibrato"},
	}
	return tab.get(f, {"aggr": 0.5, "prud": 0.5, "tipo": "equilibrato"})

# ============================================================== risposta generica

func decidi(f: String) -> Dictionary:
	var q: Dictionary = m.st.richiesta
	var b := m.biga(f)
	match q.tipo:
		"preparazione":
			if q.get("specifiche", false):
				return {"f": f, "dettagliata": specifiche(f)}
			return {"f": f, "pp": punti(f)}
		"velocita":
			return {"f": f, "v": velocita(b), "s": true}
		"sforzo":
			return {"si": sforzo(b)}
		"passo":
			return {"op": passo(b)}
		"difesa":
			return {"r": difesa(b, q)}
		"extra":
			return {"si": extra(b)}
		"relitto":
			return {"si": int(b.res) > 12}
	return {}

# ============================================================== preparazione

func punti(f: String) -> Dictionary:
	match carattere(f).tipo:
		"veloce":
			return {"auriga": 2, "carro": 0, "velocita": 2, "resistenza": 0}
		"resistente":
			return {"auriga": 1, "carro": 0, "velocita": 1, "resistenza": 2}
		"falciatore":
			return {"auriga": 1, "carro": 2, "velocita": 1, "resistenza": 0}
	return {"auriga": 1, "carro": 1, "velocita": 1, "resistenza": 1}

func specifiche(f: String) -> Dictionary:
	var sp := {"cavalli": [7, 6, 5, 6], "dm": 1, "ferite": 6, "frusta": "normale", "ruote": [6, 6], "res": 45, "falci": "", "armi": {}}
	if carattere(f).tipo == "falciatore":
		sp = {"cavalli": [6, 5, 4, 5], "dm": 1, "ferite": 6, "frusta": "normale", "ruote": [8, 8], "res": 30, "falci": "entrambe", "armi": {}}
	while Motore.costo_dettagliato(sp) > 32:
		sp.res = int(sp.res) - 5
	return sp

# ============================================================== quanto correre

func _resto_gara(b: Dictionary) -> float:
	return maxf(0.0, Motore.TRAGUARDO - float(b.s_tot)) / PASSO_S

func _peso_resistenza(b: Dictionary) -> float:
	# quanto vale un punto di resistenza: poco se ne avanza, molto se scarseggia
	var turni := maxf(1.0, _resto_gara(b) / maxf(8.0, float(m.vel_massima(b))))
	var per_turno := float(b.res) / turni
	if _resto_gara(b) < 40.0:
		return 0.15
	if per_turno > 6.0: return 0.25
	if per_turno > 3.5: return 0.45
	if per_turno > 2.0: return 0.75
	return 1.2

func velocita(b: Dictionary) -> int:
	var vmax := maxi(0, m.vel_massima(b) - int(b.meno_prossimo))
	if vmax <= 0:
		return 0
	var car := carattere(b.f)
	var migliore := vmax
	var best := -INF
	var prima = m.st.turno == 1
	for v in [vmax, vmax - 1, vmax - 2, vmax - 3, vmax - 5, vmax - 8, vmax - 12]:
		if v < 0:
			continue
		var mf = v
		if prima:
			mf = maxi(0, v - 3)
		var p := piano(b, mf, false)
		var val: float = p.valore - (0.02 * (vmax - v))
		if mf >= 14:
			val -= _rischio_ruote(b) * _costo_ribalta(b)
		if val > best:
			best = val
			migliore = v
	# in mezzo al gruppo vicino a una curva: uno o due passi di riserva (si spendono frenando o attaccando)
	var vicini := _vicini(b, 3)
	if vicini >= 2 and P.alla_curva(b.sq) < vmax + 4:
		migliore = mini(vmax, migliore + (2 if car.aggr > 0.6 else 1))
	return migliore

## Probabilità che una ruota danneggiata ceda in un controllo (7.43: due dadi minori dei danni).
func _rischio_ruote(b: Dictionary) -> float:
	var p := 0.0
	for i in 2:
		var d := int(b.ruote[i])
		if d <= 0:
			continue
		var minori := 0
		for a in range(1, 7):
			for c in range(1, 7):
				if a + c < d:
					minori += 1
		p = 1.0 - (1.0 - p) * (1.0 - minori / 36.0)
	return p

## Quanto costa ribaltarsi, in caselle: tutta la corsa che resta (fino a un massimo).
func _costo_ribalta(b: Dictionary) -> float:
	return clampf(_resto_gara(b) * 0.7, 25.0, 90.0)

func _vicini(b: Dictionary, raggio: int) -> int:
	var n := 0
	for d in m.st.bighe:
		if d.f == b.f or not m.in_gara(d):
			continue
		if absf(float(d.s_tot) - float(b.s_tot)) < raggio * PASSO_S and absi(P.corsia(d.sq) - P.corsia(b.sq)) <= 2:
			n += 1
	return n

func sforzo(b: Dictionary) -> bool:
	var w := _peso_resistenza(b)
	if int(b.res) < 6:
		return false
	# con una ruota danneggiata la frusta che porta a 14 passi o più fa controllare la ruota (7.41)
	if _rischio_ruote(b) > 0.0 and int(b.scritta) < 14 and _resto_gara(b) > 15.0:
		return false
	# a fine corsa si usa tutta la resistenza
	if _resto_gara(b) < 45.0:
		return true
	if w > 0.7:
		return false
	# confronta il piano con 3.5 passi in più
	var base := piano(b, int(b.scritta), false)
	var piu := piano(b, int(b.scritta) + 3, false)
	return piu.valore - 3.5 * w > base.valore + 0.5

func extra(b: Dictionary) -> bool:
	# il passo in più regalato: utile in rettilineo, pericoloso vicino a una curva
	return P.alla_curva(b.sq) > m.vel_massima(b) + 2

# ============================================================== pianificazione dei passi

## Miglior sequenza di passi con esattamente M passi (frenando quelli che avanzano).
## reale: considera le bighe in pista (durante la mossa) o la pista libera (per scegliere la velocità).
func piano(b: Dictionary, M: int, reale := true) -> Dictionary:
	_memo = {}
	_b = b
	_M = M
	_occ = m.occupazione(b.f) if reale else {}
	_w = _peso_resistenza(b)
	_relitti = {}
	for r0 in m.st.relitti:
		_relitti[int(r0.sq)] = true
	_vm = m.vel_massima(b)
	_car = carattere(b.f)
	var tot := int(b.mf_tot) if reale and b.mosso else M
	var gia: int = int(b.mf_usati) if reale and b.mosso else 0
	var r := _cerca(b.sq, gia, mini(int(b.curva_min) if reale and b.mosso else 99, _sicura_qui(b)), tot, M + gia, b.get("niente_interno", false) and reale)
	return r

func _sicura_qui(b: Dictionary) -> int:
	var s := 99
	for q in [b.sq, P.indietro(b.sq)]:
		if q >= 0 and P.in_curva(q):
			s = mini(s, m._sicura(q))
	return s

func _cerca(sq: int, usati: int, smin: int, tot: int, lim: int, no_int: bool) -> Dictionary:
	var key := sq * 100000 + usati * 1000 + mini(smin, 99)
	if _memo.has(key):
		return _memo[key]
	var resto := lim - usati
	# fermarsi qui frenando quel che resta
	var best := {"valore": _valuta(sq, smin, tot, resto), "azioni": []}
	if resto > 0:
		var cand := []
		var a := P.avanti(sq)
		cand.append([a, 1, "avanti"])
		cand.append([P.cambio_corsia(sq, 1), 1, "esterna"])
		if resto >= 2 and not no_int:
			cand.append([P.cambio_corsia(sq, -1), 2, "interna"])
		for c in cand:
			var t: int = c[0]
			if t < 0 or int(c[1]) > resto:
				continue
			if _occ.has(t):
				continue
			if c[2] != "avanti":
				var tc := P.indietro(t)
				if tc < 0 or _occ.has(tc):
					continue
			var s2 := smin
			if P.in_curva(t):
				s2 = mini(s2, m._sicura(t))
			var r := _cerca(t, usati + int(c[1]), s2, tot, lim, no_int)
			var v: float = r.valore
			if _relitti.has(t):
				v -= 25.0
			if v > best.valore:
				var az := [{"k": c[2], "sq": t}]
				az.append_array(r.azioni)
				best = {"valore": v, "azioni": az}
	_memo[key] = best
	return best

func _valuta(sq: int, smin: int, tot: int, resto: int) -> float:
	var b := _b
	var w := _w
	var prog := (P.mezzo(sq) - P.mezzo(b.sq))
	if prog < -2.0: prog += 4.0
	if prog > 2.0: prog -= 4.0
	var v := prog / PASSO_S
	# frenare costa resistenza
	v -= resto * w
	if resto > int(b.res):
		v -= 50.0
	# sforzo in curva
	if smin < 99 and tot > smin:
		var punti := tot - smin
		v -= punti * w
		v -= rischio(punti, int(b.cdm), P.corsia(sq)) * (1.0 + float(_car.prud))
		# lo sforzo in curva fa controllare le ruote danneggiate
		v -= _rischio_ruote(b) * _costo_ribalta(b)
		if int(b.res) <= 0:
			v -= 200.0
	# posizione per la prossima curva: corsia adatta alla velocità che si avrà
	var dc := P.alla_curva(sq)
	var vm := _vm
	if dc >= 0 and dc < vm + 2:
		var L := P.corsia(sq)
		var s_l: int = Dati.SICURE[L - 1]
		if s_l < vm:
			v -= (vm - s_l) * 0.25 * (1.0 - float(_car.aggr) * 0.5)
		else:
			# la corsia giusta è la più interna che regge (quasi) la propria velocità: ogni corsia più
			# esterna allunga la curva di 3 caselle senza far andare più forte
			var giusta := 8
			for k in range(1, 9):
				if Dati.SICURE[k - 1] >= vm - 1:
					giusta = k
					break
			v -= maxi(0, L - giusta) * 1.3
		if L == 8:
			v -= 1.5   # contro il muro una sbandata o uno scarto ribaltano
	# arrivo
	if float(b.s_tot) + prog >= Motore.TRAGUARDO:
		v += 30.0
	return v

## Costo atteso della tabella dello sforzo con quei punti (3 dadi meno il modificatore).
static var _cache_rischio := {}
static func rischio(punti: int, cdm: int, corsia := 4) -> float:
	var k := punti * 1000 + (cdm + 50) * 10 + clampi(corsia, 1, 8)
	if _cache_rischio.has(k):
		return _cache_rischio[k]
	var costi := {"-": 0.0, "S": 2.0, "SS": 4.5, "J": 4.0, "LH": 5.0, "RH": 5.0, "FP": 70.0}
	# vicino al muro esterno la sbandata diventa un ribaltamento
	if corsia >= 8:
		costi.S = 70.0
	if corsia >= 7:
		costi.SS = 70.0
	var tot := 0.0
	for a in range(1, 7):
		for b in range(1, 7):
			for c in range(1, 7):
				tot += costi[Dati.sforzo_curva(a + b + c - cdm, punti)]
	var r := tot / 216.0
	_cache_rischio[k] = r
	return r

# ============================================================== il passo da fare adesso

func passo(b: Dictionary) -> Dictionary:
	var opz := m.opzioni_passo(b)
	var resto := int(b.mf) - int(b.mf_usati)
	var p := piano(b, resto, true)
	# attacchi: se conviene più dell'avanzata che costa
	var att := _miglior_attacco(b, opz, p, resto)
	if not att.is_empty():
		return att
	if p.azioni.size() > 0:
		var a: Dictionary = p.azioni[0]
		for o in opz:
			if o.k == a.k and int(o.sq) == int(a.sq):
				return o
	# niente movimento utile: frena, oppure sbanda, oppure qualsiasi cosa
	for o in opz:
		if o.k == "freno":
			return o
	for o in opz:
		if o.k == "sbandata":
			return o
	for o in opz:
		if o.k != "attacco":
			return o
	return opz[0] if opz.size() > 0 else {}

func _rivale(b: Dictionary, d: Dictionary) -> float:
	# quanto conviene colpire d: più è avanti o vicino in classifica, più vale
	var diff := float(d.s_tot) - float(b.s_tot)
	var val := 1.0
	if diff > 0:
		val += 1.0 + minf(diff / PASSO_S, 30.0) * 0.05
	elif diff > -8 * PASSO_S:
		val += 0.5
	else:
		val -= 0.6
	# chi è già fuori dalla corsa non vale la fatica
	if d.stato != "corre" or m.vel_massima(d) < 8:
		val -= 0.8
	return val

func _miglior_attacco(b: Dictionary, opz: Array, p: Dictionary, resto: int) -> Dictionary:
	var car := carattere(b.f)
	var att := opz.filter(func(o): return o.k == "attacco")
	if att.is_empty():
		return {}
	# quanto costa togliere un passo al movimento
	var p2 := piano(b, resto - 1, true)
	var costo: float = maxf(0.0, p.valore - p2.valore)
	var best := {}
	var bv = 0.6 + (1.0 - car.aggr) * 1.5
	for o in att:
		var d := m.biga(o.bersaglio)
		var v := _rivale(b, d)
		var vuln := 0.0
		var Ld := P.corsia(d.sq)
		if Ld == 1 or Ld == 8: vuln += 1.0
		if P.in_curva(d.sq): vuln += 0.8
		if int(d.cdm) < 0: vuln += 0.8
		if m.difese_possibili(d, b).size() <= 1: vuln += 1.0
		var g := 0.0
		match o.tipo:
			"frusta_cavalli":
				# il trucco dei giocatori esperti: frustare i cavalli di chi sta per entrare in curva, così
				# al turno dopo deve aggiungere passi e la prende troppo forte
				g = 0.5
				var dc := P.alla_curva(d.sq)
				var sic_d: int = Dati.SICURE[Ld - 1]
				if P.in_curva(d.sq) or (dc >= 0 and dc < m.vel_massima(d) + 4):
					g += 0.9 + (1.2 if m.vel_massima(d) > sic_d else 0.4)
			"frusta_auriga":
				g = 1.0 + vuln * 1.2 - (1.5 if _resto_gara(b) > 60.0 else 0.6)
			"sperona_cavalli":
				g = [0.2, 1.0, 2.4][int(b.carro)] + vuln * 0.4
			"sperona_carro":
				g = [-1.5, 0.3, 1.8][int(b.carro)] + ([1.0, 0.0, -1.0][int(d.carro)])
			"travolgi":
				g = 0.5
			_:
				g = 1.2
		var tot = g * v * (0.5 + car.aggr) - costo
		if tot > bv:
			bv = tot
			best = o
	return best

# ============================================================== difesa

func difesa(b: Dictionary, q: Dictionary) -> String:
	var opz: Array = q.get("opzioni", ["tieni"])
	if opz.size() <= 1:
		return "tieni"
	var tipo: String = q.get("attacco", "")
	var a := m.biga(q.get("attaccante", ""))
	var w := _peso_resistenza(b)
	# la frustata ai cavalli fa poco, salvo vicino a una curva (passi in più obbligati al turno dopo)
	if tipo == "frusta_cavalli":
		var dc := P.alla_curva(b.sq)
		if not (P.in_curva(b.sq) or (dc >= 0 and dc < m.vel_massima(b) + 4)):
			return "tieni"
	if tipo == "sperona_carro" and int(b.carro) == 2 and not a.is_empty() and int(a.carro) < 2:
		return "tieni"
	# scartare costa passi del turno dopo, frenare 2 di resistenza
	if opz.has("scarta"):
		var verso := 1 if P.corsia(m.carro_sq(a)) < P.corsia(b.sq) else -1
		var t := P.cambio_corsia(b.sq, verso)
		var pericolo := verso < 0 and P.in_curva(t) and int(b.velocita_corrente) > m._sicura(t)
		if not pericolo:
			return "scarta"
	if opz.has("frena") and int(b.res) > 6 and w < 1.0:
		return "frena"
	return "tieni"
