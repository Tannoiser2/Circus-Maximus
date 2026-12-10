class_name Tavolo2D
extends Control
## Il tabellone visto dall'alto con le pedine originali. Si sposta trascinando (un dito o il mouse), si avvicina
## con la rotella o pizzicando, si ruota con il tasto destro o girando due dita.

signal casella_toccata(id: int)
signal biga_toccata(f: String)

const SCALA_TEX := 4096.0 / 5860.0

var P: Pista
var m: Motore
var anim: Animatore
var tex: Texture2D
var pedine := {}            # nome -> Texture2D
var evidenzia := []         # [{sq, col, testo}]
var scelta := ""            # fazione selezionata
var zoom := 0.3
var centro_vista := Vector2(2930, 1450)
var rot := 0.0
var _tocchi := {}
var _gesto_iniziale := {}
var _trascinato := false
var _premuto := Vector2.ZERO
var _destro := false

func _ready() -> void:
	P = Pista.carica()
	tex = load("res://assets/img/tabellone_4k.jpg")
	for f in Dati.FAZIONI:
		for t in ["squadra", "carro", "trascinato", "appiedato", "relitto", "colore"]:
			pedine["%s_%s" % [t, f]] = load("res://assets/img/pedine/%s_%s.jpg" % [t, f])
	pedine["uovo"] = load("res://assets/img/pedine/uovo.jpg")
	pedine["delfino"] = load("res://assets/img/pedine/delfino.jpg")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(adatta)

func adatta() -> void:
	if size.x < 10:
		return
	zoom = minf(size.x / 5900.0, size.y / 2950.0)
	centro_vista = Vector2(2930, 1451)
	rot = 0.0
	queue_redraw()

func _process(_d: float) -> void:
	queue_redraw()

func trasformazione() -> Transform2D:
	var t := Transform2D(rot, Vector2(zoom, zoom), 0.0, Vector2.ZERO)
	var o := size * 0.5 - t.basis_xform(centro_vista)
	return Transform2D(rot, Vector2(zoom, zoom), 0.0, o)

func a_tabellone(p: Vector2) -> Vector2:
	return trasformazione().affine_inverse() * p

