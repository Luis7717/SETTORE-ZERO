# Fluidità delle figure in partita (scripts/partita/figura.gd; Luis 2026-12-03: "il movimento dei giocatori deve essere
# più fluido"). Nei test la figura sta fuori dall'albero dei nodi e l'AnimationTree non gira: si controllano il giro del
# corpo (gira: molla con velocità massima), i pesi dell'albero (cambiano piano), il portiere pronto (non lampeggia) e
# le pose calcolate che cambiano di colpo (inerzia), anche in una partita vera del motore guardata come fa vista.gd.
# Misura in partita con le clip vere: tools/misura_fluidita.gd.
extends "test_base.gd"

const Figura := preload("res://scripts/partita/figura.gd")
const TV := preload("res://scripts/partita/texture_vista.gd")
const KIT := {"maglia": Color.RED, "calzoncini": Color.WHITE, "calzettoni": Color.RED, "bordino": Color.WHITE}
const LOOK := {"pelle": Color.TAN, "capelli": Color.BLACK}
const OSSA := ["foot_l", "foot_r", "calf_l", "calf_r", "hand_l", "hand_r", "Head", "pelvis"]
const YAW_SALTO := 0.3        # rad in un fotogramma: giro che si vede scattare
const STRAPPO := 0.2          # m: differenza terza della posizione di un osso (rispetto alla figura): osso che salta
const PARTITA_S := 20.0       # s della partita vera guardata


func nuova() -> Node3D:
	var f := Figura.new()
	f.prepara(KIT, LOOK, 0.0, TV.avviso())
	return f


func ctx(m: Object = null) -> Dictionary:
	return {"t": 0.0, "phase": "play" if m == null else m.phase, "flip": 1.0, "yaw": 0.0,
		"ball": null if m == null else m.ball, "trick": null, "coreo": null, "m": m}


# osso nel riferimento della figura (corpo intero compreso)
func punto(f: Node3D, osso: String) -> Vector3:
	f._gcache.clear()
	return f.transform * (f.corpo.transform * f.pos_corpo(osso))


func test_il_verso_del_corpo_non_scatta_anche_se_il_motore_si_gira_di_colpo() -> bool:
	var f := nuova()
	f.gira(0.0, DT, 0.0, 0.0)
	var peggio := 0.0
	var prima: float = f.rotation.y
	for i in 30:
		f.gira(PI * 0.98, DT, 0.0, 0.0)   # il motore si è girato di colpo (giro sul posto)
		peggio = maxf(peggio, absf(wrapf(f.rotation.y - prima, -PI, PI)))
		prima = f.rotation.y
	check(peggio <= Figura.YAW_VMAX * DT + 1e-4, "giro per fotogramma %.3f rad, al massimo %.3f" % [peggio, Figura.YAW_VMAX * DT])
	near(wrapf(f.rotation.y - PI * 0.98, -PI, PI), 0.0, 0.02, "in mezzo secondo è girato del tutto")
	f.gira(1.0, 0.0, 0.0, 0.0)
	near(f.rotation.y, PI * 0.98, 0.02, "a tempo fermo non gira")
	f.gira(1.0, DT, 10.0, 0.0)   # messo a posto dal motore: subito lì
	near(f.rotation.y, 1.0, 1e-6, "teletrasporto: verso subito")
	f.free()
	return done()


func test_calcio_la_posa_nuova_si_raggiunge_senza_salti() -> bool:
	var p := R.Player.new()
	p.pos = "C"
	p.vx = 5.0
	var f := nuova()
	for i in 10:
		f.posa(p, DT, ctx())
	var prima := punto(f, "foot_r")
	p.vx = 0.0
	p.kickAnim = Figura.KICK_T - DT
	f.posa(p, DT, ctx())
	var primo := punto(f, "foot_r").distance_to(prima)
	# la stessa posa senza inerzia (figura nuova, primo fotogramma): il piede salterebbe di tanto
	var g := nuova()
	g.posa(p, 0.0, ctx())
	var senza := punto(g, "foot_r").distance_to(prima)
	check(primo < 0.06, "piede destro al cambio di posa: %.3f m in un fotogramma" % primo)
	check(senza > 0.15, "senza inerzia il piede salterebbe (%.3f m)" % senza)
	for i in 14:   # passato INERZIA_S la posa è quella del calcio
		p.kickAnim -= DT
		f.posa(p, DT, ctx())
		g.posa(p, 0.0, ctx())
	check(punto(f, "foot_r").distance_to(punto(g, "foot_r")) < 0.01, "passato INERZIA_S la posa è quella del calcio")
	note("piede al cambio di posa %.3f m (senza inerzia %.3f m)" % [primo, senza])
	f.free()
	g.free()
	return done()


class PartitaFinta:
	extends RefCounted
	var phase := "play"
	var restart: Object = null
	var goalsLog: Array = []
	var players: Array = []
	var ball: Object = null


func test_portiere_pronto_non_lampeggia_a_cavallo_della_velocita() -> bool:
	var m := PartitaFinta.new()
	m.ball = R.Ball.new()
	var gk := R.Player.new()
	gk.pos = "P"
	gk.name = "Portiere"
	gk.src = {"name": gk.name}
	gk.fy = 1.0
	m.players = [gk]
	var f := nuova()
	var cambi := 0
	var ramo := -1
	for i in 120:
		gk.vx = 1.12 if (i / 3) % 2 == 0 else 1.3   # a cavallo dei 1,2 m/s di prima
		f.posa(gk, DT, ctx(m))
		if f._ramo != ramo:
			cambi += 1
			ramo = f._ramo
	check(cambi <= 2, "il portiere cambia posa %d volte in 2 s" % cambi)
	f.free()
	return done()


