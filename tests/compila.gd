extends SceneTree
func _init():
	for f in ["res://scripts/dati.gd", "res://scripts/pista.gd", "res://scripts/motore.gd", "res://scripts/ia.gd", "res://scripts/main.gd", "res://scripts/mondo3d.gd", "res://scripts/tavolo2d.gd", "res://scripts/registro.gd", "res://scripts/riproduttore.gd", "res://scripts/tema.gd", "res://scripts/circo3d.gd", "res://scripts/tabella_anim.gd"]:
		var s = load(f)
	quit()
