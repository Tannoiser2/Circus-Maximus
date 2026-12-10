class_name Mondo3D
extends SubViewportContainer
## Il Circo in 3D: il tabellone come pista, le quadrighe (biga, quattro cavalli, auriga) animate, la spina con le
## mete, l'obelisco, le uova e i delfini dei giri, la città intorno (Dintorni3D) e la folla sugli spalti. Telecamera: trascinare sposta,
## rotella o pizzico avvicina, tasto destro o due dita ruotano (anche il tocco su iPad). Le pedine non guardano
## mai la telecamera: restano ferme sul tavolo con il loro orientamento.

signal casella_toccata(id: int)
signal biga_toccata(f: String)
signal casella_sopra(id: int)

const K := 0.02             # metri per pixel del tabellone
const SCALA_Q := 0.75       # scala delle quadrighe

const MANTELLI := ["baio", "baio_scuro", "morello", "grigio", "sauro"]

var P: Pista
var m: Motore
var anim: Animatore
var vp: SubViewport
var radice: Node3D
var cam: Camera3D
var bersaglio := Vector3.ZERO
var dist := 70.0
var yaw := 0.0
var pitch := deg_to_rad(52.0)
var quadrighe := {}          # f -> {nodo, cavalli: [Node3D], auriga, biga, ...}
var relitti := {}            # chiave -> Node3D
var evid_nodo: MeshInstance3D
var evidenzia := []
var percorso := []
var percorso_testo := ""
var tocco_dito := false
## Vista in soggettiva: la telecamera sta sul carro, all'altezza degli occhi dell'auriga, e guarda avanti.
var soggettiva := false
var sogg_f := ""
var _sogg_yaw := 0.0
var _sogg_pitch := 0.0
var _sogg_nascosto := ""
var _sopra := -2
var _percorso_fatto := []
var perc_nodo: MeshInstance3D
var perc_lab: Label3D
var segnalini := {"uova": [], "delfini": []}
var scene := {}
var segui := ""
var _tocchi := {}
var _gesto := {}
var _trascinato := false
var _premuto := Vector2.ZERO
var _destro := false
var mat_colore := {}

func _ready() -> void:
	P = Pista.carica()
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_2X
	vp.handle_input_locally = false
	add_child(vp)
	radice = Node3D.new()
	vp.add_child(radice)
	_ambiente()
	var circo := Circo3D.new(P, radice, a3d, K)
	segnalini = circo.costruisci()
	scene.marmo = circo.mat.marmo
	Dintorni3D.new(P, radice, a3d, circo).costruisci()
	_comparse()
	cam = Camera3D.new()
	cam.fov = 45
	cam.near = 0.3
	cam.far = 600
	radice.add_child(cam)
	evid_nodo = MeshInstance3D.new()
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	evid_nodo.material_override = mt
	evid_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(evid_nodo)
	perc_nodo = MeshInstance3D.new()
	var mp := StandardMaterial3D.new()
	mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mp.albedo_color = Color(0.96, 0.78, 0.2)
	mp.cull_mode = BaseMaterial3D.CULL_DISABLED
	perc_nodo.material_override = mp
	perc_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(perc_nodo)
	perc_lab = Label3D.new()
	perc_lab.font = Tema.titolo()
	perc_lab.font_size = 96
	perc_lab.pixel_size = 0.01
	perc_lab.outline_size = 18
	perc_lab.modulate = Color(1, 0.92, 0.6)
	perc_lab.outline_modulate = Color(0.15, 0.08, 0.02)
	perc_lab.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	perc_lab.rotation_degrees.x = -90
	perc_lab.visible = false
	radice.add_child(perc_lab)
	vista_iniziale()

func vista_iniziale() -> void:
	bersaglio = Vector3(0, 0, 4)
	dist = 82.0
	yaw = 0.0
	pitch = deg_to_rad(55.0)
	_aggiorna_cam()

func a3d(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x * K - P.W * K * 0.5, h, p.y * K - P.H * K * 0.5)

func a2d(v: Vector3) -> Vector2:
	return Vector2((v.x + P.W * K * 0.5) / K, (v.z + P.H * K * 0.5) / K)