func test_scatto_acceso_e_spento_i_pesi_cambiano_piano() -> bool:
	var p := R.Player.new()
	p.pos = "C"
	p.vx = 6.0
	p.fx = 1.0
	p.fy = 0.0
	var f := nuova()
	f.posa(p, DT, ctx())
	var peggio := 0.0
	var peggio_f := 0.0
	for i in 120:
		p.sprint = (i / 10) % 2 == 0
		p.vx = 6.0 if i < 60 else -2.0   # poi all'indietro: i passi vanno al contrario
		var w: float = f._pesi[2]
		var fr: float = f._freq
		f.posa(p, DT, ctx())
		peggio = maxf(peggio, absf(f._pesi[2] - w))
		peggio_f = maxf(peggio_f, absf(f._freq - fr))
	check(peggio <= DT / Figura.CORSA_S + 1e-4, "peso corsa/scatto: %.3f per fotogramma" % peggio)
	check(peggio_f <= Figura.FREQ_ACC * DT + 1e-4, "frequenza dei passi: %.3f per fotogramma" % peggio_f)
	check(f._freq < 0.0, "all'indietro i passi vanno al contrario")
	f.free()
	return done()


func test_le_clip_hanno_l_interpolazione_cubica() -> bool:
	var f := nuova()
	var player := f.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for nome: String in Figura.CLIP_LISCE:
		var a := player.get_animation(nome)
		var ok := true
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and a.track_get_interpolation_type(t) != Animation.INTERPOLATION_CUBIC:
				ok = false
		check(ok, "%s: tracce di rotazione non cubiche" % nome)
	check(Figura._fase_run >= 0.0 and Figura._fase_run < 1.0 and Figura._len_run > 0.5, "misure della corsa")
	f.free()
	return done()


# partita vera del motore (IA contro IA), figure mosse come in vista.gd: niente giri che scattano né ossa che saltano
func test_partita_vera_niente_scatti() -> bool:
	var m := H.newMatch(5, 9999.0, [false, false], H.mkTeam("A", 70, 3), H.mkTeam("B", 70, 9))
	var figs: Array = []
	for p: R.Player in m.players:
		figs.append(nuova())
	var prima := {}
	var salti_yaw := 0
	var strappi := 0
	var peggio_yaw := 0.0
	var peggio := 0.0
	var dove := ""
	var n := 0
	for passo in int(PARTITA_S * 60.0):
		m.step(DT)
		m.events.clear()
		var c := ctx(m)
		for i in m.players.size():
			var p: R.Player = m.players[i]
			var f: Node3D = figs[i]
			if p.off:
				prima.erase(i)
				continue
			f.position = Vector3(p.x, 0.0, -p.y)
			c.yaw = atan2(p.fx, -p.fy)
			f.gira(c.yaw, DT, p.x, p.y)
			f.posa(p, DT, c)
			var avanti: Vector3 = f.basis * (f.corpo.basis * Vector3.BACK)
			var yaw := atan2(avanti.x, avanti.z)
			var pts: Array[Vector3] = []
			for o: String in OSSA:
				pts.append(punto(f, o) - f.position)
			var pr: Dictionary = prima.get(i, {})
			if not pr.is_empty() and Vector2(p.x - float(pr.x), p.y - float(pr.y)).length() > Figura.TELETRASPORTO:
				pr = {}   # messo a posto dal motore (calcio d'inizio)
			var st: Array = []
			if not pr.is_empty():
				n += 1
				var dy := absf(wrapf(yaw - float(pr.yaw), -PI, PI))
				peggio_yaw = maxf(peggio_yaw, dy)
				if dy > YAW_SALTO:
					salti_yaw += 1
				st = (pr.st as Array).duplicate()
				st.append(pr.pts)
				if st.size() > 3:
					st.pop_front()
				if st.size() == 3:
					for k in pts.size():
						var a := (pts[k] - 3.0 * (st[2][k] as Vector3) + 3.0 * (st[1][k] as Vector3) - (st[0][k] as Vector3)).length()
						if a > peggio:
							peggio = a
							dove = "%s di %s (%s, %s) a %.2f s" % [OSSA[k], p.name, p.state, f.mocap.tipo, m.time]
						if a > STRAPPO:
							strappi += 1
			prima[i] = {"x": p.x, "y": p.y, "yaw": yaw, "pts": pts, "st": st}
	check(salti_yaw == 0, "%d giri del corpo oltre %.2f rad in un fotogramma (peggiore %.3f)" % [salti_yaw, YAW_SALTO, peggio_yaw])
	check(strappi == 0, "%d ossa che saltano oltre %.2f m (peggiore %.3f: %s)" % [strappi, STRAPPO, peggio, dove])
	note("%d figure·fotogrammi: giro massimo %.3f rad/fotogramma, strappo massimo %.3f m (%s)" % [n, peggio_yaw, peggio, dove])
	for f: Node3D in figs:
		f.free()
	return done()
