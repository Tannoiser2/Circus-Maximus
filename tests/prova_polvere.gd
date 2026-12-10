extends SceneTree
var n := 0
var mondo
func _initialize():
	mondo = Mondo3D.new()
	mondo.size = Vector2(1280, 720)
	root.add_child(mondo)
func _process(_d: float) -> bool:
	n += 1
	if n == 5:
		var p: CPUParticles3D = mondo._polvere()
		mondo.radice.add_child(p)
		p.global_position = Vector3(0, 0.5, 0)
		p.emitting = true
		mondo.bersaglio = Vector3(0, 0, 0)
		mondo.dist = 14.0
		mondo.pitch = deg_to_rad(25)
		mondo._aggiorna_cam()
		print("emitting ", p.emitting, " amount ", p.amount)
	if n == 60:
		root.get_viewport().get_texture().get_image().save_png("/tmp/foto/prova_polvere.png")
		quit()
	return false
