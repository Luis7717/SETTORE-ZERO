# Punti del viso nella posa di riposo (naso, narici, bocca) per dipingere il viso nello shader della divisa
# (Luis 2026-12-03, "migliora la grafica delle facce"). Uso: $G --headless --path godot -s res://tools/misura_viso_punti.gd
extends SceneTree

const Giocatore := preload("res://scripts/giocatore.gd")
const Viso := preload("res://scripts/partita/viso.gd")
const Figura := preload("res://scripts/partita/figura.gd")
const TV := preload("res://scripts/partita/texture_vista.gd")


func _initialize() -> void:
	var fig := Figura.new()
	root.add_child(fig)
	fig.prepara({"main": "#c8102e"}, {}, 0.0, TV.avviso())
	var a := Giocatore._mesh_divisa.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var w := Giocatore._peso_testa
	var d: Dictionary = Viso.dati
	var pr: Vector4 = d.proiezione
	print("proiezione ", pr, " mento ", d.mento, " occhio ", d.occhio)
	# naso: punto più avanti vicino alla linea di mezzo, sotto gli occhi
	var naso := Vector3(0, 0, -INF)
	for i in v.size():
		if w[i] > 0.5 and absf(v[i].x) < 0.01 and v[i].y < pr.y and v[i].y > pr.y - 0.08 and v[i].z > naso.z:
			naso = v[i]
	print("punta del naso ", naso, " ey ", naso.y - pr.y)
	# profilo della linea di mezzo: z per y, dal naso al mento
	var y := pr.y + 0.06
	while y > d.mento - 0.01:
		var zmax := -INF
		for i in v.size():
			if w[i] > 0.3 and absf(v[i].x) < 0.006 and absf(v[i].y - y) < 0.003:
				zmax = maxf(zmax, v[i].z)
		print("ey %+.3f  z %.4f" % [y - pr.y, zmax])
		y -= 0.005
	# larghezza della testa davanti all'altezza della bocca e delle narici
	quit()