# ============================================================== scena

func _ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.66, 0.78)
	Dintorni3D.cielo(env)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.80, 0.82)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.82
	env.tonemap_white = 2.2
	we.environment = env
	radice.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.62
	sole.light_color = Color(1.0, 0.98, 0.94)
	sole.rotation_degrees = Vector3(-52, -35, 0)
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 140.0
	radice.add_child(sole)
	var riempi := DirectionalLight3D.new()
	riempi.light_energy = 0.25
	riempi.rotation_degrees = Vector3(-30, 150, 0)
	radice.add_child(riempi)

## Un delfino stilizzato in bronzo (corpo, coda e pinna), che si abbassa quando si completa un giro.
static func delfino(mt: Material) -> Node3D:
	# delfino che si tuffa: corpo inclinato a testa in giù, pinna dorsale e coda alzata
	var n := Node3D.new()
	var corpo := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.17
	cap.height = 1.1
	corpo.mesh = cap
	corpo.material_override = mt
	corpo.rotation_degrees = Vector3(0, 0, -35)
	n.add_child(corpo)
	var muso := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.09
	cm.height = 0.3
	muso.mesh = cm
	muso.material_override = mt
	muso.position = Vector3(-0.38, -0.5, 0)
	muso.rotation_degrees = Vector3(0, 0, -35 + 180)
	n.add_child(muso)
	var coda := MeshInstance3D.new()
	var cb := PrismMesh.new()
	cb.size = Vector3(0.55, 0.3, 0.07)
	coda.mesh = cb
	coda.material_override = mt
	coda.position = Vector3(0.36, 0.52, 0)
	coda.rotation_degrees = Vector3(90, 0, -35)
	n.add_child(coda)
	var pinna := MeshInstance3D.new()
	var pb := PrismMesh.new()
	pb.size = Vector3(0.2, 0.28, 0.05)
	pinna.mesh = pb
	pinna.material_override = mt
	pinna.position = Vector3(0.14, 0.08, 0)
	pinna.rotation_degrees = Vector3(0, 0, -35)
	n.add_child(pinna)
	return n

func _comparse() -> void:
	# l'Editore dei giochi sul palco vicino all'arrivo, legionari e gladiatori lungo il muro
	var yp := P.CY - 925.0 - 13.0
	var yb := P.CY + 925.0 + 13.0
	var posti := [
		["editore", Vector2(2500, yp - 60), PI * 0.5, "saluto", 4.2],
		["legionario", Vector2(2650, yp), PI * 0.5, "fermo", 1.6],
		["lanciere", Vector2(4100, yp), PI * 0.5, "fermo", 1.6],
		["legionario", Vector2(2600, yb), -PI * 0.5, "fermo", 1.6],
		["lanciere", Vector2(4000, yb), -PI * 0.5, "fermo", 1.6],
		["lanciere", Vector2(2900, P.CY), 0.0, "fermo", 0.9],
		["legionario", Vector2(3500, P.CY), PI, "fermo", 0.9],
	]
	scene.comparse = []
	for p in posti:
		var s: PackedScene = _scena(p[0])
		if s == null:
			continue
		var n: Node3D = s.instantiate()
		n.scale = Vector3.ONE * 0.95
		n.position = a3d(p[1], p[4])
		n.rotation.y = p[2]
		radice.add_child(n)
		_anima(n, p[3], randf())
		scene.comparse.append(n)
	# pulvinare: il palco dell'Editore sugli spalti
	var palco := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(6.0, 4.2, 4.0)
	palco.mesh = bm
	palco.material_override = scene.marmo
	palco.position = a3d(Vector2(2500, P.CY - 925.0 - 60.0), 2.1)
	radice.add_child(palco)
	for k in 4:
		var col := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.15
		cc.bottom_radius = 0.17
		cc.height = 3.0
		col.mesh = cc
		col.material_override = scene.marmo
		col.position = a3d(Vector2(2500 - 120 + k * 80, P.CY - 925.0 - 20.0), 5.7)
		radice.add_child(col)
	var tetto := MeshInstance3D.new()
	var tm := PrismMesh.new()
	tm.size = Vector3(6.6, 1.2, 4.4)
	tetto.mesh = tm
	tetto.material_override = scene.marmo
	tetto.position = a3d(Vector2(2500, P.CY - 925.0 - 60.0), 7.8)
	radice.add_child(tetto)

