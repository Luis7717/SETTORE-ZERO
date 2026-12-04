# Profilo del piede sinistro nella posa di riposo (Luis 2026-12-04, "non ha le scarpe ma solo i piedi colorati"): per
# fette di altezza e di lunghezza, quanto è largo e alto il piede (scarpa) del modello già ritoccato.
# Uso: $G --headless --path godot -s res://tools/misura_piede.gd
extends SceneTree

const Giocatore := preload("res://scripts/giocatore.gd")
const Figura := preload("res://scripts/partita/figura.gd")
const TV := preload("res://scripts/partita/texture_vista.gd")


func _initialize() -> void:
	var fig := Figura.new()
	root.add_child(fig)
	fig.prepara({}, {}, 0.0, TV.avviso())
	var a := Giocatore._mesh_divisa.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var n := 0
	for p in v:
		if p.y < 0.16 and p.x > 0.0:
			lo = lo.min(p)
			hi = hi.max(p)
			n += 1
	print("piede sx: %d vertici  min %s  max %s" % [n, lo, hi])
	var z := lo.z
	while z <= hi.z + 0.001:
		var x0 := INF
		var x1 := -INF
		var ytop := -INF
		var ybot := INF
		for p in v:
			if p.y < 0.16 and p.x > 0.0 and absf(p.z - z) < 0.01:
				x0 = minf(x0, p.x)
				x1 = maxf(x1, p.x)
				ytop = maxf(ytop, p.y)
				ybot = minf(ybot, p.y)
		print("z %.3f  x %.3f..%.3f (largo %.3f)  y %.3f..%.3f" % [z, x0, x1, x1 - x0, ybot, ytop])
		z += 0.02
	var y := 0.0
	while y < 0.16:
		var c := 0
		for p in v:
			if p.x > 0.0 and absf(p.y - y) < 0.005:
				c += 1
		print("y %.3f  vertici %d" % [y, c])
		y += 0.01
	quit()
