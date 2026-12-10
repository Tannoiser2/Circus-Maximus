extends SceneTree
func _init():
	for f in ["res://scripts/dati.gd", "res://scripts/pista.gd", "res://scripts/motore.gd", "res://scripts/ia.gd"]:
		var s = load(f)
	quit()
