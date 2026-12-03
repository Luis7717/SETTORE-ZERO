# Fluidità delle figure in partita (non è un test: il runner lo ignora). Gioca una partita vera senza finestra (scena
# scenes/partita.tscn con la vista vera, passo fisso di 1/60 s come --veloce) e a ogni fotogramma conta, per ogni
# figura, gli "scatti" che si vedono a schermo (Luis 2026-12-03: "il movimento dei giocatori deve essere più fluido"):
#   - giro del corpo: salto del verso da un fotogramma all'altro (YAW_SALTO) e accelerazione angolare (YAW_ACC);
#   - scatti delle ossa: bacino, ginocchia, caviglie, polsi e testa rispetto al punto della figura, differenza terza della
#     posizione negli ultimi fotogrammi (un movimento continuo, anche veloce, la tiene piccola; un osso che salta no)
#     oltre SCATTO_M;
#   - piedi che scivolano: punta del piede a terra (la più bassa, sotto PIEDE_TERRA) che si sposta sul campo, m/s di partita,
#     per fasce di velocità del giocatore (corsa e fermo, senza clip mocap né giochetti);
#   - pesi dell'albero (fermo/corsa, corsa/scatto, salto) e della clip mocap che saltano più di PESO_SALTO in un fotogramma.
#   $G --headless --path godot -s res://tools/misura_fluidita.gd -- [--seme=1] [--secondi=90] [--bot] [--cause]
#   --bot = la squadra 0 la gioca il dito finto (gesti veri; dipende dall'orologio, quindi non ripetibile al fotogramma)
#   --cause = per gli scatti e i salti del verso stampa anche in che momento erano (stato, clip, calcio...)
extends SceneTree

const YAW_SALTO := 0.3        # rad in un fotogramma (18 rad/s a 60 al secondo): giro che si vede scattare
const YAW_ACC := 0.15         # rad/fotogramma²: il giro cambia velocità di colpo
const SCATTO_M := 0.04        # m: differenza terza della posizione di un osso (rispetto alla figura) in un fotogramma
const PIEDE_TERRA := 0.05     # m: punta del piede sotto questa altezza (e la più bassa delle due) = piede appoggiato
const PESO_SALTO := 0.2       # salto di un peso dell'albero in un fotogramma
const TELETRASPORTO := 0.6    # m del motore in un fotogramma: giocatore messo a posto dal motore (non si conta)
const OSSA := ["pelvis", "calf_l", "calf_r", "foot_l", "foot_r", "hand_l", "hand_r", "Head", "ball_l", "ball_r"]
const SOGLIE := [0.04, 0.08, 0.12, 0.2, 0.3, 0.5]
const FASCE := [0.3, 1.5, 3.0, 5.0, 7.0, 99.0]

var g: Node
var limite := 5400
var fotogrammi := 0
var misurati := 0
var cause := false
var prima := {}               # i → {yaw, dyaw, x, y, pts, pts2, par}
var tot := {}
var dove := {}                # causa → conteggio
var scivola := []             # per fascia: [m scivolati, s a terra]
var ms_posa := 0.0
var traccia := -1
var stampa_strappi := 0
var soglia_stampa := 0.3
var traccia_da := 0


func _initialize() -> void:
	var opz := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			opz[kv[0]] = kv[1] if kv.size() > 1 else "1"
	limite = int(float(opz.get("secondi", "90")) * 60.0)
	cause = opz.has("cause")
	traccia = int(opz.get("traccia", "-1"))
	stampa_strappi = int(opz.get("strappi", "0"))
	soglia_stampa = float(opz.get("soglia", "0.3"))
	traccia_da = int(opz.get("da", "300"))
	for i in FASCE.size():
		scivola.append([0.0, 0.0])
	g = (load("res://scenes/partita.tscn") as PackedScene).instantiate()
	g._opzioni["seme"] = str(opz.get("seme", "1"))
	g._opzioni["veloce"] = "1"
	g._opzioni["senza-replay"] = "1"
	g._opzioni["tempo"] = "600"
	if opz.has("bot"):
		g._opzioni["bot"] = "1"
	root.add_child(g)


