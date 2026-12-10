class_name TabellaAnim
extends Control
## Le tabelle del gioco che compaiono quando si tira: salgono dal basso, le righe scorrono come un rullo e
## rallentano fino a fermarsi sul tiro uscito (in mezzo alla finestra), la cella dell'esito si accende e sotto
## compare che cosa significa; dopo un po' la tabella riscende e sparisce.

const RIGHE_VISTE := 5
const ALT_RIGA := 46.0

var coda := []
var cur := {}
var t := 0.0
var fase := ""          # sale, scorre, mostra, scende
var veloce := false

const TABELLE := {
	"sforzo": {"titolo": "7.32 Sforzo in curva", "riga": "3 dadi meno mod.", "colonne": ["1", "2", "3", "4", "5", "6", "7", "8", "9+"], "col_tit": "punti di sforzo"},
	"frustata": {"titolo": "9.42 Frustate contro l'auriga", "riga": "Tiro", "colonne": ["-4", "-3", "-2", "-1", "0", "+1", "+2", "+3", "+4", "+5"], "col_tit": "fattore di frustata"},
	"ferite_cavalli": {"titolo": "9.5 Ferite ai cavalli", "riga": "Tiro", "colonne": ["Ferite al cavallo"]},
	"danni_carri": {"titolo": "9.54 Danni ai carri", "riga": "3 dadi e mod.", "colonne": ["Risultato"]},
	"danno_ruota": {"titolo": "9.55 Danni alla ruota", "riga": "Tiro", "colonne": ["Danni"]},
	"critici": {"titolo": "13.1 Colpi critici", "riga": "Tiro", "colonne": ["Risultato"]},
	"relitto": {"titolo": "12.2 Dove cade il relitto", "riga": "Tiro", "colonne": ["Posizione"]},
	"sul_relitto": {"titolo": "14.3 Investire un relitto", "riga": "3 dadi - mod.", "colonne": ["Risultato"]},
}

const SIGLE_SFORZO := {"-": "—", "S": "S", "SS": "SS", "J": "Sc", "LH": "CS", "RH": "CD", "FP": "R"}
const SIGLE_FRUSTA := {"-": "—", "M": "V", "B": "F", "G": "P", "W": "C", "S": "S"}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func aggiungi(e: Dictionary) -> void:
	if coda.size() >= 3:
		coda.pop_front()
	coda.append(e)

## Righe della tabella: [[etichetta, celle...], ...] e indice della riga del tiro.
func _righe(e: Dictionary) -> Array:
	var v: int = int(e.v)
	match e.t:
		"sforzo":
			var r := []
			for tiro in range(4, 19):
				var lab := "4 o meno" if tiro == 4 else ("18 o più" if tiro == 18 else str(tiro))
				var celle := [lab]
				for p in range(1, 10):
					celle.append(SIGLE_SFORZO[Dati.sforzo_curva(tiro, p)])
				r.append(celle)
			return [r, clampi(v, 4, 18) - 4]
		"frustata":
			var r := []
			for tiro in range(2, 13):
				var celle := [str(tiro)]
				for c in range(-4, 6):
					celle.append(SIGLE_FRUSTA[Dati.frustata(tiro, c)])
				r.append(celle)
			return [r, clampi(v, 2, 12) - 2]
		"ferite_cavalli":
			var r := [["da 0 a 5", "nessuna"], ["da 6 a 8", "1 punto"], ["9 o 10", "2 punti"], ["11", "3 punti"], ["12", "4 punti"],
				["13", "5 punti"], ["14", "6 punti"], ["15 o più", "8 punti"]]
			var i := 0 if v <= 5 else (1 if v <= 8 else (2 if v <= 10 else mini(7, v - 8)))
			return [r, i]
		"danni_carri":
			var r := [["6 o meno", "danni a chi attacca"], ["7, 8, 9", "danni a entrambi"], ["10, 11, 12", "nessun effetto"], ["13 o più", "danni al difensore"]]
			return [r, 0 if v <= 6 else (1 if v <= 9 else (2 if v <= 12 else 3))]
		"danno_ruota":
			var r := [["da 0 a 4", "1 punto"], ["da 5 a 7", "2 punti"], ["8 o 9", "3 punti"], ["10 o 11", "4 punti"], ["12", "5 punti"],
				["13", "6 punti"], ["14", "7 punti"], ["15", "8 punti"]]
			var i := 0 if v <= 4 else (1 if v <= 7 else (2 if v <= 9 else (3 if v <= 11 else mini(7, v - 8))))
			return [r, i]
		"critici":
			var r := [["2", "tirato giù dal carro"], ["3", "ferita grave"], ["4", "ferita al braccio"], ["5", "ferita all'occhio"],
				["6", "preso di sorpresa"], ["7", "ferita profonda"], ["8-11", "nessun effetto"], ["12", "fruste impigliate"]]
			var i := v - 2 if v <= 7 else (6 if v <= 11 else 7)
			return [r, i]
		"relitto":
			var r := []
			var testi := {2: "1 a sinistra, 3 avanti", 3: "2 a destra, 5 avanti", 4: "resta lì", 5: "stessa corsia, 2 avanti",
				6: "stessa corsia, 1 avanti", 7: "1 a destra, 3 avanti", 8: "1 a sinistra, 1 avanti", 9: "1 a destra, 4 avanti",
				10: "3 a destra, 2 avanti", 11: "4 a destra, 6 avanti", 12: "3 a sinistra, 4 avanti"}
			for k in range(2, 13):
				r.append([str(k), testi[k]])
			return [r, clampi(v, 2, 12) - 2]
		"sul_relitto":
			var r := [["8 o meno", "si passa indenni"], ["9-10", "auriga scosso"], ["11", "carro danneggiato"], ["12-13", "cavalli azzoppati"],
				["14", "azzoppati gravemente"], ["15-16", "rischio di ribaltarsi"], ["17 o più", "ribaltamento"]]
			var i := 0 if v <= 8 else (1 if v <= 10 else (2 if v == 11 else (3 if v <= 13 else (4 if v == 14 else (5 if v <= 16 else 6)))))
			return [r, i]
	return [[["?"]], 0]