func _scena(n: String) -> PackedScene:
	if not scene.has("glb_" + n):
		scene["glb_" + n] = load("res://assets/3d/%s.glb" % n)
	return scene["glb_" + n]

func _anima(n: Node, nome_anim: String, sfasa := 0.0, vel := 1.0) -> AnimationPlayer:
	var ap := _player(n)
	if ap == null:
		return null
	for nm in ap.get_animation_list():
		var a := ap.get_animation(nm)
		if nm != "caduta" and nm != "saluto":
			a.loop_mode = Animation.LOOP_LINEAR
	if ap.has_animation(nome_anim):
		ap.play(nome_anim, 0.2, vel)
		ap.seek(sfasa * ap.current_animation_length, true)
	return ap

func _player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _player(c)
		if r:
			return r
	return null

func _colora(n: Node, col: Color) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i)
			if mt and mt.resource_name.begins_with("colore_squadra"):
				var key := col.to_html()
				if not mat_colore.has(key):
					var nm := StandardMaterial3D.new()
					nm.albedo_color = col
					nm.roughness = 0.75
					mat_colore[key] = nm
				mi.set_surface_override_material(i, mat_colore[key])
	for c in n.get_children():
		_colora(c, col)

# ============================================================== quadrighe

func collega(motore: Motore, animatore: Animatore) -> void:
	m = motore
	anim = animatore
	for f in quadrighe:
		quadrighe[f].nodo.queue_free()
	quadrighe.clear()
	for k in relitti:
		relitti[k].queue_free()
	relitti.clear()
	for b in m.st.bighe:
		quadrighe[b.f] = _crea_quadriga(b)

func _crea_quadriga(b: Dictionary) -> Dictionary:
	var col = Tema.colore(b.f)
	var radq := Node3D.new()
	radice.add_child(radq)
	var squadra := Node3D.new()
	radq.add_child(squadra)
	var cavalli := []
	var i_f := Dati.FAZIONI.find(b.f)
	for i in 4:
		var mantello: String = MANTELLI[(i_f * 2 + i * 3 + (i_f % 2)) % MANTELLI.size()]
		var cav: Node3D = _scena("cavallo_" + mantello).instantiate()
		cav.scale = Vector3.ONE * SCALA_Q
		# cavallo 1 a sinistra (verso la spina): in coordinate locali la sinistra è -X
		cav.position = Vector3((-1.5 + i) * 0.45, 0, -0.05 * absf(i - 1.5))
		squadra.add_child(cav)
		_colora(cav, col)
		var ap := _anima(cav, "fermo", randf())
		cavalli.append({"nodo": cav, "ap": ap, "stato": "fermo"})
	var polvere := _polvere()
	squadra.add_child(polvere)
	var polvere_c := _polvere(0.5)
	var carro := Node3D.new()
	radq.add_child(carro)
	carro.add_child(polvere_c)
	var biga: Node3D = _scena("biga").instantiate()
	biga.scale = Vector3.ONE * SCALA_Q
	biga.position = Vector3(0, 0, 0.15)
	carro.add_child(biga)
	var aur: Node3D = _scena("auriga").instantiate()
	aur.scale = Vector3.ONE * SCALA_Q * 0.95
	aur.position = Vector3(0, 0.30, 0.35)
	carro.add_child(aur)
	_colora(aur, col)
	var apa := _anima(aur, "guida", randf())
	return {"nodo": radq, "squadra": squadra, "carro": carro, "biga": biga, "auriga": aur, "ap_aur": apa, "cavalli": cavalli, "aur_stato": "guida",
		"polvere": polvere, "polvere_c": polvere_c}

