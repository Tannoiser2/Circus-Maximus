class_name Dintorni3D
extends RefCounted
## Intorno al Circo Massimo: il cielo a 360 gradi con la città sullo sfondo, il terreno, il Palatino con i
## palazzi imperiali a nord, templi e portici sull'Aventino a sud, l'arco trionfale in fondo alla curva, pini
## a ombrello e cipressi. E la folla: migliaia di spettatori semplificati e colorati su tutti i gradoni, che
## saltano e agitano le braccia (animazione nello shader, nessun costo per figura).
## Coordinate: pixel del tabellone -> metri come in Mondo3D.a3d (K = 0.02 m per pixel).

var P: Pista
var radice: Node3D
var a3d: Callable
var circo: Circo3D
var mat := {}
var colonne := []        # Transform3D di tutte le colonne (un'unica MultiMesh)
var pini := []
var cipressi := []
var rng := RandomNumberGenerator.new()

func _init(pista: Pista, nodo: Node3D, conv: Callable, c: Circo3D) -> void:
	P = pista
	radice = nodo
	a3d = conv
	circo = c
	rng.seed = 2753

func costruisci() -> void:
	_materiali()
	_terreno()
	_palatino()
	_aventino()
	_arco()
	_alberi()
	_multimesh_colonne()
	folla()

static func cielo(env: Environment) -> void:
	var tex: Texture2D = load("res://assets/img/panorama_roma.jpg")
	if tex == null:
		return
	var sm := PanoramaSkyMaterial.new()
	sm.panorama = tex
	var sky := Sky.new()
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY

