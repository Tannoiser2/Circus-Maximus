extends SceneTree
## Quanti turni servono per un giro restando in una corsia, senza sforzo (velocità sicura in curva),
## scegliendo ogni turno la velocità migliore (ricerca su tutte le velocità).
func _init() -> void:
	var P := Pista.carica()
	for vm in [16, 20, 24]:
		var riga := "vm %d: " % vm
		for L in range(1, 9):
			var start: int = P.casella_a(L, 0.0, false)
			# programmazione dinamica: per ogni turno, l'insieme delle caselle raggiungibili con progresso s
			var front := {start: 0.0}
			var turni := 0
			var fatto := false
			while not fatto and turni < 30:
				turni += 1
				var nuovo := {}
				for sq in front:
					var q: int = sq
					var cam := [q]
					for i in vm:
						q = P.avanti(q)
						cam.append(q)
					for v in range(1, vm + 1):
						var ok := true
						for i in range(1, v + 1):
							if P.in_curva(cam[i]) and Dati.SICURE[L - 1] < v:
								ok = false
						if not ok:
							continue
						var d: float = P.mezzo(cam[v]) - P.mezzo(sq)
						if d < -2.0: d += 4.0
						var s: float = front[sq] + d
						if s >= 4.0:
							fatto = true
						if not nuovo.has(cam[v]) or nuovo[cam[v]] < s:
							nuovo[cam[v]] = s
				front = nuovo
			riga += "L%d=%d " % [L, turni]
		print(riga)
	quit()
