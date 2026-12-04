# Misure delle clip mocap dei calci (assets/mocap/mocap.res): dove stanno piedi, ginocchi e bacino rispetto al corpo
# nei momenti del calcio (appoggio del piede, carica, contatto, accompagnamento), per allineare piede e pallone del
# motore e scegliere i tempi della carica (figura_mocap.gd). Riferimento del corpo come nel convertitore: +X sinistra,
# +Y su, +Z avanti; metri del modello (in partita × Coord.SCALE).
# Uso: $G --headless --path godot -s res://tools/misura_calci.gd [-- --clip=collo_dx --passo=0.033]
extends SceneTree

const FM := preload("res://scripts/partita/figura_mocap.gd")
const MODELLO := preload("res://assets/models/athlete.glb")
const CLIP := ["piatto_dx", "collo_dx", "rigore1_dx", "rigore2_dx"]
const OSSA := ["pelvis", "foot_l", "ball_l", "foot_r", "ball_r", "calf_r", "calf_l", "spine_03", "hand_l", "hand_r"]


func _initialize() -> void:
	var opz := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			opz[p[0]] = p[1] if p.size() > 1 else "1"
	var sk := _scheletro()
	var lib := FM.libreria()
	var passo := float(opz.get("passo", "0.0333"))
	var clip: Array = CLIP if not opz.has("clip") else [String(opz.clip)]
	for n: String in clip:
		var an := lib.get_animation(n)
		var inf := FM.info(n)
		print("== %s  durata %.3f  contatto %.3f  info %s" % [n, an.length, float(inf.get("contatto", 0.0)), str(inf)])
		print("   t      rel  | foot_l (x y z)        | ball_r (x y z)        | knee_r (x y z)        | pelvis y  | spine_03 (x z) | hand_l (x y z)")
		var t := 0.0
		while t <= an.length + 1e-6:
			var fl := _pos(sk, an, "ball_l", t)
			var br := _pos(sk, an, "ball_r", t)
			var kr := _pos(sk, an, "calf_r", t)
			var pv := _pos(sk, an, "pelvis", t)
			var s3 := _pos(sk, an, "spine_03", t)
			var hl := _pos(sk, an, "hand_l", t)
			print("  %.3f %+.3f | %+.2f %+.2f %+.2f      | %+.2f %+.2f %+.2f      | %+.2f %+.2f %+.2f      | %.2f      | %+.2f %+.2f    | %+.2f %+.2f %+.2f" % [
				t, t - float(inf.get("contatto", 0.0)), fl.x, fl.y, fl.z, br.x, br.y, br.z, kr.x, kr.y, kr.z, pv.y, s3.x - pv.x, s3.z - pv.z, hl.x, hl.y, hl.z])
			t += passo
	sk.free()
	quit()


# scheletro del modello in posa a T, da solo
func _scheletro() -> Skeleton3D:
	var r := MODELLO.instantiate()
	var sk := r.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	sk.get_parent().remove_child(sk)
	sk.owner = null
	for c in sk.get_children():
		sk.remove_child(c)
		c.free()
	r.free()
	return sk


# posizione di un osso nel riferimento del corpo (+X sinistra, +Y su, +Z avanti) all'istante t, dalle tracce della clip
func _pos(sk: Skeleton3D, an: Animation, osso: String, t: float) -> Vector3:
	var catena: Array[int] = []
	var b := sk.find_bone(osso)
	while b >= 0:
		catena.push_front(b)
		b = sk.get_bone_parent(b)
	var g := Transform3D.IDENTITY
	for k in catena:
		var nome := sk.get_bone_name(k)
		var rest := sk.get_bone_rest(k)
		var q := rest.basis.get_rotation_quaternion()
		var o := rest.origin
		var tr := an.find_track(NodePath("Armature/Skeleton3D:" + nome), Animation.TYPE_ROTATION_3D)
		if tr >= 0:
			q = an.rotation_track_interpolate(tr, t)
		var tp := an.find_track(NodePath("Armature/Skeleton3D:" + nome), Animation.TYPE_POSITION_3D)
		if tp >= 0:
			o = an.position_track_interpolate(tp, t)
		g = g * Transform3D(Basis(q), o)
	return g.origin