func _materiali() -> void:
	for k in [["marmo", Color(0.88, 0.86, 0.80), 0.6], ["intonaco", Color(0.84, 0.68, 0.50), 0.95], ["intonaco2", Color(0.78, 0.58, 0.42), 0.95],
			["tegole", Color(0.62, 0.32, 0.22), 0.9], ["terra", Color(0.47, 0.44, 0.30), 1.0], ["prato", Color(0.38, 0.44, 0.26), 1.0],
			["fronde", Color(0.20, 0.32, 0.17), 1.0], ["tronco", Color(0.36, 0.26, 0.18), 1.0], ["bronzo", Color(0.55, 0.42, 0.22), 0.5]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = k[1]
		m.roughness = k[2]
		mat[k[0]] = m
	mat.arcate = circo.mat.arcate

func _p(x: float, y: float, h := 0.0) -> Vector3:
	return a3d.call(Vector2(x, y), h)

func _scatola(pos: Vector3, size: Vector3, m: Material, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos + Vector3(0, size.y * 0.5, 0)
	mi.rotation.y = yaw
	radice.add_child(mi)
	return mi

# ------------------------------------------------------------------ terreno

## Intorno allo stadio: prato, e una strada lastricata che gira tutto attorno alle arcate.
func _terreno() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	mi.mesh = pm
	var prato := mat.prato.duplicate() as StandardMaterial3D
	var n := NoiseTexture2D.new()
	n.width = 256
	n.height = 256
	n.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	n.noise = fn
	var g := Gradient.new()
	g.set_color(0, Color(0.33, 0.40, 0.22))
	g.set_color(1, Color(0.45, 0.50, 0.28))
	n.color_ramp = g
	prato.albedo_texture = n
	prato.albedo_color = Color.WHITE
	prato.uv1_scale = Vector3(90, 90, 1)
	mi.material_override = prato
	mi.position = _p(P.W * 0.5, P.H * 0.5, -0.06)
	radice.add_child(mi)
	var lastr := StandardMaterial3D.new()
	lastr.albedo_texture = _texture_lastricato()
	lastr.roughness = 0.95
	var r_fuori := Circo3D.R_ESTERNO + 22.0 + 34.0 * 10 + 30.0
	circo._fascia(r_fuori - 10.0, r_fuori + 300.0, 0.0, 4.0, -0.03, lastr, 0.12)

## Lastre di pietra irregolari con le fughe scure.
func _texture_lastricato() -> ImageTexture:
	var w := 256
	var im := Image.create(w, w, false, Image.FORMAT_RGB8)
	im.fill(Color(0.36, 0.33, 0.29))
	var y := 0
	while y < w:
		var hh := rng.randi_range(28, 48)
		var x := -rng.randi_range(0, 40)
		while x < w:
			var ww := rng.randi_range(36, 70)
			var c := Color(0.62, 0.58, 0.51).lerp(Color(0.72, 0.68, 0.6), rng.randf())
			im.fill_rect(Rect2i(maxi(0, x + 2), y + 2, mini(ww - 4, w - maxi(0, x + 2)), mini(hh - 4, w - y - 2)), c)
			x += ww
		y += hh
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# ------------------------------------------------------------------ edifici

## Un tempio: podio, colonnato su tutti i lati, cella, architrave, frontone e tetto a capanna.
func tempio(c: Vector3, yaw: float, lung: float, larg: float, alt: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var nodo := Node3D.new()
	nodo.position = c
	nodo.basis = b
	radice.add_child(nodo)
	var podio := alt * 0.18
	var hc := alt * 0.62
	var add := func(pos: Vector3, size: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		nodo.add_child(mi)
	add.call(Vector3(0, podio * 0.5, 0), Vector3(larg + 1.0, podio, lung + 1.0), mat.marmo)
	add.call(Vector3(0, podio + hc * 0.5, -lung * 0.12), Vector3(larg * 0.66, hc, lung * 0.7), mat.intonaco)
	add.call(Vector3(0, podio + hc + alt * 0.04, 0), Vector3(larg + 0.4, alt * 0.08, lung + 0.4), mat.marmo)
	# tetto: un prisma lungo tutto il tempio
	var tetto := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(larg + 0.8, alt * 0.2, lung + 0.8)
	tetto.mesh = pr
	tetto.material_override = mat.tegole
	tetto.position = Vector3(0, podio + hc + alt * 0.08 + alt * 0.1, 0)
	nodo.add_child(tetto)
	# colonne
	var r := clampf(larg * 0.045, 0.25, 0.8)
	var nx := maxi(4, int(larg / (r * 4.2)))
	var nz := maxi(5, int(lung / (r * 4.2)))
	for i in nx:
		for j in nz:
			if i != 0 and i != nx - 1 and j != 0 and j != nz - 1:
				continue
			var x := -larg * 0.5 + r + (larg - 2 * r) * i / float(nx - 1)
			var z := -lung * 0.5 + r + (lung - 2 * r) * j / float(nz - 1)
			var t := Transform3D(b.scaled(Vector3(r, hc, r)), c + b * Vector3(x, podio + hc * 0.5, z))
			colonne.append(t)

## Un portico: una fila di colonne con il tetto, lungo e stretto.
func portico(a: Vector3, bpos: Vector3, alt: float, prof: float) -> void:
	var d := bpos - a
	var lun := d.length()
	var yaw := atan2(d.x, d.z)
	var bs := Basis(Vector3.UP, yaw)
	var n := int(lun / 3.2)
	for i in n + 1:
		var p := a + d * (i / float(maxi(1, n)))
		colonne.append(Transform3D(Basis().scaled(Vector3(0.35, alt, 0.35)), p + Vector3(0, alt * 0.5, 0)))
		colonne.append(Transform3D(Basis().scaled(Vector3(0.35, alt, 0.35)), p + bs * Vector3(prof, 0, 0) + Vector3(0, alt * 0.5, 0)))
	var mezzo := (a + bpos) * 0.5 + bs * Vector3(prof * 0.5, 0, 0)
	var t := _scatola(mezzo + Vector3(0, alt, 0), Vector3(prof + 1.0, 0.35, lun + 1.0), mat.tegole)
	t.rotation.y = yaw
	var muro := _scatola(mezzo + bs * Vector3(prof * 0.5 + 0.4, 0, 0), Vector3(0.6, alt, lun), mat.intonaco2)
	muro.rotation.y = yaw

## Un palazzo a più piani con le arcate.
func palazzo(c: Vector3, yaw: float, larg: float, prof: float, alt: float) -> void:
	var m := mat.arcate.duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3(larg / 6.0, alt / 6.0, 1)
	m.albedo_color = [Color(1, 0.95, 0.88), Color(1.05, 0.9, 0.78), Color(0.95, 0.85, 0.75)][rng.randi() % 3]
	_scatola(c, Vector3(larg, alt, prof), m, yaw)
	var t := _scatola(c + Vector3(0, alt, 0), Vector3(larg + 0.8, 0.8, prof + 0.8), mat.tegole, yaw)

func _palatino() -> void:
	# il colle: una terrazza larga a nord del rettilineo alto, con i palazzi imperiali
	var y0 := P.CY - 1600.0
	var colle := _scatola(_p((P.XL + P.XR) * 0.5, y0 - 500), Vector3(150, 9, 26), mat.prato)
	var fronte := _scatola(_p((P.XL + P.XR) * 0.5, y0 - 150), Vector3(130, 6, 4), mat.arcate)
	var xs := [P.XL - 400, P.XL + 300, P.XL + 1100, P.XL + 1900, P.XL + 2700, P.XR - 200, P.XR + 500]
	for i in xs.size():
		var alt := rng.randf_range(10, 17)
		palazzo(_p(xs[i], y0 - 520 - rng.randf_range(-120, 120), 9), 0.0, rng.randf_range(12, 20), rng.randf_range(10, 16), alt)
	tempio(_p(P.XL + 1500, y0 - 420, 9), 0.0, 22, 14, 12)
	tempio(_p(P.XR - 900, y0 - 420, 9), 0.0, 18, 12, 10)
	# il palco imperiale che guarda l'arena
	portico(_p(P.XL + 900, y0 + 40), _p(P.XR - 600, y0 + 40), 6.0, 4.0)

func _aventino() -> void:
	var y0 := P.CY + 1900.0
	portico(_p(P.XL + 500, y0 + 10), _p(P.XR - 300, y0 + 10), 5.0, 4.0)
	var xs := [P.XL - 300, P.XL + 700, P.XL + 1700, P.XL + 2600, P.XR + 300]
	for i in xs.size():
		if i % 2 == 0:
			tempio(_p(xs[i], y0 + 900, 0), PI, rng.randf_range(16, 24), rng.randf_range(10, 14), rng.randf_range(9, 13))
		else:
			palazzo(_p(xs[i], y0 + 850), PI, rng.randf_range(12, 18), 10, rng.randf_range(8, 13))
	# case più lontane
	for k in 14:
		var x := rng.randf_range(P.XL - 1500, P.XR + 1500)
		var y := y0 + rng.randf_range(1300, 2600)
		palazzo(_p(x, y), rng.randf_range(-0.3, 0.3), rng.randf_range(8, 16), rng.randf_range(8, 12), rng.randf_range(6, 12))

## L'arco trionfale in fondo alla curva (l'arco di Tito del Circo).
func _arco() -> void:
	var c := _p(P.XR + 1500, P.CY)
	var yaw := PI * 0.5
	var b := Basis(Vector3.UP, yaw)
	for s in [-1.0, 1.0]:
		var pil := _scatola(c + b * Vector3(s * 5.0, 0, 0), Vector3(4.0, 11.0, 4.5), mat.marmo)
		pil.rotation.y = yaw
	var att := _scatola(c + Vector3(0, 11.0, 0), Vector3(14.0, 4.0, 4.6), mat.marmo)
	att.rotation.y = yaw
	var quad := _scatola(c + Vector3(0, 15.0, 0), Vector3(6.0, 2.0, 3.0), mat.bronzo)
	quad.rotation.y = yaw
	# templi ai lati dell'arco
	tempio(_p(P.XR + 1700, P.CY - 1000), -PI * 0.5, 20, 13, 11)
	tempio(_p(P.XR + 1700, P.CY + 1000), -PI * 0.5, 18, 12, 10)
	palazzo(_p(P.XR + 2400, P.CY), PI * 0.5, 30, 12, 12)
	# dietro i cancelli di partenza, a ovest
	portico(_p(P.XL - 2000, P.CY - 1100), _p(P.XL - 2000, P.CY + 1100), 6.0, 5.0)
	palazzo(_p(P.XL - 2600, P.CY - 600), PI * 0.5, 22, 12, 14)
	palazzo(_p(P.XL - 2600, P.CY + 700), PI * 0.5, 18, 12, 11)

func _alberi() -> void:
	for k in 70:
		var ang := rng.randf() * TAU
		var x := (P.XL + P.XR) * 0.5 + cos(ang) * rng.randf_range(3200, 5200)
		var y := P.CY + sin(ang) * rng.randf_range(1700, 3000)
		var pos: Vector3 = _p(x, y)
		if absf(y - (P.CY - 2100)) < 500 and x > P.XL - 600 and x < P.XR + 600:
			pos.y += 9.0   # sul Palatino
		if rng.randf() < 0.55:
			pini.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), pos))
		else:
			cipressi.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), pos))
	# tronchi e chiome dei pini, cipressi: tre MultiMesh
	var tr := CylinderMesh.new()
	tr.top_radius = 0.25
	tr.bottom_radius = 0.35
	tr.height = 9.0
	tr.radial_segments = 6
	_mm(tr, mat.tronco, pini.map(func(t): return t * Transform3D(Basis(), Vector3(0, 4.5, 0))))
	var ch := SphereMesh.new()
	ch.radius = 4.5
	ch.height = 3.2
	ch.radial_segments = 10
	ch.rings = 5
	_mm(ch, mat.fronde, pini.map(func(t): return t * Transform3D(Basis(), Vector3(0, 9.5, 0))))
	var ci := SphereMesh.new()
	ci.radius = 1.1
	ci.height = 11.0
	ci.radial_segments = 8
	ci.rings = 6
	_mm(ci, mat.fronde, cipressi.map(func(t): return t * Transform3D(Basis(), Vector3(0, 5.5, 0))))

