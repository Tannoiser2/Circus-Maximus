class_name Riproduttore
extends Animatore
## Replay finale continuo: ogni biga ha una sola linea del tempo per tutta la corsa. In ogni turno le sue caselle
## si distribuiscono su tutta la durata del turno, così tutte le bighe corrono insieme, ognuna alla sua andatura,
## e un turno passa nel successivo senza pause; urti, frustate e ribaltamenti non fermano il movimento.

const DURATA_TURNO := 2.2

var tempo := 0.0
var ritmo := 1.0
var linee := {}      # f -> [[tempo, casella], ...]
var fine := {}       # f -> tempo dell'ultima casella
var durata := 0.0

func prepara(motore: Motore) -> void:
	m = motore
	replay = true
	var per_turno := {}
	for e in m.st.replay:
		var k := "%s|%d" % [e.f, int(e.t)]
		if not per_turno.has(k):
			per_turno[k] = []
		per_turno[k].append(int(e.sq))
	var turni: int = int(m.st.turno)
	durata = turni * DURATA_TURNO + 1.0
	for b in m.st.bighe:
		var l := []
		var g: Array = P.griglia[int(b.corsia_partenza)]
		l.append([0.0, g[1]])
		for t in range(1, turni + 1):
			var sq: Array = per_turno.get("%s|%d" % [b.f, t], [])
			for i in sq.size():
				l.append([(t - 1) * DURATA_TURNO + DURATA_TURNO * float(i + 1) / float(sq.size()), sq[i]])
		linee[b.f] = l
		fine[b.f] = l.back()[0]
	tempo = 0.0

func aggiorna(dt: float) -> void:
	tempo = fmod(tempo + dt * ritmo, durata + 1.5)

func occupato() -> bool:
	return true

func sincronizza(_subito := false) -> void:
	pass

func pose(f: String) -> Dictionary:
	var l: Array = linee.get(f, [])
	if l.is_empty():
		return {}
	var b := m.biga(f)
	# chi è uscito di gara sparisce dopo l'ultima casella
	if tempo > float(fine[f]) + 0.6 and b.stato in ["eliminata", "arrivata"]:
		return {}
	var i := 0
	while i + 1 < l.size() and float(l[i + 1][0]) <= tempo:
		i += 1
	var cur: int = l[i][1]
	var prev: int = l[i - 1][1] if i > 0 else P.indietro(cur)
	var ps := P.centro(cur)
	var pc := P.centro(prev if prev >= 0 else cur)
	var corre := false
	if i + 1 < l.size():
		var t0: float = l[i][0]
		var t1: float = l[i + 1][0]
		var u := clampf((tempo - t0) / maxf(0.001, t1 - t0), 0.0, 1.0)
		var nx: int = l[i + 1][1]
		ps = P.centro(cur).lerp(P.centro(nx), u)
		pc = pc.lerp(P.centro(cur), u)
		corre = t1 - t0 < DURATA_TURNO * 0.9
	return {"squadra": ps, "carro": pc, "dir_s": direzione(cur), "dir_c": direzione(prev if prev >= 0 else cur), "corre": corre}
