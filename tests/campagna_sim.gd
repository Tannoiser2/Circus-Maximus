extends SceneTree
## Due corse di campagna giocate dal computer, con il resoconto dopo ognuna.
var main
var c
var n := 0
var corse := 0
func _initialize():
	Engine.time_scale = 40.0
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	n += 1
	if n == 3:
		main._campagna()
		c = main.radice_ui.get_child(0)
		var chi := {}
		for f in Dati.FAZIONI:
			chi[f] = "computer"
		chi["russata"] = "schermo"
		c._nuova(chi)
		_via()
	if n > 5 and main.m and main.m.st.finita and main._richiesta_mostrata == "fine":
		corse += 1
		print("CORSA ", corse, " classifica ", main.m.st.classifica, " turni ", main.m.st.turno)
		main._dopo_corsa_campagna()
		for f in Dati.FAZIONI:
			print("  ", f, " soldi ", c.dati.fazioni[f].soldi)
		if corse >= 2:
			quit()
		else:
			c._pagina()
			_via()
	if n > 400000:
		print("TIMEOUT")
		quit()
	return false

func _via():
	c.dati.fazioni.russata.chi = "computer"
	c._al_circo()
	main.veloce = true
	c.dati.fazioni.russata.chi = "schermo"