func _multimesh_colonne() -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.85
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 8
	cm.rings = 1
	_mm(cm, mat.marmo, colonne)

func _mm(mesh: Mesh, m: Material, trasf: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = trasf.size()
	for i in trasf.size():
		mm.set_instance_transform(i, trasf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	radice.add_child(mi)
	return mi

# ------------------------------------------------------------------ la folla

const SHADER_FOLLA := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 colore;
void vertex() {
	float fase = INSTANCE_CUSTOM.a;
	float t = TIME * (1.6 + fase * 1.8) + fase * 40.0;
	float salta = step(0.62, fract(fase * 13.7));
	VERTEX.y += max(0.0, sin(t)) * 0.10 * salta;
	if (COLOR.g > 0.5) {
		float onda = 0.5 + 0.5 * sin(t * 3.0);
		VERTEX.y += onda * 0.14;
		VERTEX.x *= 1.0 + 0.25 * sin(t * 3.0);
	}
	colore = COLOR.r > 0.5 ? vec3(0.76, 0.56, 0.42) * (0.8 + 0.4 * fract(fase * 5.3)) : INSTANCE_CUSTOM.rgb;
}
void fragment() {
	ALBEDO = colore;
	ROUGHNESS = 1.0;
}
"""

## Una figura seduta iper semplificata: tunica, testa e braccia alzate (colore dei vertici: r = pelle, g = braccia).
static func figura() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parti := [
		[Vector3(0, 0.42, 0), Vector3(0.36, 0.55, 0.24), Color(0, 0, 0)],      # tunica
		[Vector3(0, 0.12, 0.12), Vector3(0.34, 0.2, 0.36), Color(0, 0, 0)],    # gambe sedute
		[Vector3(0, 0.82, 0), Vector3(0.2, 0.22, 0.2), Color(1, 0, 0)],        # testa
		[Vector3(-0.22, 0.86, 0.02), Vector3(0.08, 0.34, 0.08), Color(1, 1, 0)],  # braccia (pelle che si muove)
		[Vector3(0.22, 0.86, 0.02), Vector3(0.08, 0.34, 0.08), Color(1, 1, 0)],
	]
	for p in parti:
		var bm := BoxMesh.new()
		bm.size = p[1]
		var ar := bm.get_mesh_arrays()
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		for i in idx:
			st.set_color(p[2])
			st.set_normal(n[i])
			st.add_vertex(v[i] + p[0])
	return st.commit()

func folla() -> void:
	var colori := [Color(0.85, 0.82, 0.75), Color(0.72, 0.18, 0.14), Color(0.18, 0.5, 0.24), Color(0.18, 0.3, 0.66),
		Color(0.55, 0.45, 0.35), Color(0.86, 0.68, 0.22), Color(0.48, 0.2, 0.46), Color(0.94, 0.93, 0.88),
		Color(0.35, 0.28, 0.22), Color(0.9, 0.5, 0.15), Color(0.5, 0.72, 0.9), Color(0.62, 0.3, 0.2)]
	var trasf := []
	var dati := []
	var r0 := Circo3D.R_ESTERNO + 22.0
	for k in 10:
		var r := r0 + 34.0 * k + 15.0
		var h := 1.6 + 0.5 * (k + 1)
		var u := 0.004
		var passo := 0.0
		var prec: Vector2 = circo.punto(r, u)
		while u < Circo3D.U_APERTURA - 0.004:
			u += 0.0025
			var q: Vector2 = circo.punto(r, u)
			passo += q.distance_to(prec)
			prec = q
			if passo < 29.0:
				continue
			passo = rng.randf_range(-4.0, 4.0)
			if rng.randf() < 0.06:
				continue
			var dentro: Vector2 = circo.punto(r - 60.0, u) - q
			var yaw := atan2(dentro.x, dentro.y)
			var pos: Vector3 = a3d.call(q, h)
			var s := rng.randf_range(0.9, 1.1)
			trasf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), pos))
			var c: Color = colori[rng.randi() % colori.size()]
			c.a = rng.randf()
			dati.append(c)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = figura()
	mm.instance_count = trasf.size()
	for i in trasf.size():
		mm.set_instance_transform(i, trasf[i])
		mm.set_instance_custom_data(i, dati[i])
	var sh := Shader.new()
	sh.code = SHADER_FOLLA
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(mi)