## Sabbia che si alza dietro gli zoccoli e le ruote quando la quadriga corre.
func _polvere(forza := 1.0) -> CPUParticles3D:
	# nuvola chiara e lunga: le particelle restano dove nascono (coordinate del mondo) e si allargano,
	# così dietro ogni quadriga resta una scia di sabbia sollevata che svanisce in qualche secondo
	var p := CPUParticles3D.new()
	p.amount = int(220 * forza)
	p.lifetime = 3.2
	p.emitting = false
	p.local_coords = false
	p.position = Vector3(0, 0.2, 0.9)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.1, 0.1, 0.7)
	p.direction = Vector3(0, 0.55, 1.0)
	p.spread = 40.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.8
	p.gravity = Vector3(0, -0.12, 0)
	p.damping_min = 0.5
	p.damping_max = 1.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0.4))
	cs.add_point(Vector2(0.4, 1.6))
	cs.add_point(Vector2(1, 2.8))
	p.scale_amount_curve = cs
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(0.80, 0.73, 0.62, 0.95), Color(0.78, 0.72, 0.62, 0.7), Color(0.76, 0.71, 0.63, 0.0)])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.3)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.vertex_color_use_as_albedo = true
	mt.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if not scene.has("tex_polvere"):
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var gg := Gradient.new()
		gg.set_color(0, Color(1, 1, 1, 1))
		gg.set_color(1, Color(1, 1, 1, 0))
		gt.gradient = gg
		scene.tex_polvere = gt
	mt.albedo_texture = scene.tex_polvere
	q.material = mt
	p.mesh = q
	return p

func _process(dt: float) -> void:
	if m == null or anim == null:
		return
	for b in m.st.bighe:
		var q: Dictionary = quadrighe.get(b.f, {})
		if q.is_empty():
			continue
		var po = anim.pose(b.f)
		var visibile: bool = not po.is_empty() and (anim.replay or b.stato in ["corre", "libera"] or po.get("corre", false))
		q.nodo.visible = visibile
		if not visibile:
			continue
		var ps: Vector3 = a3d(po.squadra)
		var pc: Vector3 = a3d(po.carro)
		# la quadriga occupa le due caselle: cavalli un po' indietro nella loro, carro un po' avanti nella sua
		var avv := (ps - pc)
		if avv.length() > 0.1:
			var dn := avv.normalized()
			ps -= dn * 0.45
			pc += dn * 0.35
		_orienta(q.squadra, ps, po.dir_s, dt)
		var ha_carro: bool = b.stato == "corre" or (b.stato == "libera" and b.carro_presente)
		q.carro.visible = ha_carro or (b.stato == "libera" and b.auriga == "trascinato")
		q.biga.visible = ha_carro
		# il carro segue la squadra: timone puntato verso i cavalli
		var d := (ps - pc)
		var ang_c: float = atan2(d.z, d.x) if d.length() > 0.2 else po.dir_c
		_orienta(q.carro, pc, ang_c, dt)
		# auriga: guida, frusta, trascinato a terra
		var stato_aur := "guida"
		if b.auriga == "trascinato":
			stato_aur = "trascinato"
		elif b.auriga != "carro":
			stato_aur = "via"
		if stato_aur != q.aur_stato:
			q.aur_stato = stato_aur
			q.auriga.visible = stato_aur != "via"
			if stato_aur == "trascinato":
				q.auriga.rotation_degrees = Vector3(-85, 0, 0)
				q.auriga.position = Vector3(0, 0.25, 0.6)
			else:
				q.auriga.rotation_degrees = Vector3.ZERO
		q.polvere.emitting = po.corre
		q.polvere_c.emitting = po.corre and q.biga.visible
		# cavalli: galoppo quando la quadriga corre, a terra se morti
		for i in q.cavalli.size():
			var cv: Dictionary = q.cavalli[i]
			var c: Dictionary = b.cavalli[i] if i < b.cavalli.size() else {}
			var voluto := "galoppo" if po.corre else "fermo"
			if not c.is_empty() and (c.morto or c.via):
				voluto = "caduta" if not c.via else "via"
			if voluto != cv.stato:
				cv.stato = voluto
				if voluto == "via":
					cv.nodo.visible = false
				elif cv.ap:
					cv.nodo.visible = true
					cv.ap.play(voluto, 0.25, 1.0 + randf() * 0.15)
					if voluto == "galoppo":
						cv.ap.seek(randf() * cv.ap.current_animation_length, true)
	_aggiorna_relitti()
	_aggiorna_segnalini(dt)
	_aggiorna_evidenzia()
	_aggiorna_percorso()
	if soggettiva:
		_cam_soggettiva(dt)
	if segui != "" and m.biga(segui).size() > 0:
		var po2 = anim.pose(segui)
		if not po2.is_empty():
			bersaglio = bersaglio.lerp(a3d(po2.squadra), clampf(dt * 2.0, 0, 1))
			_aggiorna_cam()

