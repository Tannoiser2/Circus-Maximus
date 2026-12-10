class_name Circo3D
extends RefCounted
## Il Circo Massimo ricostruito in 3D attorno alle caselle del tabellone (senza tabelle):
## arena di sabbia con corsie e caselle tracciate, numeri delle velocità sicure, spina di marmo con vasche,
## obelisco, mete, uova e delfini, muro del podio, spalti a gradoni con la folla, carceres (cancelli di partenza)
## in fondo a sinistra, dove passa la griglia di partenza.
## Coordinate: pixel del tabellone -> metri con K (vedi Mondo3D.a3d).

const R_SPINA := 190.0
const R_ESTERNO := 925.0

var P: Pista
var K := 0.02
var radice: Node3D
var a3d: Callable
var mat := {}

func _init(pista: Pista, nodo: Node3D, conv: Callable, k: float) -> void:
	P = pista
	radice = nodo
	a3d = conv
	K = k

func costruisci() -> Dictionary:
	_materiali()
	_arena()
	_linee()
	_numeri()
	_podio()
	_spalti()
	_carceres()
	return _spina()

# ============================================================== materiali e texture

func _materiali() -> void:
	var sabbia := StandardMaterial3D.new()
	var n := NoiseTexture2D.new()
	n.width = 512
	n.height = 512
	n.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	fn.fractal_octaves = 4
	n.noise = fn
	var g := Gradient.new()
	g.set_color(0, Color(0.60, 0.49, 0.34))
	g.set_color(1, Color(0.70, 0.60, 0.43))
	n.color_ramp = g
	sabbia.albedo_texture = n
	sabbia.uv1_scale = Vector3(18, 9, 1)
	sabbia.roughness = 1.0
	var nn := NoiseTexture2D.new()
	nn.width = 512
	nn.height = 512
	nn.seamless = true
	nn.as_normal_map = true
	nn.bump_strength = 4.0
	nn.noise = fn
	sabbia.normal_enabled = true
	sabbia.normal_texture = nn
	sabbia.normal_scale = 0.5
	mat.sabbia = sabbia
	var marmo := StandardMaterial3D.new()
	marmo.albedo_color = Color(0.86, 0.84, 0.79)
	marmo.roughness = 0.55
	mat.marmo = marmo
	var pietra := StandardMaterial3D.new()
	pietra.albedo_color = Color(0.66, 0.58, 0.48)
	pietra.roughness = 0.9
	mat.pietra = pietra
	var tufo := StandardMaterial3D.new()
	tufo.albedo_color = Color(0.58, 0.43, 0.32)
	tufo.roughness = 0.95
	mat.tufo = tufo
	var bronzo := StandardMaterial3D.new()
	bronzo.albedo_color = Color(0.62, 0.45, 0.2)
	bronzo.metallic = 0.6
	bronzo.roughness = 0.45
	mat.bronzo = bronzo
	var acqua := StandardMaterial3D.new()
	acqua.albedo_color = Color(0.22, 0.42, 0.5, 0.85)
	acqua.roughness = 0.1
	acqua.metallic_specular = 0.8
	acqua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.acqua = acqua
	var linee := StandardMaterial3D.new()
	linee.albedo_color = Color(0.30, 0.20, 0.11, 0.9)
	linee.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	linee.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	linee.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.linee = linee
	var gesso := StandardMaterial3D.new()
	gesso.albedo_color = Color(0.95, 0.93, 0.86, 0.75)
	gesso.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gesso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gesso.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.gesso = gesso
	# i sedili: la folla è fatta di figure vere (Dintorni3D.folla), qui resta la pietra dei gradoni
	var folla := StandardMaterial3D.new()
	folla.albedo_color = Color(0.74, 0.68, 0.58)
	folla.roughness = 1.0
	mat.folla = folla
	var arcate := StandardMaterial3D.new()
	arcate.albedo_texture = _texture_arcate()
	arcate.roughness = 0.9
	mat.arcate = arcate

