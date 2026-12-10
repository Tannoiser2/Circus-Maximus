extends SceneTree
## Screenshot reali dell'interfaccia. Uso:
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/foto.gd -- scenario uscita.png [fotogrammi]
var main
var scenario := ""
var uscita := ""
var n := 0
var attesa := 60
var fermo := -1

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	scenario = a[0]
	uscita = a[1]
	if a.size() > 2:
		attesa = int(a[2])
	var s: PackedScene = load("res://scenes/main.tscn")
	main = s.instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	n += 1
	if scenario in ["campagna2", "campagna3", "campagna4"] and n == 10:
		var c = main.radice_ui.get_child(0)
		var chi := {}
		for f in Dati.FAZIONI:
			chi[f] = "computer"
		chi["russata"] = "schermo"
		c._nuova(chi)
		if scenario == "campagna3":
			c.scheda = "scommesse"
			c._pagina()
		if scenario == "campagna4":
			c.scheda = "colpi"
			c._piano("russata").bersaglio = "albata"
			c._pagina()
	if scenario == "tutorial2" and n in [20, 30, 40]:
		main.tutorial._chiudi()
	if n == 8 and scenario in ["regole2", "regole3"]:
		var r = main.get_child(main.get_child_count() - 1)
		r._vai(4 if scenario == "regole2" else 6, 1)
	if n == 3:
		match scenario:
			"menu":
				pass
			"campagna", "campagna2", "campagna3", "campagna4":
				main._campagna()
			"tutorial", "tutorial2":
				main._avvia_tutorial()
			"regole", "regole2", "regole3":
				main._regolamento()
			"preparazione":
				main._preparazione("locale")
			"corsa2d", "corsa3d", "registro", "velocita", "rotta", "rotta3d", "vel2", "polvere3d", "polvere2d", "sogg3d":
				main.vista3d = scenario in ["corsa3d", "rotta3d", "polvere3d", "sogg3d"]
				main._preparazione("locale")
				for f in main.cfg:
					main.cfg[f].chi = "computer"
				main.cfg["russata"].chi = "schermo"
				main.opzioni.livello = "avanzato"
				main._inizia()
				main.veloce = scenario != "velocita"
			"prep_dialogo":
				main._preparazione("locale")
				main._inizia()
	# per le corse: si fa giocare il computer anche per il giocatore finché non passano i turni voluti
	if scenario in ["corsa2d", "corsa3d", "registro", "rotta", "rotta3d", "vel2", "polvere3d", "polvere2d", "sogg3d"] and main.m != null and n > 3 and fermo < 0:
		var att = main.m.in_attesa()
		if att.size() > 0 and main.cfg[att[0]].chi == "schermo":
			var tipo: String = main.m.st.richiesta.tipo
			if scenario == "vel2":
				var bb = main.m.biga(att[0])
				var dcv: int = main.m.P.alla_curva(bb.sq)
				if tipo == "velocita" and main.m.st.turno >= 2 and dcv > 2 and dcv < 16:
					fermo = n
					attesa = n + 30
				else:
					main.m.rispondi(main.ia.decidi(att[0]))
				return false
			var soglia := 0 if scenario.begins_with("rotta") else 2
			if main.m.st.turno >= 3 and tipo == "passo" and main.m.biga(att[0]).mf_usati >= soglia:
				if fermo < 0:
					fermo = n
			else:
				main.m.rispondi(main.ia.decidi(att[0]))
	if scenario.begins_with("rotta") and fermo > 0 and n == fermo + 20:
		var lontana := -1
		var b = main.m.biga("russata")
		for sq in main._rotte:
			if lontana < 0 or Rotte._avanti(main.m.P, b, sq) > Rotte._avanti(main.m.P, b, lontana):
				lontana = sq
		print("ROTTE ", main._rotte.size(), " meta ", lontana, " passi ", main._rotte[lontana].passi.size() if lontana >= 0 else 0, " resto ", int(b.mf) - int(b.mf_usati))
		main._mostra_rotta(lontana)
		if scenario == "rotta3d":
			main.mondo.inquadra_biga("russata")
			main.mondo.dist = 40.0
			main.mondo._aggiorna_cam()
	if scenario.begins_with("rotta") and fermo > 0 and n == fermo + 30:
		_salva(uscita)
		var lontana2: int = main._rotta_vista
		main._parti_rotta(lontana2)
	if scenario.begins_with("rotta") and fermo > 0 and n == fermo + 200:
		var b2 = main.m.biga("russata")
		print("DOPO usati ", b2.mf_usati, " di ", b2.mf, " richiesta ", main.m.st.richiesta.get("tipo", ""), " attiva ", main.m.st.attiva, " evid ", main.tav.evidenzia.size() if main.tav else -1, " opz ", main.m.opzioni_passo(b2).map(func(o): return o.k), " sq ", b2.sq)
		_salva(uscita.replace(".png", "_dopo.png"))
		quit()
	if scenario == "sogg3d" and fermo > 0:
		if n == fermo + 5:
			main._replay()
			main.anim.ritmo = 0.08
			main.scelta_f = "russata"
			main._cambia_soggettiva()
		if n == fermo + 40:
			_salva(uscita)
			quit()
		return false
	if scenario.begins_with("polvere") and fermo > 0:
		if n == fermo + 5:
			main._replay()
			main.anim.ritmo = 0.08
		if n == fermo + 40 and main.mondo:
			main.mondo.segui = "russata"
			main.mondo.dist = 26.0
			main.mondo.pitch = deg_to_rad(28)
			main.mondo._aggiorna_cam()
		if n == fermo + 70:
			if main.mondo:
				for f in main.mondo.quadrighe:
					var q = main.mondo.quadrighe[f]
					print("POLVERE ", f, " corre ", main.anim.pose(f).get("corre"), " emit ", q.polvere.emitting, " vis ", q.nodo.visible, " tempo ", main.anim.tempo)
			_salva(uscita)
			quit()
		return false
	if fermo > 0 and n == fermo + 40 and not scenario.begins_with("rotta"):
		attesa = n
	if n == attesa:
		if scenario == "corsa3d" and main.mondo:
			main._chiudi_finestra()
			main.mondo.segui = ""
			main.mondo.vista_iniziale()
		else:
			_salva(uscita)
			quit()
	if scenario == "corsa3d" and n == attesa + 4:
		_salva(uscita.replace(".png", "_tutto.png"))
		main.mondo.inquadra_biga(main.m.st.attiva if main.m.st.attiva != "" else "russata")
		main.mondo.dist = 16.0
		main.mondo.pitch = deg_to_rad(30)
		main.mondo._aggiorna_cam()
	if scenario == "corsa3d" and n == attesa + 8:
		_salva(uscita)
		main.mondo.dist = 34.0
		main.mondo.pitch = deg_to_rad(42)
		main.mondo._aggiorna_cam()
	if scenario == "corsa3d" and n == attesa + 12:
		_salva(uscita.replace(".png", "_medio.png"))
		main.mondo.dist = 150.0
		main.mondo.pitch = deg_to_rad(13)
		main.mondo.yaw = 0.6
		main.mondo.bersaglio = Vector3.ZERO
		main.mondo._aggiorna_cam()
	if scenario == "corsa3d" and n == attesa + 16:
		_salva(uscita.replace(".png", "_orizzonte.png"))
		main.mondo.dist = 22.0
		main.mondo.pitch = deg_to_rad(20)
		main.mondo.bersaglio = main.mondo.a3d(Vector2(3200, 1045 + 1150), 3.0)
		main.mondo.yaw = PI
		main.mondo._aggiorna_cam()
	if scenario == "corsa3d" and n == attesa + 20:
		_salva(uscita.replace(".png", "_folla.png"))
		quit()
	return false

func _salva(u: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(u)
	print("FOTO ", u, " turno ", main.m.st.turno if main.m else -1)