func _orienta(n: Node3D, pos: Vector3, ang: float, dt: float) -> void:
	n.position = pos
	var voluto := -ang - PI * 0.5
	n.rotation.y = lerp_angle(n.rotation.y, voluto, clampf(dt * 12.0, 0, 1))

func _aggiorna_relitti() -> void:
	var visti := {}
	for r in m.st.relitti:
		var k := "%s_%d_%s" % [r.f, int(r.sq), r.tipo]
		visti[k] = true
		if relitti.has(k):
			continue
		var n := Node3D.new()
		radice.add_child(n)
		n.position = a3d(P.centro(int(r.sq)))
		n.rotation.y = -anim.direzione(int(r.sq)) - PI * 0.5
		if r.tipo == "carro":
			var bg: Node3D = _scena("biga").instantiate()
			bg.scale = Vector3.ONE * SCALA_Q
			bg.rotation_degrees = Vector3(0, 25, 95)
			bg.position.y = 0.35
			n.add_child(bg)
		elif r.tipo == "squadra":
			for i in 2:
				var cav: Node3D = _scena("cavallo_morello").instantiate()
				cav.scale = Vector3.ONE * SCALA_Q
				cav.position.x = (i - 0.5) * 0.6
				n.add_child(cav)
				var ap := _anima(cav, "caduta")
				if ap:
					ap.seek(ap.current_animation_length, true)
		relitti[k] = n
	# aurighi a piedi
	for b in m.st.bighe:
		var k = "piedi_" + b.f
		if b.auriga == "appiedato" and int(b.app_sq) >= 0:
			if not relitti.has(k):
				var a: Node3D = _scena("auriga").instantiate()
				a.scale = Vector3.ONE * SCALA_Q
				radice.add_child(a)
				_colora(a, Tema.colore(b.f))
				_anima(a, "fermo")
				relitti[k] = a
			var bersagli: Node3D = relitti[k]
			bersagli.position = bersagli.position.lerp(a3d(P.centro(int(b.app_sq))), 0.2)
			visti[k] = true
	for k in relitti.keys():
		if not visti.has(k):
			relitti[k].queue_free()
			relitti.erase(k)

func _aggiorna_segnalini(dt: float) -> void:
	var tu := 3 - int(m.st.segnalini.uova)
	var td := 3 - int(m.st.segnalini.delfini)
	for i in 3:
		var u: Node3D = segnalini.uova[i]
		u.visible = i >= tu
		var dl: Node3D = segnalini.delfini[i]
		var voluto := -1.3 if i < td else 0.0
		dl.rotation.x = lerpf(dl.rotation.x, voluto, clampf(dt * 3.0, 0, 1))

## La rotta: un nastro d'oro sulla sabbia dalla biga alla meta.
func _aggiorna_percorso() -> void:
	if percorso == _percorso_fatto:
		return
	_percorso_fatto = percorso.duplicate()
	if percorso.size() < 2:
		perc_nodo.mesh = null
		perc_lab.visible = false
		return
	var pts := []
	for x in percorso:
		pts.append(P.centro(int(x)))
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 22.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := (b - a).normalized().orthogonal() * w
		for v in [a - n, a + n, b + n, a - n, b + n, b - n]:
			im.surface_add_vertex(a3d(v, 0.13))
	var fine: Vector2 = pts[pts.size() - 1]
	for k in 16:
		var a1 := TAU * k / 16.0
		var a2 := TAU * (k + 1) / 16.0
		im.surface_add_vertex(a3d(fine, 0.14))
		im.surface_add_vertex(a3d(fine + Vector2(cos(a1), sin(a1)) * 45.0, 0.14))
		im.surface_add_vertex(a3d(fine + Vector2(cos(a2), sin(a2)) * 45.0, 0.14))
	im.surface_end()
	perc_nodo.mesh = im
	perc_lab.text = percorso_testo
	perc_lab.position = a3d(fine, 0.6) + Vector3(0, 0.6, 0)
	perc_lab.rotation = Vector3(-PI * 0.5, yaw, 0)
	perc_lab.visible = percorso_testo != ""