## La folla sui gradoni: tante teste e tuniche colorate, con le fazioni in evidenza.
func _texture_folla() -> ImageTexture:
	var w := 512
	var h := 64
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	im.fill(Color(0.6, 0.52, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var colori := [Color(0.85, 0.82, 0.75), Color(0.7, 0.2, 0.15), Color(0.2, 0.5, 0.25), Color(0.2, 0.3, 0.65),
		Color(0.55, 0.45, 0.35), Color(0.8, 0.65, 0.3), Color(0.45, 0.2, 0.4), Color(0.9, 0.9, 0.85), Color(0.35, 0.28, 0.22)]
	for i in 1400:
		var x := rng.randi_range(0, w - 7)
		var y := rng.randi_range(14, h - 12)
		var c: Color = colori[rng.randi() % colori.size()]
		im.fill_rect(Rect2i(x, y, 5, 10), c)
		im.fill_rect(Rect2i(x + 1, y - 4, 3, 4), Color(0.62, 0.45, 0.33) if rng.randf() < 0.8 else Color(0.25, 0.18, 0.12))
	im.fill_rect(Rect2i(0, h - 6, w, 6), Color(0.72, 0.68, 0.6))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

## Il muro esterno con le arcate.
func _texture_arcate() -> ImageTexture:
	var w := 256
	var h := 256
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	im.fill(Color(0.7, 0.62, 0.5))
	for x in [8, 136]:
		for yy in range(70, 230):
			for xx in range(x + 14, x + 106):
				var cx = x + 60.0
				var dy := float(yy) - 110.0
				var dx = float(xx) - cx
				if yy > 110 or dx * dx + dy * dy < 46.0 * 46.0:
					im.set_pixel(xx, yy, Color(0.2, 0.15, 0.12))
	im.fill_rect(Rect2i(0, 0, w, 18), Color(0.8, 0.74, 0.64))
	im.fill_rect(Rect2i(0, 232, w, 24), Color(0.62, 0.55, 0.45))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# ============================================================== geometria dello stadio

## Punto del contorno a distanza r (pixel) dalla spina, al parametro u in [0, 4):
## 0-1 rettilineo in basso (verso destra), 1-2 curva destra, 2-3 rettilineo in alto, 3-4 curva sinistra.
func punto(r: float, u: float) -> Vector2:
	var uu := fposmod(u, 4.0)
	if uu < 1.0:
		return Vector2(P.XL + (P.XR - P.XL) * uu, P.CY + r)
	if uu < 2.0:
		var a := deg_to_rad(90.0 - 180.0 * (uu - 1.0))
		return Vector2(P.XR + r * cos(a), P.CY + r * sin(a))
	if uu < 3.0:
		return Vector2(P.XR - (P.XR - P.XL) * (uu - 2.0), P.CY - r)
	var b := deg_to_rad(-90.0 + 180.0 * (uu - 3.0))
	return Vector2(P.XL - r * cos(b), P.CY + r * sin(b))

func _campioni(u0: float, u1: float) -> Array:
	var l := []
	var u := u0
	while u < u1 - 0.0001:
		l.append(u)
		var su := fposmod(u, 4.0)
		var passo := 0.25 if (su < 1.0 or (su >= 2.0 and su < 3.0)) else 1.0 / 36.0
		u = minf(u + passo, u1)
	l.append(u1)
	return l

## Fascia tra due raggi (es. il pavimento) lungo [u0, u1].
func _fascia(r0: float, r1: float, u0: float, u1: float, h: float, materiale: Material, uv_s := 0.05) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var us := _campioni(u0, u1)
	var lun := 0.0
	for i in us.size() - 1:
		var a0 := punto(r0, us[i]); var a1 := punto(r0, us[i + 1])
		var b0 := punto(r1, us[i]); var b1 := punto(r1, us[i + 1])
		var d := a0.distance_to(a1) * K
		var v := [a3d.call(a0, h), a3d.call(a1, h), a3d.call(b1, h), a3d.call(b0, h)]
		var uv := [Vector2(lun * uv_s, 0), Vector2((lun + d) * uv_s, 0), Vector2((lun + d) * uv_s, 1), Vector2(lun * uv_s, 1)]
		lun += d
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[k])
			st.add_vertex(v[k])
	var mi := MeshInstance3D.new()
	st.generate_tangents()
	mi.mesh = st.commit()
	mi.material_override = materiale
	radice.add_child(mi)
	return mi

## Parete verticale lungo un raggio, da h0 a h1.
func _parete(r: float, u0: float, u1: float, h0: float, h1: float, materiale: Material, uv_s := 0.1) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var us := _campioni(u0, u1)
	var lun := 0.0
	for i in us.size() - 1:
		var a0 := punto(r, us[i]); var a1 := punto(r, us[i + 1])
		var d := a0.distance_to(a1) * K
		var v := [a3d.call(a0, h0), a3d.call(a1, h0), a3d.call(a1, h1), a3d.call(a0, h1)]
		var uv := [Vector2(lun * uv_s, 1), Vector2((lun + d) * uv_s, 1), Vector2((lun + d) * uv_s, 0), Vector2(lun * uv_s, 0)]
		lun += d
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_uv(uv[k])
			st.add_vertex(v[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = materiale
	var m2 := materiale.duplicate()
	m2.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m2
	radice.add_child(mi)
	return mi

# ============================================================== pezzi

const U_APERTURA := 3.566     # da qui la curva sinistra è aperta verso la griglia di partenza

func _arena() -> void:
	# sabbia solo dentro lo stadio (fino al muro degli spalti) e sulla zona dei cancelli di partenza
	_fascia(0.0, R_ESTERNO + 30.0, 0.0, 4.0, -0.01, mat.sabbia, 0.02)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var a := Vector2(40, 1120)
	var b := Vector2(1700, 2080)
	pm.size = Vector2((b.x - a.x) * K, (b.y - a.y) * K)
	mi.mesh = pm
	var ms := (mat.sabbia as StandardMaterial3D).duplicate()
	ms.uv1_scale = Vector3(pm.size.x / 6.5, pm.size.y / 6.5, 1)
	mi.material_override = ms
	mi.position = a3d.call((a + b) * 0.5, -0.012)
	radice.add_child(mi)

## Le caselle tracciate sulla sabbia (righe scure) e la griglia di partenza (gesso).
func _linee() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sg := SurfaceTool.new()
	sg.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fatti := {}
	for c in P.c:
		var poly: Array = c.poly
		var t: SurfaceTool = sg if c.tipo == "griglia" else st
		var largo := 6.0 if c.tipo == "griglia" else 5.0
		for i in poly.size():
			var a := Vector2(poly[i][0], poly[i][1])
			var b := Vector2(poly[(i + 1) % poly.size()][0], poly[(i + 1) % poly.size()][1])
			var k := "%d_%d_%d_%d" % [roundi(minf(a.x, b.x) / 6), roundi(minf(a.y, b.y) / 6), roundi(maxf(a.x, b.x) / 6), roundi(maxf(a.y, b.y) / 6)]
			if fatti.has(k):
				continue
			fatti[k] = true
			# le caselle sono state ricavate dentro le righe: allargo il segmento fino a metà riga
			var d := (b - a).normalized()
			var nrm := Vector2(-d.y, d.x) * largo
			var a2 := a - d * 3.0
			var b2 := b + d * 3.0
			var q := [a3d.call(a2 - nrm, 0.05), a3d.call(b2 - nrm, 0.05), a3d.call(b2 + nrm, 0.05), a3d.call(a2 + nrm, 0.05)]
			for j in [0, 2, 1, 0, 3, 2]:
				t.set_normal(Vector3.UP)
				t.add_vertex(q[j])
	for coppia in [[st, mat.linee], [sg, mat.gesso]]:
		var mi := MeshInstance3D.new()
		mi.mesh = coppia[0].commit()
		mi.material_override = coppia[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		radice.add_child(mi)

## Velocità sicure incise nella sabbia all'inizio e alla fine di ogni curva, e numeri delle corsie ai cancelli.
func _numeri() -> void:
	var fnt: Font = Tema.titolo()
	for L in range(1, 9):
		var cl: Array = P.corsie[L]
		for i in cl.size():
			var id: int = cl[i]
			var prima: bool = P.in_curva(id) and not P.in_curva(cl[(i - 1 + cl.size()) % cl.size()])
			var ultima: bool = P.in_curva(id) and not P.in_curva(cl[(i + 1) % cl.size()])
			if not (prima or ultima):
				continue
			var l := Label3D.new()
			l.text = str(P.sicura(id))
			l.font = fnt
			l.font_size = 128
			l.pixel_size = 0.008
			l.modulate = Color(0.32, 0.2, 0.1, 0.85)
			l.outline_size = 0
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.double_sided = true
			var c := P.centro(id)
			l.position = a3d.call(c, 0.07)
			var dir: float = (P.centro(P.avanti(id)) - P.centro(P.indietro(id))).angle()
			l.rotation = Vector3(-PI * 0.5, -dir, 0)
			radice.add_child(l)
		# numero della corsia sul cancello di partenza
		var g: Array = P.griglia[L]
		var ln := Label3D.new()
		ln.text = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][L - 1]
		ln.font = fnt
		ln.font_size = 96
		ln.pixel_size = 0.007
		ln.modulate = Color(0.95, 0.93, 0.86, 0.9)
		ln.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		ln.position = a3d.call(P.centro(g[0]), 0.07)
		ln.rotation = Vector3(-PI * 0.5, 0, 0)
		radice.add_child(ln)

## Il muro basso del podio che separa la pista dagli spalti.
func _podio() -> void:
	_parete(R_ESTERNO + 4, 0.0, U_APERTURA, 0.0, 1.6, mat.marmo, 0.3)
	_fascia(R_ESTERNO + 4, R_ESTERNO + 22, 0.0, U_APERTURA, 1.6, mat.marmo)

## Gradoni con la folla, poi il muro esterno con le arcate.
func _spalti() -> void:
	var r := R_ESTERNO + 22.0
	var h := 1.6
	for k in 10:
		var r1 := r + 34.0
		var h1 := h + 0.5
		_parete(r, 0.0, U_APERTURA, h, h1, mat.pietra, 0.4)
		_fascia(r, r1, 0.0, U_APERTURA, h1, mat.folla, 0.11)
		r = r1
		h = h1
	_parete(r, 0.0, U_APERTURA, h, h + 3.0, mat.arcate, 0.18)
	_parete(r + 30.0, 0.0, U_APERTURA, 0.0, h + 3.0, mat.arcate, 0.18)
	_fascia(r, r + 30.0, 0.0, U_APERTURA, h + 3.0, mat.tufo)
	# testate degli spalti verso i cancelli
	for u in [0.0, U_APERTURA]:
		var a: Vector2 = punto(R_ESTERNO, u)
		var b: Vector2 = punto(r + 30.0, u)
		var muro := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var lun := a.distance_to(b) * K
		bm.size = Vector3(lun, h + 3.0, 1.2)
		muro.mesh = bm
		muro.material_override = mat.tufo
		var mezzo: Vector3 = (a3d.call(a, 0.0) + a3d.call(b, 0.0)) * 0.5
		muro.position = mezzo + Vector3(0, (h + 3.0) * 0.5, 0)
		muro.rotation.y = -(b - a).angle()
		radice.add_child(muro)

## I cancelli di partenza: un arco per corsia, sfalsati come le caselle «Corsia».
func _carceres() -> void:
	for L in range(1, 9):
		var g: Array = P.griglia[L]
		var c0 := P.centro(g[0])
		var x := c0.x - 46.5 - 10.0
		var y0 := c0.y - 46.5
		var y1 := c0.y + 46.5
		for y in [y0, y1]:
			var pil := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.45, 3.2, 0.45)
			pil.mesh = bm
			pil.material_override = mat.marmo
			pil.position = a3d.call(Vector2(x, y), 1.6)
			radice.add_child(pil)
		var arch := MeshInstance3D.new()
		var ab := BoxMesh.new()
		ab.size = Vector3(0.6, 0.7, (y1 - y0) * K + 0.45)
		arch.mesh = ab
		arch.material_override = mat.marmo
		arch.position = a3d.call(Vector2(x, c0.y), 3.4)
		radice.add_child(arch)
		# cancello a grata, aperto (le corse sono già partite)
		var grata := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(0.08, 2.6, (y1 - y0) * K * 0.5)
		grata.mesh = gb
		grata.material_override = mat.bronzo
		grata.position = a3d.call(Vector2(x - 25, y0 + 25), 1.3)
		grata.rotation.y = 1.2
		radice.add_child(grata)
		# muro di fondo tra un cancello e il successivo
		if L < 8:
			var g2: Array = P.griglia[L + 1]
			var c2 := P.centro(g2[0])
			var x2 := c2.x - 46.5 - 10.0
			var m := MeshInstance3D.new()
			var mb := BoxMesh.new()
			var a := Vector2(x, y1)
			var b := Vector2(x2, c2.y - 46.5)
			mb.size = Vector3(a.distance_to(b) * K, 3.2, 0.4)
			m.mesh = mb
			m.material_override = mat.tufo
			m.position = (a3d.call(a, 1.6) + a3d.call(b, 1.6)) * 0.5
			m.rotation.y = -(b - a).angle()
			radice.add_child(m)

## La spina: piattaforma di marmo con le vasche, l'obelisco, le mete alle estremità, uova e delfini.
func _spina() -> Dictionary:
	var rs := R_SPINA - 22.0
	var hs := 0.9
	_parete(rs, 0.0, 4.0, 0.0, hs, mat.marmo, 0.3)
	_fascia(0.0, rs, 0.0, 4.0, hs, mat.marmo)
	# vasche d'acqua (euripus) lungo la spina
	for tratto in [[1850.0, 2950.0], [3450.0, 4550.0]]:
		var v := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3((tratto[1] - tratto[0]) * K, 0.12, 3.0)
		v.mesh = bm
		v.material_override = mat.acqua
		v.position = a3d.call(Vector2((tratto[0] + tratto[1]) * 0.5, P.CY), hs + 0.05)
		radice.add_child(v)
		for lato in [-1, 1]:
			var bordo := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3((tratto[1] - tratto[0]) * K, 0.35, 0.25)
			bordo.mesh = bb
			bordo.material_override = mat.marmo
			bordo.position = a3d.call(Vector2((tratto[0] + tratto[1]) * 0.5, P.CY + lato * 80.0), hs + 0.17)
			radice.add_child(bordo)
	# obelisco
	var ob := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.6
	cm.height = 11.0
	cm.radial_segments = 4
	ob.mesh = cm
	ob.material_override = mat.pietra
	ob.position = a3d.call(Vector2(3200, P.CY), hs + 1.2 + 5.5)
	ob.rotation_degrees.y = 45
	radice.add_child(ob)
	var base := MeshInstance3D.new()
	var bbx := BoxMesh.new()
	bbx.size = Vector3(2.2, 1.2, 2.2)
	base.mesh = bbx
	base.material_override = mat.marmo
	base.position = a3d.call(Vector2(3200, P.CY), hs + 0.6)
	radice.add_child(base)
	var punta := MeshInstance3D.new()
	var pp := CylinderMesh.new()
	pp.top_radius = 0.0
	pp.bottom_radius = 0.43
	pp.height = 0.8
	pp.radial_segments = 4
	punta.mesh = pp
	punta.material_override = mat.bronzo
	punta.position = ob.position + Vector3(0, 5.9, 0)
	punta.rotation_degrees.y = 45
	radice.add_child(punta)
	# mete: tre coni dorati su un basamento semicircolare a ogni estremità
	for x in [P.XL - 120.0, P.XR + 120.0]:
		var pied := MeshInstance3D.new()
		var pb := CylinderMesh.new()
		pb.top_radius = 1.5
		pb.bottom_radius = 1.6
		pb.height = 1.4
		pied.mesh = pb
		pied.material_override = mat.marmo
		pied.position = a3d.call(Vector2(x, P.CY), 0.7)
		radice.add_child(pied)
		for k in 3:
			var cono := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.06
			cc.bottom_radius = 0.38
			cc.height = 3.4
			cono.mesh = cc
			cono.material_override = mat.bronzo
			var ang := TAU * k / 3.0
			cono.position = a3d.call(Vector2(x, P.CY), 1.4 + 1.7) + Vector3(cos(ang) * 0.75, 0, sin(ang) * 0.75)
			radice.add_child(cono)
	# uova (vicino all'arrivo, a sinistra) e delfini (a destra) su architravi
	var segn := {"uova": [], "delfini": []}
	var bianco := StandardMaterial3D.new()
	bianco.albedo_color = Color(0.95, 0.93, 0.86)
	bianco.roughness = 0.4
	for lato in [0, 1]:
		var x := 1780.0 if lato == 0 else 4630.0
		for colonna in [-1, 1]:
			var col := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.22
			cc.bottom_radius = 0.25
			cc.height = 3.0
			col.mesh = cc
			col.material_override = mat.marmo
			col.position = a3d.call(Vector2(x, P.CY + colonna * 120.0), hs + 1.5)
			radice.add_child(col)
		var trave := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.6, 0.35, 5.6)
		trave.mesh = tb
		trave.material_override = mat.marmo
		trave.position = a3d.call(Vector2(x, P.CY), hs + 3.15)
		radice.add_child(trave)
		for i in 3:
			var p: Vector3 = a3d.call(Vector2(x, P.CY + (i - 1) * 75.0), hs + 3.35)
			if lato == 0:
				var uovo := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.38
				sm.height = 1.05
				uovo.mesh = sm
				uovo.material_override = bianco
				uovo.position = p + Vector3(0, 0.5, 0)
				radice.add_child(uovo)
				segn.uova.append(uovo)
			else:
				var d := Mondo3D.delfino(mat.bronzo)
				d.position = p + Vector3(0, 0.55, 0)
				radice.add_child(d)
				segn.delfini.append(d)
	return segn
