class_name Pista
extends RefCounted
## La pista del tabellone: 8 corsie, due rettilinei da 34 caselle, due curve con le caselle sfalsate
## (6, 9, 12, 15, 18, 21, 24, 27 dalla corsia 1 alla 8, compresa la casella numerata) e la griglia di
## partenza grigia. Ogni casella ha un intervallo di avanzamento [s0, s1] lungo la pista (0-1 rettilineo
## in basso, 1-2 curva destra, 2-3 rettilineo in alto, 3-4 curva sinistra; la griglia è negativa), che serve
## a stabilire chi è «accanto», «davanti», «dietro» anche nelle curve.
## Le coordinate x, y sono i pixel del tabellone originale (5860 x 2903).

const EPS := 0.0025

var c: Array = []          # caselle (Dictionary)
var corsie := {}           # corsia -> Array di id in ordine di marcia (ciclico)
var griglia := {}          # corsia -> Array di id della griglia, dalla più lontana alla più vicina
var W := 5860.0
var H := 2903.0
var XL := 1626.0
var XR := 4788.0
var CY := 1045.0
var _pos := {}             # id -> indice nella sua corsia (o nella griglia)

static var _istanza: Pista = null

static func carica() -> Pista:
	if _istanza == null:
		_istanza = Pista.new()
		_istanza._leggi("res://assets/pista.json")
	return _istanza