func _aggiorna_evidenzia() -> void:
	var im := ImmediateMesh.new()
	if evidenzia.is_empty():
		evid_nodo.mesh = null
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in evidenzia:
		var poly: Array = P.c[int(e.sq)].poly
		var col: Color = e.col
		col.a = 0.35 if e.get("debole", false) else 0.55
		var c := Vector2.ZERO
		for p in poly:
			c += Vector2(p[0], p[1])
		c /= poly.size()
		for j in poly.size():
			var a: Array = poly[j]
			var b: Array = poly[(j + 1) % poly.size()]
			im.surface_set_color(col)
			im.surface_add_vertex(a3d(c, 0.08))
			im.surface_set_color(col)
			im.surface_add_vertex(a3d(Vector2(a[0], a[1]), 0.08))
			im.surface_set_color(col)
			im.surface_add_vertex(a3d(Vector2(b[0], b[1]), 0.08))
	im.surface_end()
	evid_nodo.mesh = im

# ============================================================== telecamera e tocco

func imposta_soggettiva(si: bool) -> void:
	soggettiva = si
	_sogg_yaw = 0.0
	_sogg_pitch = 0.0
	cam.fov = 70.0 if si else 45.0
	if not si:
		_mostra_auriga(_sogg_nascosto, true)
		_sogg_nascosto = ""
		_aggiorna_cam()

func _mostra_auriga(f: String, si: bool) -> void:
	if f != "" and quadrighe.has(f):
		var q: Dictionary = quadrighe[f]
		q.auriga.visible = si and q.aur_stato != "via"

func _cam_soggettiva(dt: float) -> void:
	if sogg_f != _sogg_nascosto:
		_mostra_auriga(_sogg_nascosto, true)
		_sogg_nascosto = sogg_f
		_sogg_yaw = 0.0
	_mostra_auriga(sogg_f, false)
	var q: Dictionary = quadrighe.get(sogg_f, {})
	if q.is_empty() or not q.nodo.visible:
		return
	var avanti: Vector3 = -q.squadra.global_transform.basis.z
	avanti.y = 0
	if avanti.length() < 0.01:
		return
	avanti = avanti.normalized().rotated(Vector3.UP, _sogg_yaw)
	var occhio: Vector3 = q.carro.global_position + Vector3(0, 2.05, 0) - avanti * 0.25
	if not q.biga.visible:
		occhio = q.squadra.global_position + Vector3(0, 3.0, 0) - avanti * 3.0
	var k := clampf(dt * 10.0, 0, 1)
	cam.position = cam.position.lerp(occhio, k) if cam.position.distance_to(occhio) < 6.0 else occhio
	var mira := occhio + avanti * 12.0 + Vector3(0, -1.6 + _sogg_pitch * 8.0, 0)
	cam.look_at(mira, Vector3.UP)

func _aggiorna_cam() -> void:
	if soggettiva:
		return
	pitch = clampf(pitch, deg_to_rad(12), deg_to_rad(88))
	dist = clampf(dist, 4.0, 160.0)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	cam.position = bersaglio + dir * dist
	cam.look_at(bersaglio, Vector3.UP)

