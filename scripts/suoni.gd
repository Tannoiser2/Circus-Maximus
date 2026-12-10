class_name Suoni
extends Node
## Effetti sonori del Circo (file in assets/audio, sintetizzati da tools/suoni.py):
## il galoppo continuo che cresce con le quadrighe in corsa, il brusio della folla sempre in sottofondo,
## e i colpi: frusta, urti, schianti, dadi, tromba di partenza, gong del turno, boato della folla.
## La scelta «Suoni sì/no» resta salvata.

const COLPI := ["frusta", "urto", "schianto", "tromba", "dado", "turno", "boato"]
var flussi := {}
var giocatori := []
var galoppo: AudioStreamPlayer
var folla: AudioStreamPlayer
var attivi := true
var _vol_galoppo := -80.0
var _vol_folla := -80.0
var in_corsa := false
var corrono := 0

func _ready() -> void:
	attivi = _leggi()
	for n in COLPI:
		var s = load("res://assets/audio/%s.wav" % n)
		if s:
			flussi[n] = s
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		giocatori.append(p)
	galoppo = _ciclo("galoppo")
	folla = _ciclo("folla")

func _ciclo(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s = load("res://assets/audio/%s.wav" % n)
	if s is AudioStreamWAV:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	return p

## Un colpo singolo. vol in dB, tono = velocità di riproduzione (varia un poco per non ripetersi uguale).
func suona(n: String, vol := 0.0, tono := 1.0) -> void:
	if not attivi or not flussi.has(n):
		return
	var p: AudioStreamPlayer = null
	for g in giocatori:
		if not g.playing:
			p = g
			break
	if p == null:
		p = giocatori[0]
	p.stream = flussi[n]
	p.volume_db = vol
	p.pitch_scale = tono * randf_range(0.94, 1.06)
	p.play()

func _process(dt: float) -> void:
	# galoppo: più quadrighe corrono, più forte; la folla brusisce sempre durante la corsa
	var vg := -80.0
	if attivi and in_corsa and corrono > 0:
		vg = -14.0 + 6.0 * log(float(corrono)) / log(8.0)
	var vf := -18.0 if attivi and in_corsa else -80.0
	_vol_galoppo = lerpf(_vol_galoppo, vg, clampf(dt * 4.0, 0, 1))
	_vol_folla = lerpf(_vol_folla, vf, clampf(dt * 1.5, 0, 1))
	_regola(galoppo, _vol_galoppo)
	_regola(folla, _vol_folla)

func _regola(p: AudioStreamPlayer, v: float) -> void:
	p.volume_db = v
	if v > -60.0 and not p.playing:
		p.play(randf() * 1.5)
	elif v <= -60.0 and p.playing:
		p.stop()

func attiva(si: bool) -> void:
	attivi = si
	var f := FileAccess.open("user://cm_suoni.txt", FileAccess.WRITE)
	if f:
		f.store_string("si" if si else "no")

func _leggi() -> bool:
	if FileAccess.file_exists("user://cm_suoni.txt"):
		return FileAccess.get_file_as_string("user://cm_suoni.txt").strip_edges() != "no"
	return true
