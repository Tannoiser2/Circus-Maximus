class_name Registro
extends Control
## Il «Registro della corsa» (Chariot Race Log) di una biga, disegnato come il foglio originale: caselle bianche
## che si barrano, caselle annerite oltre le capacità iniziali.

var m: Motore
var f := ""
var compatto := false

func _ready() -> void:
	custom_minimum_size = Vector2(420, 420)

func mostra(motore: Motore, fazione: String) -> void:
	m = motore
	f = fazione
	queue_redraw()

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if m == null or f == "":
		return
	var b := m.biga(f)
	if b.is_empty():
		return
	var ft = Tema.titolo()
	var fx = Tema.testo()
	var w := size.x
	var col = Tema.colore(f)
	draw_style_box(Tema.box(Tema.PERGAMENA, Tema.BRONZO, 3, 10), Rect2(Vector2.ZERO, size))
	# intestazione con il colore della fazione
	draw_rect(Rect2(10, 10, w - 20, 44), col)
	var tit: String = Dati.NOMI_FAZIONI[f].to_upper()
	draw_string(ft, Vector2(22, 42), tit, HORIZONTAL_ALIGNMENT_LEFT, w * 0.5, 26, Tema.su_colore(f))
	if b.nome != "":
		draw_string(fx, Vector2(w * 0.45, 41), b.nome, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.55 - 26, 22, Tema.su_colore(f))
	var y := 82.0
	var stato := _stato(b)
	draw_string(fx, Vector2(18, y), stato, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 21, Tema.PORPORA)
	y += 30
	# modificatore
	draw_string(fx, Vector2(18, y), "Modificatore auriga", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.INCHIOSTRO)
	var t := "%+d" % int(b.dm)
	if int(b.cdm) != int(b.dm):
		t += "  attuale %+d" % int(b.cdm)
	draw_string(fx, Vector2(w * 0.55, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Tema.INCHIOSTRO)
	y += 30
	# ferite dell'auriga
	draw_string(fx, Vector2(18, y), "Ferite", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.INCHIOSTRO)
	_caselle(Vector2(w * 0.37, y - 19), 10, int(b.ferite_max), int(b.ferite), w * 0.6, true)
	y += 32
	# frusta e carro
	var carro: String = ["leggero", "normale", "pesante (falci)"][int(b.carro)]
	draw_string(fx, Vector2(18, y), "Carro " + carro, HORIZONTAL_ALIGNMENT_LEFT, w * 0.62, 20, Tema.INCHIOSTRO)
	draw_string(fx, Vector2(w * 0.62, y), "Frusta: " + ("sì" if b.frusta else "persa"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
		Tema.INCHIOSTRO if b.frusta else Tema.TERRACOTTA)
	y += 30
	for i in 2:
		draw_string(fx, Vector2(18, y), "Ruota " + ("sinistra" if i == 0 else "destra"), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Tema.INCHIOSTRO)
		_caselle(Vector2(w * 0.37, y - 19), int(b.ruote_max[i]), int(b.ruote_max[i]), int(b.ruote[i]), w * 0.6, false)
		y += 30
	# cavalli
	y += 4
	draw_string(fx, Vector2(18, y), "Cavalli (velocità)", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.INCHIOSTRO)
	draw_string(fx, Vector2(w * 0.55, y), "squadra %d" % m.vel_squadra(b), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Tema.PORPORA)
	y += 8
	for i in b.cavalli.size():
		y += 28
		var c: Dictionary = b.cavalli[i]
		var lab := "%d)  %d" % [i + 1, int(c.v)]
		draw_string(fx, Vector2(26, y), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.INCHIOSTRO)
		if c.morto or c.via:
			draw_string(fx, Vector2(w * 0.37, y), "morto" + (" (tagliato via)" if c.via else ", da tagliare"), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Tema.TERRACOTTA)
		else:
			_caselle(Vector2(w * 0.37, y - 19), 10, int(c.v), int(c.persi), w * 0.6, true)
	y += 34
	# resistenza
	draw_string(fx, Vector2(18, y), "Resistenza", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.INCHIOSTRO)
	var bw := w * 0.42
	var bx := w * 0.37
	draw_rect(Rect2(bx, y - 18, bw, 20), Color(0.8, 0.74, 0.6))
	var fr := clampf(float(b.res) / maxf(1.0, float(b.res_max)), 0, 1)
	draw_rect(Rect2(bx, y - 18, bw * fr, 20), Tema.VERDE if fr > 0.3 else Tema.TERRACOTTA)
	draw_rect(Rect2(bx, y - 18, bw, 20), Tema.INCHIOSTRO, false, 2.0)
	draw_string(fx, Vector2(bx + bw + 10, y), "%d/%d" % [maxi(0, int(b.res)), int(b.res_max)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Tema.INCHIOSTRO)
	y += 34
	# velocità del turno
	var vm := m.vel_massima(b)
	var vt := "Velocità massima %d" % vm
	if b.stato == "corre" and m.st.attiva == f and m.st.richiesta.get("tipo", "") == "passo":
		vt = "Passi: %d di %d" % [int(b.mf) - int(b.mf_usati), int(b.mf)]
	elif int(b.scritta) > 0 and m.st.fase == "movimento" and not b.mosso:
		vt += "  ·  scritta " + str(b.scritta)
	draw_string(fx, Vector2(18, y), vt, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 22, Tema.PORPORA)
	custom_minimum_size.y = y + 16

func _stato(b: Dictionary) -> String:
	if not b.arrivo.is_empty():
		return "Arrivata al traguardo"
	match b.stato:
		"corre":
			var giro := int(floor((float(b.s_tot) + 0.0) / 4.0)) + 1
			return "In corsa  ·  giro %d di 3" % clampi(giro, 1, 3)
		"libera":
			return "Cavalli in fuga" + (" con l'auriga trascinato" if b.auriga == "trascinato" else "")
		"eliminata":
			match b.auriga:
				"appiedato": return "Ribaltata: l'auriga è a piedi sulla pista"
				"salvo": return "Ribaltata: l'auriga si è messo in salvo"
				"morto", "morto_trascinato": return "Ribaltata: l'auriga è morto"
			return "Fuori corsa"
	return ""

func _caselle(o: Vector2, n_tot: int, attive: int, perse: int, larg: float, da_destra: bool) -> void:
	var lato := minf(24.0, (larg - 4) / float(maxi(n_tot, 1)) - 3)
	for i in n_tot:
		var r := Rect2(o + Vector2(i * (lato + 3), 0), Vector2(lato, lato))
		if i >= attive:
			draw_rect(r, Tema.INCHIOSTRO)
			continue
		draw_rect(r, Tema.MARMO)
		draw_rect(r, Tema.INCHIOSTRO, false, 1.5)
		var barrata := false
		if da_destra:
			barrata = i >= attive - perse
		else:
			barrata = i < perse
		if barrata:
			draw_line(r.position + Vector2(3, 3), r.end - Vector2(3, 3), Tema.TERRACOTTA, 3.0)
			draw_line(Vector2(r.position.x + 3, r.end.y - 3), Vector2(r.end.x - 3, r.position.y + 3), Tema.TERRACOTTA, 3.0)