func inquadra(punto: Vector2, z := -1.0) -> void:
	centro_vista = punto
	if z > 0:
		zoom = z

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.11, 0.07))
	draw_set_transform_matrix(trasformazione())
	if tex:
		draw_texture_rect(tex, Rect2(0, 0, P.W, P.H), false)
	if m == null:
		return
	# segnalini dei giri sulla spina: si coprono quelli tolti
	var tolti_d := 3 - int(m.st.segnalini.delfini)
	var tolti_u := 3 - int(m.st.segnalini.uova)
	for i in 3:
		var yy := 949.0 + i * 93.0
		if i < tolti_u:
			draw_rect(Rect2(1604, yy - 47, 104, 94), Color(0.97, 0.95, 0.83, 0.94))
		if i < tolti_d:
			draw_rect(Rect2(4690, yy - 47, 104, 94), Color(0.97, 0.95, 0.83, 0.94))
	# caselle evidenziate
	for e in evidenzia:
		var poly := PackedVector2Array()
		for p in P.c[int(e.sq)].poly:
			poly.append(Vector2(p[0], p[1]))
		if poly.size() >= 3:
			var col: Color = e.col
			draw_colored_polygon(poly, Color(col.r, col.g, col.b, 0.45))
			var chiuso := poly.duplicate()
			chiuso.append(poly[0])
			draw_polyline(chiuso, col, 8.0)
	# relitti
	for r in m.st.relitti:
		var c := P.centro(int(r.sq))
		var k := "relitto_%s" % r.f
		if r.tipo == "carcassa":
			draw_circle(c, 30, Color(0.35, 0.2, 0.1))
		elif r.tipo == "squadra":
			_pedina(pedine.get("squadra_%s" % r.f), c, anim.direzione(int(r.sq)), 84.0, Color(0.6, 0.6, 0.6))
		else:
			_pedina(pedine.get(k), c, 0.0, 80.0)
	# aurighi a piedi
	for b in m.st.bighe:
		if b.auriga == "appiedato" and int(b.app_sq) >= 0:
			_pedina(pedine.get("appiedato_%s" % b.f), P.centro(int(b.app_sq)), 0.0, 66.0)
	# bighe
	for b in m.st.bighe:
		if not anim.replay and b.stato in ["eliminata", "arrivata"] and not anim.stato.get(b.f, {}).get("mosso", false):
			continue
		var po = anim.pose(b.f)
		if po.is_empty():
			continue
		var lato := 84.0
		if anim.replay or b.stato == "corre" or (b.stato == "libera" and b.carro_presente):
			_pedina(pedine.get("carro_%s" % b.f), po.carro, po.dir_c, lato)
		elif b.stato == "libera" and b.auriga == "trascinato":
			_pedina(pedine.get("trascinato_%s" % b.f), po.carro, po.dir_c, lato * 0.9)
		_pedina(pedine.get("squadra_%s" % b.f), po.squadra, po.dir_s, lato)
		if b.f == scelta or (m.st.attiva == b.f):
			var col = Tema.ORO if m.st.attiva == b.f else Color.WHITE
			draw_arc(po.squadra, 62, 0, TAU, 40, col, 7.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _pedina(t: Texture2D, c: Vector2, ang: float, lato: float, mod := Color.WHITE) -> void:
	if t == null:
		draw_circle(c, lato * 0.5, mod)
		return
	var tr := trasformazione() * Transform2D(ang, c)
	draw_set_transform_matrix(tr)
	draw_rect(Rect2(-lato * 0.5 - 3, -lato * 0.5 - 3, lato + 6, lato + 6), Color(0, 0, 0, 0.55))
	draw_texture_rect(t, Rect2(-lato * 0.5, -lato * 0.5, lato, lato), false, mod)
	draw_set_transform_matrix(trasformazione())

# ============================================================== tocco e mouse

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
			if _tocchi.size() == 1:
				_premuto = ev.position
				_trascinato = false
			_gesto_iniziale = {}
		else:
			_tocchi.erase(ev.index)
			if _tocchi.is_empty() and not _trascinato:
				_tocco(ev.position)
			_gesto_iniziale = {}
		accept_event()
		return
	if ev is InputEventScreenDrag:
		var prima: Vector2 = _tocchi.get(ev.index, ev.position)
		_tocchi[ev.index] = ev.position
		if _tocchi.size() == 1:
			if ev.position.distance_to(_premuto) > 12:
				_trascinato = true
			_sposta(ev.position - prima)
		elif _tocchi.size() >= 2:
			_trascinato = true
			var k := _tocchi.keys()
			var a: Vector2 = _tocchi[k[0]]
			var b: Vector2 = _tocchi[k[1]]
			if _gesto_iniziale.is_empty():
				_gesto_iniziale = {"d": a.distance_to(b), "ang": (b - a).angle(), "zoom": zoom, "rot": rot}
			else:
				var mezzo := (a + b) * 0.5
				var fisso := a_tabellone(mezzo)
				zoom = clampf(_gesto_iniziale.zoom * a.distance_to(b) / maxf(1.0, _gesto_iniziale.d), 0.08, 2.5)
				rot = _gesto_iniziale.rot + ((b - a).angle() - _gesto_iniziale.ang)
				centro_vista += fisso - a_tabellone(mezzo)
		accept_event()
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom_a(ev.position, 1.12)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom_a(ev.position, 1.0 / 1.12)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_premuto = ev.position
				_trascinato = false
			elif not _trascinato and _tocchi.is_empty():
				_tocco(ev.position)
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			_destro = ev.pressed
		accept_event()
	elif ev is InputEventMouseMotion:
		if ev.button_mask & MOUSE_BUTTON_MASK_LEFT and _tocchi.is_empty():
			if ev.position.distance_to(_premuto) > 8:
				_trascinato = true
			if _trascinato:
				_sposta(ev.relative)
		elif _destro:
			var c := size * 0.5
			var fisso := a_tabellone(c)
			rot += ev.relative.x * 0.006
			centro_vista += fisso - a_tabellone(c)
	elif ev is InputEventMagnifyGesture:
		_zoom_a(ev.position, ev.factor)
	elif ev is InputEventPanGesture:
		_sposta(-ev.delta * 12.0)

func _sposta(d: Vector2) -> void:
	centro_vista -= trasformazione().basis_xform_inv(d)

func _zoom_a(p: Vector2, f: float) -> void:
	var fisso := a_tabellone(p)
	zoom = clampf(zoom * f, 0.08, 2.5)
	centro_vista += fisso - a_tabellone(p)

func _tocco(p: Vector2) -> void:
	var q := a_tabellone(p)
	# prima le caselle evidenziate, poi le bighe
	for e in evidenzia:
		if _dentro(q, int(e.sq)):
			casella_toccata.emit(int(e.sq))
			return
	if m:
		for b in m.st.bighe:
			var po = anim.pose(b.f)
			if po.is_empty():
				continue
			if q.distance_to(po.squadra) < 60 or q.distance_to(po.carro) < 60:
				biga_toccata.emit(b.f)
				return
	casella_toccata.emit(-1)

func _dentro(q: Vector2, sq: int) -> bool:
	var poly := PackedVector2Array()
	for p in P.c[sq].poly:
		poly.append(Vector2(p[0], p[1]))
	return Geometry2D.is_point_in_polygon(q, poly)
