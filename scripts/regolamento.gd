class_name Regolamento
extends Control
func _ready() -> void:
	var b := Tema.pulsante("Chiudi")
	b.pressed.connect(queue_free)
	add_child(b)
