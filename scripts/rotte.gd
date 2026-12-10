class_name Rotte
## Le rotte della biga che si muove: tutte le caselle raggiungibili con i passi che restano, ognuna con il
## percorso più conveniente (meno passi spesi, poi la curva più sicura, poi meno cambi verso la spina).
## Serve per muovere con un solo tocco invece che casella per casella: il percorso viene poi eseguito passo
## dopo passo dal motore, che resta l'unico a decidere (sforzo in curva, attacchi, ostacoli).

## Restituisce {casella: {"passi": [{k, sq}], "costo": n, "sicura": velocità sicura più bassa incontrata}}.
static func calcola(m: Motore, b: Dictionary) -> Dictionary:
	var P: Pista = m.P
	var resto: int = int(b.mf) - int(b.mf_usati)
	var out := {}
	if resto <= 0 or b.stato != "corre" or b.sq < 0:
		return out
	var occ := m.occupazione(b.f)
	var relitti := {}
	for r in m.st.relitti:
		relitti[int(r.sq)] = true
	var no_int: bool = b.get("niente_interno", false)
	# Dijkstra sul costo in passi; a parità si preferisce la rotta con la curva più veloce
	var migliore := {int(b.sq): {"passi": [], "costo": 0, "sicura": 99, "interni": 0}}
	var frontiera := [int(b.sq)]
	while not frontiera.is_empty():
		frontiera.sort_custom(func(x, y): return _meglio(migliore[x], migliore[y]))
		var sq: int = frontiera.pop_front()
		var nodo: Dictionary = migliore[sq]
		var cand := [[P.avanti(sq), 1, "avanti"], [P.cambio_corsia(sq, 1), 1, "esterna"]]
		if not no_int:
			cand.append([P.cambio_corsia(sq, -1), 2, "interna"])
		for c in cand:
			var t: int = c[0]
			var costo: int = int(nodo.costo) + int(c[1])
			if t < 0 or costo > resto or occ.has(t) or relitti.has(t):
				continue
			if c[2] != "avanti":
				var tc := P.indietro(t)
				if tc < 0 or occ.has(tc):
					continue
			var sic: int = int(nodo.sicura)
			if P.in_curva(t):
				sic = mini(sic, m._sicura(t))
			var passi: Array = nodo.passi.duplicate()
			passi.append({"k": c[2], "sq": t})
			var nuovo := {"passi": passi, "costo": costo, "sicura": sic, "interni": int(nodo.interni) + (1 if c[2] == "interna" else 0)}
			if not migliore.has(t) or _meglio(nuovo, migliore[t]):
				migliore[t] = nuovo
				if not frontiera.has(t):
					frontiera.append(t)
	migliore.erase(int(b.sq))
	for k in migliore:
		out[k] = migliore[k]
	return out

static func _meglio(a: Dictionary, b: Dictionary) -> bool:
	if int(a.costo) != int(b.costo):
		return int(a.costo) < int(b.costo)
	if int(a.sicura) != int(b.sicura):
		return int(a.sicura) > int(b.sicura)
	return int(a.interni) < int(b.interni)

## Per il telefono: in ogni corsia la casella più avanti raggiungibile.
static func per_corsia(m: Motore, b: Dictionary, rotte: Dictionary) -> Array:
	var P: Pista = m.P
	var best := {}
	for sq in rotte:
		var L := P.corsia(sq)
		var r: Dictionary = rotte[sq]
		if not best.has(L) or _avanti(P, b, sq) > _avanti(P, b, int(best[L])):
			best[L] = sq
	var out := []
	var corsie := best.keys()
	corsie.sort()
	for L in corsie:
		var sq: int = best[L]
		var r: Dictionary = rotte[sq]
		var t := "Corsia %d: %d passi" % [L, int(r.costo)]
		if int(r.sicura) < 99:
			t += ", curva sicura %d" % int(r.sicura)
		out.append({"t": t, "sq": sq, "passi": r.passi})
	return out

static func _avanti(P: Pista, b: Dictionary, sq: int) -> float:
	return fposmod(P.mezzo(sq) - P.mezzo(int(b.sq)), 4.0)
