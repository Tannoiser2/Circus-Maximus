extends SceneTree
## Corse automatiche con soli aurighi del computer: controlla che il motore arrivi sempre alla fine.
## Uso: godot --headless --path . -s tests/sim.gd -- [n corse] [livello]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 5
	var livello: String = args[1] if args.size() > 1 else "base"
	var t0 := Time.get_ticks_msec()
	var vittorie := {}
	var turni := 0
	var ribaltate := 0
	var corsie := {}
	for k in n:
		var bighe := []
		for i in 8:
			bighe.append({"f": Dati.FAZIONI[i], "nome": "", "giocatore": i})
		var opz := {"livello": livello, "meteo": k % 3 == 2, "critici_cavalli": k % 2 == 1, "carcasse": true}
		var m := Motore.nuova(opz, bighe, 1000 + k * 77)
		var ia := IA.new(m)
		var passi := 0
		while not m.st.finita and passi < 20000:
			passi += 1
			var att := m.in_attesa()
			if att.is_empty():
				m.avanza()
				if m.st.richiesta.is_empty() and not m.st.finita:
					print("BLOCCATO fase ", m.st.fase)
					break
				continue
			var f: String = att[0]
			var r := ia.decidi(f)
			var e := m.rispondi(r)
			var bb := m.biga(f)
			if bb.size() > 0 and bb.sq >= 0 and m.P.in_curva(bb.sq) and m.P.c[bb.sq].tipo == "curva":
				var L := m.P.corsia(bb.sq)
				corsie[L] = int(corsie.get(L, 0)) + 1
			if e != "":
				print("ERRORE ", e, " ", m.st.richiesta)
				break
			m.preleva_eventi()
		turni += m.st.turno
		for b in m.st.bighe:
			if b.stato == "eliminata" or b.auriga != "carro":
				ribaltate += 1
		var v: String = m.st.classifica[0] if m.st.classifica.size() > 0 else "nessuno"
		vittorie[v] = vittorie.get(v, 0) + 1
		if OS.get_environment("CRONACA") != "": for l in m.st.cronaca: print("  ", l)
		print("corsa %d: %d turni, vince %s, classifica %s, passi %d" % [k, m.st.turno, v, m.st.classifica, passi])
	var ks := corsie.keys()
	ks.sort()
	var tot := 0
	for k2 in ks: tot += corsie[k2]
	var h := ""
	for k2 in ks: h += "%d:%d%% " % [k2, 100 * corsie[k2] / maxi(1, tot)]
	print("corsie in curva ", h)
	print("media turni %.1f, fuori corsa %d, vittorie %s, tempo %d ms" % [float(turni) / n, ribaltate, vittorie, Time.get_ticks_msec() - t0])
	quit()
