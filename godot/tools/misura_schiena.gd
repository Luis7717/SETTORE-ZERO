# Profilo della schiena nella posa di riposo (Luis 2026-12-03, "la schiena dei giocatori, tipo una sporgenza"): per
# ogni altezza quanto sporgono dietro (z minimo) la schiena al centro e a metà scapola, e il davanti (petto).
# Uso: $G --headless --path godot -s res://tools/misura_schiena.gd
extends SceneTree

const Giocatore := preload("res://scripts/giocatore.gd")
const Figura := preload("res://scripts/partita/figura.gd")
const TV := preload("res://scripts/partita/texture_vista.gd")


func _initialize() -> void:
	var fig := Figura.new()
	root.add_child(fig)
	fig.prepara({"main": "#c8102e"}, {}, 0.0, TV.avviso())
	var a := Giocatore._mesh_divisa.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var y := 1.62
	while y > 0.95:
		var z0 := INF
		var z1 := INF
		var zf := -INF
		var z2 := INF
		var x2 := 0.0
		for i in v.size():
			if absf(v[i].y - y) > 0.016:
				continue
			var ax := absf(v[i].x)
			if ax < 0.03:
				z0 = minf(z0, v[i].z)
				zf = maxf(zf, v[i].z)
			elif ax > 0.06 and ax < 0.12:
				z1 = minf(z1, v[i].z)
			elif ax >= 0.12 and ax < 0.26 and v[i].z < z2:
				z2 = v[i].z
				x2 = ax
		print("y %.3f  dietro centro %.4f  scapola %.4f  spalla %.4f (x %.3f)  davanti %.4f" % [y, z0, z1, z2, x2, zf])
		y -= 0.03
	quit()