func _esito(e: Dictionary) -> String:
	var v: int = int(e.v)
	var n: String = Dati.NOMI_FAZIONI.get(e.get("f", ""), "")
	match e.t:
		"sforzo":
			return "%s: tiro %d con %d punti di sforzo: %s" % [n, v, int(e.c), Dati.NOMI_SFORZO[Dati.sforzo_curva(v, int(e.c))]]
		"frustata":
			return "%s: tiro %d con fattore %+d: %s" % [n, v, int(e.c), Dati.NOMI_FRUSTATA[Dati.frustata(v, int(e.c))]]
	var rr := _righe(e)
	return "%s: tiro %d: %s" % [n, v, rr[0][rr[1]][1]]

func _process(dt: float) -> void:
	var k := 2.0 if veloce or coda.size() > 1 else 1.0
	if fase == "":
		if coda.is_empty():
			visible = false
			return
		cur = coda.pop_front()
		var rr := _righe(cur)
		cur.righe = rr[0]
		cur.bersaglio = rr[1]
		var n: int = cur.righe.size()
		# il rullo fa due giri e mezzo prima di fermarsi
		cur.partenza = float((int(cur.bersaglio) + n - 2) % n)
		cur.corsa = float(n * 2) + 2.0
		fase = "sale"
		t = 0.0
		visible = true
	t += dt * k
	match fase:
		"sale":
			if t >= 0.35:
				fase = "scorre"; t = 0.0
		"scorre":
			if t >= 1.7:
				fase = "mostra"; t = 0.0
		"mostra":
			if t >= 2.4:
				fase = "scende"; t = 0.0
		"scende":
			if t >= 0.35:
				fase = ""
	queue_redraw()

