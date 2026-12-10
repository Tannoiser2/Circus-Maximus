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
			"corsa2d", "corsa3d", "registro", "velocita":
				main.vista3d = scenario == "corsa3d"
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
	if scenario in ["corsa2d", "corsa3d", "registro"] and main.m != null and n > 3 and fermo < 0:
		var att = main.m.in_attesa()
		if att.size() > 0 and main.cfg[att[0]].chi == "schermo":
			var tipo: String = main.m.st.richiesta.tipo
			if main.m.st.turno >= 3 and tipo == "passo" and main.m.biga(att[0]).mf_usati >= 2:
				if fermo < 0:
					fermo = n
			else:
				main.m.rispondi(main.ia.decidi(att[0]))
	if fermo > 0 and n == fermo + 40:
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
		quit()
	return false

func _salva(u: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(u)
	print("FOTO ", u, " turno ", main.m.st.turno if main.m else -1)
