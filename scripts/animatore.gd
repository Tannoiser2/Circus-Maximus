class_name Animatore
extends RefCounted
## Posizioni mostrate delle pedine (comuni alla vista 2D e 3D). Gli spostamenti del motore arrivano come code di
## caselle: la squadra le percorre una dopo l'altra, il carro la segue una casella indietro.
## Le coordinate sono quelle del tabellone (pixel dell'originale).

var P: Pista
var stato := {}          # f -> {coda: [], cur, prev, t, vel}
var velocita := 7.0      # caselle al secondo
var m: Motore
var replay := false

func _init() -> void:
	P = Pista.carica()

func collega(motore: Motore) -> void:
	m = motore
	stato.clear()
	sincronizza(true)

## Allinea alle posizioni del motore (subito, o solo per le bighe ferme).
func sincronizza(subito := false) -> void:
	if m == null:
		return
	for b in m.st.bighe:
		var a: Dictionary = stato.get(b.f, {})
		if a.is_empty():
			a = {"coda": [], "cur": b.sq, "prev": m.carro_sq(b), "t": 0.0, "mosso": false}
			stato[b.f] = a
		if subito or (a.coda.is_empty() and a.cur != b.sq):
			a.coda = []
			a.cur = b.sq
			a.prev = m.carro_sq(b) if m.carro_sq(b) >= 0 else P.indietro(b.sq)
			a.t = 0.0

func accoda(f: String, da: int, a_sq: int, come: String) -> void:
	var a: Dictionary = stato.get(f, {})
	if a.is_empty():
		return
	if come in ["indietro", "sbanda", "scarta"] and a.coda.is_empty():
		# spostamenti di lato o indietro: la casella del carro cambia con la squadra
		a.coda.append(a_sq)
		a.salto = true
		return
	a.coda.append(a_sq)

func occupato() -> bool:
	for f in stato:
		if not stato[f].coda.is_empty():
			return true
	return false

func aggiorna(dt: float) -> void:
	for f in stato:
		var a: Dictionary = stato[f]
		if a.coda.is_empty():
			a.mosso = false
			continue
		a.mosso = true
		a.t = float(a.t) + dt * velocita
		while a.t >= 1.0 and not a.coda.is_empty():
			a.t -= 1.0
			var nx: int = a.coda.pop_front()
			if a.get("salto", false):
				a.prev = m.dietro(nx, 1.0) if m else P.indietro(nx)
				a.salto = false
			else:
				a.prev = a.cur
			a.cur = nx
		if a.coda.is_empty():
			a.t = 0.0

## Posizione e direzione (radianti, sul piano del tabellone) della squadra e del carro.
func pose(f: String) -> Dictionary:
	var a: Dictionary = stato.get(f, {})
	if a.is_empty() or int(a.cur) < 0:
		return {}
	var cur: int = a.cur
	var prev: int = a.prev if int(a.prev) >= 0 else cur
	var t: float = a.t
	var ps := P.centro(cur)
	var pc := P.centro(prev)
	if not a.coda.is_empty():
		var nx: int = a.coda[0]
		ps = P.centro(cur).lerp(P.centro(nx), t)
		pc = P.centro(prev).lerp(P.centro(cur), t)
	return {"squadra": ps, "carro": pc, "dir_s": direzione(cur), "dir_c": direzione(prev), "corre": a.mosso}

## Direzione di marcia nella casella.
func direzione(sq: int) -> float:
	var av := P.avanti(sq)
	var ind := P.indietro(sq)
	var a := P.centro(av)
	var b := P.centro(ind) if ind >= 0 else P.centro(sq) * 2.0 - a
	return (a - b).angle()