func _draw() -> void:
	if fase == "" or cur.is_empty():
		return
	var def: Dictionary = TABELLE.get(cur.t, {})
	var righe: Array = cur.righe
	var ncol: int = (righe[0] as Array).size()
	var largo := 720.0 if ncol > 3 else 560.0
	var alto := 110.0 + RIGHE_VISTE * ALT_RIGA + 70.0
	var x := (size.x - largo) * 0.5
	var y_su := size.y - alto - 16.0
	var y_giu := size.y + 10.0
	var y := y_su
	if fase == "sale":
		y = lerpf(y_giu, y_su, _ease(t / 0.35))
	elif fase == "scende":
		y = lerpf(y_su, y_giu, _ease(t / 0.35))
	var col := Tema.colore(cur.get("f", ""))
	draw_style_box(Tema.box(Tema.PERGAMENA, col.darkened(0.15), 5, 12), Rect2(x, y, largo, alto))
	var ft := Tema.titolo()
	var fx := Tema.testo()
	draw_string(ft, Vector2(x + 20, y + 38), str(def.get("titolo", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, largo - 40, 26, Tema.PORPORA)
	# intestazione delle colonne
	var w0 := 150.0
	var wc := (largo - 40 - w0) / float(ncol - 1)
	var yh := y + 74.0
	draw_string(fx, Vector2(x + 20, yh), str(def.get("riga", "")), HORIZONTAL_ALIGNMENT_LEFT, w0, 19, Tema.INCHIOSTRO)
	var cols: Array = def.get("colonne", [])
	var cc: int = -1
	if cur.t == "sforzo":
		cc = clampi(int(cur.c), 1, 9) - 1
	elif cur.t == "frustata":
		cc = int(cur.c) + 4
	for i in cols.size():
		var cx := x + 20 + w0 + i * wc
		var colore_h := Tema.TERRACOTTA if i == cc else Tema.INCHIOSTRO
		draw_string(fx, Vector2(cx, yh), str(cols[i]), HORIZONTAL_ALIGNMENT_CENTER if ncol > 3 else HORIZONTAL_ALIGNMENT_LEFT, wc, 19, colore_h)
	# finestra del rullo
	var y0 := y + 92.0
	var fin := Rect2(x + 14, y0, largo - 28, RIGHE_VISTE * ALT_RIGA)
	draw_rect(fin, Tema.MARMO)
	if cc >= 0:
		draw_rect(Rect2(x + 20 + w0 + cc * wc, y0, wc, fin.size.y), Color(Tema.ORO, 0.22))
	var n := righe.size()
	var pos := 0.0
	if fase == "sale":
		pos = float(cur.partenza)
	elif fase == "scorre":
		pos = float(cur.partenza) + float(cur.corsa) * _frena(t / 1.7)
	else:
		pos = float(cur.partenza) + float(cur.corsa)
	# la riga «pos» sta al centro della finestra
	var meta := RIGHE_VISTE / 2
	var frazione = pos - floor(pos)
	for k in range(-meta - 1, meta + 2):
		var idx := posmod(int(floor(pos)) + k, n)
		var yy = y0 + (meta + k - frazione) * ALT_RIGA
		if yy < y0 - ALT_RIGA * 0.2 or yy > y0 + fin.size.y - ALT_RIGA * 0.8:
			continue
		var riga: Array = righe[idx]
		var centrale := fase != "scorre" and k == 0
		if centrale and fase != "sale":
			draw_rect(Rect2(x + 14, yy, largo - 28, ALT_RIGA), Color(Tema.ORO, 0.45))
		draw_string(fx, Vector2(x + 22, yy + 32), str(riga[0]), HORIZONTAL_ALIGNMENT_LEFT, w0, 22, Tema.INCHIOSTRO)
		for i in range(1, riga.size()):
			var cx := x + 20 + w0 + (i - 1) * wc
			var evid := centrale and fase != "sale" and (cc < 0 or i - 1 == cc)
			var tcol := Tema.PORPORA if evid else Tema.INCHIOSTRO
			draw_string(fx, Vector2(cx, yy + 32), str(riga[i]), HORIZONTAL_ALIGNMENT_CENTER if ncol > 3 else HORIZONTAL_ALIGNMENT_LEFT, wc, 24 if evid else 21, tcol)
			if evid and cc >= 0:
				draw_arc(Vector2(cx + wc * 0.5, yy + ALT_RIGA * 0.5), 22, 0, TAU, 28, Tema.TERRACOTTA, 3.0)
	# segno della riga del tiro
	draw_rect(Rect2(x + 14, y0 + meta * ALT_RIGA, largo - 28, ALT_RIGA), Tema.PORPORA, false, 3.0)
	draw_rect(fin, Tema.BRONZO, false, 2.0)
	if fase == "mostra" or fase == "scende":
		var testo := _esito(cur)
		draw_string(fx, Vector2(x + 20, y0 + fin.size.y + 44), testo, HORIZONTAL_ALIGNMENT_LEFT, largo - 40, 22, Tema.PORPORA)

func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)

## Il rullo parte veloce e rallenta fino a fermarsi.
func _frena(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.2)