func _leggi(percorso: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	W = d.W; H = d.H; XL = d.XL; XR = d.XR; CY = d.CY
	c = d.caselle
	for k in d.corsie:
		corsie[int(k)] = []
		for i in d.corsie[k]:
			corsie[int(k)].append(int(i))
	for k in d.griglia:
		griglia[int(k)] = []
		for i in d.griglia[k]:
			griglia[int(k)].append(int(i))
	for L in corsie:
		for j in corsie[L].size():
			_pos[corsie[L][j]] = j
	for L in griglia:
		for j in griglia[L].size():
			_pos[griglia[L][j]] = -1 - j
	for q in c:
		q.id = int(q.id); q.lane = int(q.lane); q.sicura = int(q.sicura)

func n_caselle() -> int:
	return c.size()

func corsia(id: int) -> int:
	return int(c[id].lane)

func tipo(id: int) -> String:
	return c[id].tipo

func in_curva(id: int) -> bool:
	return id >= 0 and c[id].tipo == "curva"

func in_griglia(id: int) -> bool:
	return id >= 0 and c[id].tipo == "griglia"

func sicura(id: int) -> int:
	return int(c[id].sicura)

func centro(id: int) -> Vector2:
	return Vector2(c[id].cx, c[id].cy)

## Casella successiva nella stessa corsia (la griglia porta al rettilineo).
func avanti(id: int) -> int:
	var L := corsia(id)
	if in_griglia(id):
		var g: Array = griglia[L]
		var j: int = g.find(id)
		return g[j + 1] if j + 1 < g.size() else corsie[L][0]
	var cl: Array = corsie[L]
	return cl[(_pos[id] + 1) % cl.size()]

## Casella precedente nella stessa corsia (-1 oltre l'inizio della griglia).
func indietro(id: int) -> int:
	var L := corsia(id)
	if in_griglia(id):
		var g: Array = griglia[L]
		var j: int = g.find(id)
		return g[j - 1] if j > 0 else -1
	var cl: Array = corsie[L]
	return cl[(_pos[id] - 1 + cl.size()) % cl.size()]

## Intervallo di avanzamento della casella, portato vicino a un riferimento (per i passaggi 4 -> 0).
func intervallo(id: int, rif := -99.0) -> Vector2:
	var s0: float = c[id].s0
	var s1: float = c[id].s1
	if rif > -50.0 and not in_griglia(id):
		while (s0 + s1) * 0.5 - rif > 2.0:
			s0 -= 4.0; s1 -= 4.0
		while rif - (s0 + s1) * 0.5 > 2.0:
			s0 += 4.0; s1 += 4.0
	return Vector2(s0, s1)

func mezzo(id: int) -> float:
	return (float(c[id].s0) + float(c[id].s1)) * 0.5

## Casella della corsia L che contiene l'avanzamento s (sulla pista, o sulla griglia se s < 0 e ce n'è).
func casella_a(L: int, s: float, usa_griglia := false) -> int:
	if L < 1 or L > 8:
		return -1
	if usa_griglia and s < 0.0:
		for id in griglia[L]:
			if s >= float(c[id].s0) - 0.0001 and s < float(c[id].s1) + 0.0001:
				return id
		return -1
	var ss := fposmod(s, 4.0)
	for id in corsie[L]:
		var iv := intervallo(id, ss)
		if ss >= iv.x and ss < iv.y:
			return id
	return -1

## Cambio di corsia (6.41-6.423): un passo avanti nella propria corsia, poi di lato.
## verso: -1 verso l'interno (sinistra, spina), +1 verso l'esterno.
## Verso l'interno si va «di lato e indietro»: la casella interna che contiene l'inizio del passo avanti;
## verso l'esterno «di lato e avanti»: quella che contiene la fine. Le caselle parallele restano parallele.
var _cache_cc := {}
func cambio_corsia(id: int, verso: int) -> int:
	var k := id * 4 + verso + 1
	if _cache_cc.has(k):
		return _cache_cc[k]
	var r := _cambio_corsia(id, verso)
	_cache_cc[k] = r
	return r

func _cambio_corsia(id: int, verso: int) -> int:
	var L := corsia(id) + verso
	if L < 1 or L > 8:
		return -1
	var a := avanti(id)
	var iv := intervallo(a)
	var griglia_ok := in_griglia(a)
	if verso < 0:
		return casella_a(L, iv.x + EPS, griglia_ok)
	return casella_a(L, iv.y - EPS, griglia_ok)

## Sbandata laterale (6.73) e spostamenti forzati di lato: nessun passo avanti; in curva la nuova casella
## deve essere del tutto accanto o in parte dietro.
var _cache_dl := {}
func di_lato(id: int, verso: int) -> int:
	var k := id * 4 + verso + 1
	if _cache_dl.has(k):
		return _cache_dl[k]
	var r := _di_lato(id, verso)
	_cache_dl[k] = r
	return r

func _di_lato(id: int, verso: int) -> int:
	var L := corsia(id) + verso
	if L < 1 or L > 8:
		return -1
	var iv := intervallo(id)
	return casella_a(L, iv.x + EPS, in_griglia(id))

## La casella b è «accanto» ad a (corsie vicine, intervalli che si sovrappongono).
func accanto(a: int, b: int) -> bool:
	if a < 0 or b < 0:
		return false
	if absi(corsia(a) - corsia(b)) != 1:
		return false
	if in_griglia(a) != in_griglia(b) and not (in_griglia(a) or in_griglia(b)):
		return false
	var ia := intervallo(a)
	var ib := intervallo(b, (ia.x + ia.y) * 0.5)
	return minf(ia.y, ib.y) - maxf(ia.x, ib.x) > EPS

## L'attaccante (casella del suo carro) può colpire la casella bersaglio (9.2): corsia vicina, accanto, e
## in curva non in parte dietro al bersaglio.
func puo_colpire(carro: int, bersaglio: int) -> bool:
	if not accanto(carro, bersaglio):
		return false
	var ia := intervallo(carro)
	var ib := intervallo(bersaglio, (ia.x + ia.y) * 0.5)
	return ia.x >= ib.x - EPS

## Distanza in caselle lungo la corsia da a fino a b (in avanti), al massimo lim.
func passi(a: int, b: int, lim := 200) -> int:
	var x := a
	for i in lim:
		if x == b:
			return i
		x = avanti(x)
	return -1

## Quante caselle di curva restano davanti, nella corsia, a partire da id (compreso).
func caselle_curva_davanti(id: int) -> int:
	var n := 0
	var x := id
	while in_curva(x) and n < 40:
		n += 1
		x = avanti(x)
	return n

## Caselle che mancano all'inizio della prossima curva (0 se già in curva).
var _cache_ac := {}
func alla_curva(id: int) -> int:
	if _cache_ac.has(id):
		return _cache_ac[id]
	var r := _alla_curva(id)
	_cache_ac[id] = r
	return r

func _alla_curva(id: int) -> int:
	var n := 0
	var x := id
	while not in_curva(x) and n < 80:
		n += 1
		x = avanti(x)
	return n