func inquadra_biga(f: String) -> void:
	var po = anim.pose(f) if anim else {}
	if po.is_empty():
		return
	bersaglio = a3d(po.squadra)
	dist = minf(dist, 30.0)
	# la telecamera guarda dall'interno dell'arena, verso le tribune
	var verso := -bersaglio
	verso.y = 0
	if verso.length() > 1.0:
		yaw = atan2(verso.x, verso.z)
	_aggiorna_cam()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_tocchi[ev.index] = ev.position
			if _tocchi.size() == 1:
				_premuto = ev.position
				_trascinato = false
			_gesto = {}
		else:
			_tocchi.erase(ev.index)
			if _tocchi.is_empty() and not _trascinato:
				tocco_dito = true
				_tocco(ev.position)
			_gesto = {}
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
			if _gesto.is_empty():
				_gesto = {"d": a.distance_to(b), "ang": (b - a).angle(), "dist": dist, "yaw": yaw, "y": (a.y + b.y) * 0.5, "pitch": pitch}
			else:
				dist = _gesto.dist * _gesto.d / maxf(1.0, a.distance_to(b))
				yaw = _gesto.yaw - ((b - a).angle() - _gesto.ang)
				pitch = _gesto.pitch + ((a.y + b.y) * 0.5 - _gesto.y) * 0.004
				_aggiorna_cam()
		accept_event()
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			dist /= 1.12
			_aggiorna_cam()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			dist *= 1.12
			_aggiorna_cam()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_premuto = ev.position
				_trascinato = false
			elif not _trascinato and _tocchi.is_empty():
				tocco_dito = false
				_tocco(ev.position)
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			_destro = ev.pressed
		accept_event()
	elif ev is InputEventMouseMotion:
		if ev.button_mask == 0 and _tocchi.is_empty() and not _destro:
			var sq := _casella_evidenziata(_a_terra(ev.position))
			if sq != _sopra:
				_sopra = sq
				casella_sopra.emit(sq)
		if _destro:
			yaw -= ev.relative.x * 0.006
			pitch += ev.relative.y * 0.004
			_aggiorna_cam()
		elif ev.button_mask & MOUSE_BUTTON_MASK_LEFT and _tocchi.is_empty():
			if ev.position.distance_to(_premuto) > 8:
				_trascinato = true
			if _trascinato:
				_sposta(ev.relative)
	elif ev is InputEventMagnifyGesture:
		dist /= ev.factor
		_aggiorna_cam()
	elif ev is InputEventPanGesture:
		_sposta(-ev.delta * 10.0)

func _sposta(d: Vector2) -> void:
	if soggettiva:
		# in soggettiva trascinare fa girare la testa dell'auriga
		_sogg_yaw = clampf(_sogg_yaw - d.x * 0.005, -2.6, 2.6)
		_sogg_pitch = clampf(_sogg_pitch + d.y * 0.003, -0.6, 0.6)
		return
	segui = ""
	var f := dist * 0.0016
	var dx := Vector3(cos(yaw), 0, -sin(yaw))
	var dz := Vector3(sin(yaw), 0, cos(yaw))
	bersaglio += (-dx * d.x - dz * d.y) * f
	_aggiorna_cam()

func _a_terra(p: Vector2) -> Vector2:
	var sc := Vector2(vp.size) / size
	var pv := p * sc
	var o := cam.project_ray_origin(pv)
	var dr := cam.project_ray_normal(pv)
	if absf(dr.y) < 0.0001:
		return Vector2(-99999, -99999)
	var t := -o.y / dr.y
	return a2d(o + dr * t)

func _casella_evidenziata(q: Vector2) -> int:
	for e in evidenzia:
		var poly := PackedVector2Array()
		for pp in P.c[int(e.sq)].poly:
			poly.append(Vector2(pp[0], pp[1]))
		if Geometry2D.is_point_in_polygon(q, poly):
			return int(e.sq)
	return -1

func _tocco(p: Vector2) -> void:
	var q := _a_terra(p)
	var sq := _casella_evidenziata(q)
	if sq >= 0:
		casella_toccata.emit(sq)
		return
	if m:
		for b in m.st.bighe:
			var po = anim.pose(b.f)
			if po.is_empty():
				continue
			if q.distance_to(po.squadra) < 70 or q.distance_to(po.carro) < 70:
				biga_toccata.emit(b.f)
				return
	casella_toccata.emit(-1)