func _add(k: String, v: float = 1.0) -> void:
	tot[k] = float(tot.get(k, 0.0)) + v


func _process(_d: float) -> bool:
	if g.m == null or g.stato != "partita":
		return false
	fotogrammi += 1
	if fotogrammi > limite:
		_stampa()
		quit(0)
		return true
	if g.paused or (g._cambio != null and g._cambio.attiva):
		prima.clear()
		return false
	_add("ms_processo", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_misura()
	return false


func _misura() -> void:
	var v: Node = g.vista
	var m: Object = g.m
	var dtg: float = v.t - float(prima.get("t", v.t))
	prima["t"] = v.t
	misurati += 1
	_add("tempo_gioco", dtg)
	for i in m.players.size():
		var p: Object = m.players[i]
		var f: Node3D = v._figs[i]
		if p.off or not is_instance_valid(f) or not f.visible or f.esultanza != null:
			prima.erase(i)
			continue
		if float(f.get("_inerzia_t") if f.get("_inerzia_t") != null else -1.0) >= 0.0:
			_add("inerzia_attiva")
		var pr: Dictionary = prima.get(i, {})
		if not pr.is_empty() and (Vector2(p.x - pr.x, p.y - pr.y).length() > TELETRASPORTO or pr.f != f):
			_add("teletrasporti")
			pr = {}
		var gt: Transform3D = f.global_transform * f.corpo.transform
		var avanti: Vector3 = gt.basis * Vector3.BACK
		var yaw := atan2(avanti.x, avanti.z)
		f._gcache.clear()
		var pts: Array[Vector3] = []   # rispetto al punto della figura sul campo (verso del mondo): la corsa non conta
		var org: Vector3 = f.global_position
		for n: String in OSSA:
			pts.append(gt * f.pos_corpo(n) - org)
		var par := Vector4(f._params[0], f._params[1], f._params[2], f.mocap.peso)
		var c := _causa(p, f, m)
		var nuovo := {"v": Vector2(p.vx, p.vy).length(), "f": f, "x": p.x, "y": p.y, "yaw": yaw, "dyaw": 0.0, "pts": pts, "st": [], "par": par, "org": org}
		if not pr.is_empty():
			_add("figure_fotogrammi")
			var dy := wrapf(yaw - float(pr.yaw), -PI, PI)
			nuovo.dyaw = dy
			if absf(dy) > YAW_SALTO:
				_add("yaw_salti")
				_dove("verso " + c)
			if pr.has("dyaw_ok") and absf(dy - float(pr.dyaw)) > YAW_ACC:
				_add("yaw_acc")
				if absf(dy) <= YAW_SALTO:
					_dove("acc verso " + c)
			nuovo["dyaw_ok"] = true
			_add("yaw_acc_somma", absf(dy - float(pr.dyaw)) if pr.has("dyaw_ok") else 0.0)
			# storia: le ultime tre pose (la più vecchia prima); differenza terza = strappo: un osso che salta la fa
			# grande (2 volte il salto), un movimento continuo anche veloce (corsa, scatto, calcio) la tiene piccola
			var st: Array = (pr.st as Array).duplicate()
			st.append(pr.pts)
			if st.size() > 3:
				st.pop_front()
			nuovo.st = st
			if st.size() == 3:
				var peggio := 0.0
				var chi := ""
				for k in pts.size():
					var a := (pts[k] - 3.0 * (st[2][k] as Vector3) + 3.0 * (st[1][k] as Vector3) - (st[0][k] as Vector3)).length()
					if a > peggio:
						peggio = a
						chi = OSSA[k]
				if traccia == i and fotogrammi >= traccia_da and fotogrammi < traccia_da + 90:
					print("   strappo %.3f %s" % [peggio, chi])
				for soglia: float in SOGLIE:
					if peggio > soglia:
						_add("strappo>%.2f %s" % [soglia, "corsa" if c == "corsa" else "altro"])
				_add("scatto_somma", peggio)
				tot["scatto_max"] = maxf(float(tot.get("scatto_max", 0.0)), peggio)
				if stampa_strappi > 0 and peggio > soglia_stampa:
					stampa_strappi -= 1
					print("STRAPPO f%d g%d %s %s %.2f v=%.2f(prima %.2f) dyaw=%.3f par=%s(prima %s) ts=%.2f/%.2f sprint=%s owner=%s" % [fotogrammi, i, c, chi, peggio,
						Vector2(p.vx, p.vy).length(), float(pr.get("v", 0.0)), nuovo.dyaw, par, pr.par, f._params[3], f._params[4], p.sprint, m.ball.owner == p])
				if peggio > SCATTO_M:
					_add("scatti")
					_dove("osso " + c + " (" + chi + ")")
			var dp: Vector4 = par - (pr.par as Vector4)
			for k in 4:
				if absf(dp[k]) > PESO_SALTO:
					_add(["salto_peso_salto", "salto_peso_moto", "salto_peso_corsa", "salto_peso_mocap"][k])
			if dtg > 0.0 and c == "corsa":
				_piedi(p, f, pts, org, pr.pts, pr.org, dtg)
		prima[i] = nuovo
		if traccia == i and fotogrammi >= traccia_da and fotogrammi < traccia_da + 90:
			print("%d v=%.2f dt=%.4f st=%s c=%s par=%s ts=%.2f fl=%s fr=%s yaw=%.3f" % [fotogrammi, Vector2(p.vx, p.vy).length(), dtg, p.state, c, par, f._params[3], pts[8], pts[9], yaw])


# piede appoggiato (punta più bassa, sotto PIEDE_TERRA) che si sposta sul campo: scivola. Intanto misura quanto
# va indietro rispetto al corpo (velocità "della clip") diviso la velocità della clip nell'albero: la velocità a cui
# la clip di corsa (o di scatto) a velocità 1 non fa scivolare i piedi
func _piedi(p: Object, f: Node3D, pts: Array[Vector3], org: Vector3, pts_prima: Array, org_prima: Vector3, dtg: float) -> void:
	var v := Vector2(p.vx, p.vy).length()
	var fascia := 0
	while v > FASCE[fascia]:
		fascia += 1
	var il := OSSA.find("ball_l")
	var ir := OSSA.find("ball_r")
	var k := il if pts[il].y < pts[ir].y else ir
	if pts[k].y + org.y > PIEDE_TERRA:
		return
	var w := pts[k] + org - (pts_prima[k] as Vector3) - org_prima
	var d := Vector2(w.x, w.z).length()
	scivola[fascia][0] += d
	scivola[fascia][1] += dtg
	var rel := pts[k] - (pts_prima[k] as Vector3)   # piede rispetto al corpo
	var corpo := (org - org_prima) / dtg
	if corpo.length() < 0.5:
		return
	var dir := corpo.normalized()
	var indietro := -rel.dot(dir) / dtg
	if f._params[1] > 0.99 and f._params[2] < 0.01:
		_add("clip_corsa_v", indietro / absf(f._params[3]))
		_add("clip_corsa_n")
		_add("clip_corsa_err", absf(indietro - corpo.length()))
	elif f._params[2] > 0.99:
		_add("clip_scatto_v", indietro / f._params[4])
		_add("clip_scatto_n")
		_add("clip_scatto_err", absf(indietro - corpo.length()))


func _causa(p: Object, f: Node3D, m: Object) -> String:
	if f.mocap.peso > 0.0:
		return "mocap " + f.mocap.tipo + " " + f.mocap.clip
	if p.state != "play":
		return p.state
	if p.kickAnim > 0.0:
		return "calcio"
	if f.mano_gk > 0.0:
		return "mano_gk"
	if f.chino > 0.0:
		return "chino"
	if m.phase != "play":
		return "fase " + m.phase
	return "corsa"


func _dove(k: String) -> void:
	dove[k] = int(dove.get(k, 0)) + 1


func _stampa() -> void:
	var n := maxf(1.0, float(tot.get("figure_fotogrammi", 0.0)))
	var per_min := 3600.0 / n * 22.0   # eventi ogni 22 figure × 1 minuto (60 s × 60 fotogrammi)
	print("FLUIDITÀ  fotogrammi %d, figure·fotogrammi %d, tempo di gioco %.1f s, teletrasporti %d" % [misurati, int(n),
		float(tot.get("tempo_gioco", 0.0)), int(tot.get("teletrasporti", 0.0))])
	print("  verso: salti %d (%.1f/min per 22), accelerazioni %d (%.1f/min), acc media %.4f rad/f²" % [
		int(tot.get("yaw_salti", 0.0)), float(tot.get("yaw_salti", 0.0)) * per_min,
		int(tot.get("yaw_acc", 0.0)), float(tot.get("yaw_acc", 0.0)) * per_min, float(tot.get("yaw_acc_somma", 0.0)) / n])
	print("  ossa: scatti %d (%.1f/min), media %.4f m, massimo %.3f m" % [int(tot.get("scatti", 0.0)),
		float(tot.get("scatti", 0.0)) * per_min, float(tot.get("scatto_somma", 0.0)) / n, float(tot.get("scatto_max", 0.0))])
	print("  pesi che saltano: salto %d, fermo/corsa %d, corsa/scatto %d, mocap %d" % [int(tot.get("salto_peso_salto", 0.0)),
		int(tot.get("salto_peso_moto", 0.0)), int(tot.get("salto_peso_corsa", 0.0)), int(tot.get("salto_peso_mocap", 0.0))])
	var ist := "  strappi per soglia (corsa / altro):"
	for soglia: float in SOGLIE:
		ist += "  >%.2f: %d / %d" % [soglia, int(tot.get("strappo>%.2f corsa" % soglia, 0.0)), int(tot.get("strappo>%.2f altro" % soglia, 0.0))]
	print(ist)
	var riga := "  piedi che scivolano (m/s di partita) per velocità:"
	var da := 0.0
	for i in FASCE.size():
		var s: Array = scivola[i]
		if float(s[1]) > 0.5:
			riga += "  %.1f-%.0f: %.2f (%.0f s)" % [da, FASCE[i], float(s[0]) / float(s[1]), float(s[1])]
		da = FASCE[i]
	print(riga)
	var tot_s := 0.0
	var tot_t := 0.0
	for s: Array in scivola:
		tot_s += float(s[0])
		tot_t += float(s[1])
	print("  piedi che scivolano in media: %.3f m/s" % (tot_s / maxf(tot_t, 0.001)))
	var nc := maxf(1.0, float(tot.get("clip_corsa_n", 0.0)))
	var ns := maxf(1.0, float(tot.get("clip_scatto_n", 0.0)))
	print("  piede a terra rispetto al corpo: corsa a velocità 1 = %.2f m/s (scarto dal corpo %.2f m/s, %d f), scatto = %.2f m/s (scarto %.2f, %d f)" % [
		float(tot.get("clip_corsa_v", 0.0)) / nc, float(tot.get("clip_corsa_err", 0.0)) / nc, int(nc),
		float(tot.get("clip_scatto_v", 0.0)) / ns, float(tot.get("clip_scatto_err", 0.0)) / ns, int(ns)])
	print("  inerzia in corso nel %.1f%% delle figure·fotogrammi; tempo di processo medio %.2f ms a fotogramma" % [
		100.0 * float(tot.get("inerzia_attiva", 0.0)) / n, float(tot.get("ms_processo", 0.0)) / maxf(1.0, float(misurati))])
	print("RIGA|" + JSON.stringify({"yaw_salti": tot.get("yaw_salti", 0.0), "yaw_acc": tot.get("yaw_acc", 0.0),
		"scatti": tot.get("scatti", 0.0), "scivola": tot_s / maxf(tot_t, 0.001), "n": n}))
	if cause:
		var k := dove.keys()
		k.sort_custom(func(a: String, b: String) -> bool: return int(dove[a]) > int(dove[b]))
		for x: String in k.slice(0, 30):
			print("    %5d  %s" % [dove[x], x])
