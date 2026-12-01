# Retropassaggio (Luis 2026-12-01: "Retropassaggio portiere non può prendere la palla in mano"). Con l'opzione
# "retropassaggio" il portiere che riceve un passaggio di piede o una rimessa di un compagno non lo prende in mano
# (niente ripresa "gk"): lo gioca coi piedi. Di testa sì; senza l'opzione tutto come prima.
extends "test_base.gd"


## passaggio rasoterra del difensore al suo portiere; ritorna [partita, portiere]
func passaggio(sd: int, retro: bool, tm: int = 1, testa: bool = false) -> Array:
	var m := H.scene(sd, [false, false])
	m.rifiniture = true
	m.retroOn = retro
	var dir: float = 1.0 if tm == 0 else -1.0 # verso dove attacca la squadra tm
	var gy: float = -dir * C.HL                # la sua porta
	for p: R.Player in m.players:
		H.wake(p, (p.i % 11 - 5) * 5.0, dir * 25.0 + (p.team - 0.5) * 2.0) # tutti lontani, nella metà avversaria
	var g := m.gk(tm)
	H.wake(g, 0.0, gy + dir * 4.0)
	var d: R.Player = m.team(tm)[3]
	H.wake(d, 4.0, gy + dir * 22.0)
	H.give(m, d)
	m.kick(d, {"type": "ground", "tx": g.x, "ty": g.y})
	if testa:
		m.ball.kick.testa = true
	m.events.clear()
	return [m, g]


## passi finché il portiere ha il pallone: {preso, mani (ripresa gk), retro (evento)}
func arriva(m: SimMatchScript, g: R.Player) -> Dictionary:
	var r := {"preso": false, "mani": false, "retro": false}
	for i in 360:
		m.step(DT)
		for e: Dictionary in m.events:
			if e.type == "retropassaggio" and e.p == g:
				r.retro = true
		m.events.clear()
		if m.ball.owner == g:
			r.preso = true
			r.mani = m.phase == "restart" and m.restart != null and m.restart.type == "gk"
			return r
	return r


func test_passaggio_di_piede_niente_mani() -> bool:
	for tm in 2:
		for sd in [3, 11, 27]:
			var a := passaggio(sd, true, tm)
			var r := arriva(a[0], a[1])
			check(r.preso, "seme %d squadra %d: il portiere arriva sul pallone" % [sd, tm])
			check(not r.mani, "seme %d squadra %d: non lo prende in mano" % [sd, tm])
			check(r.retro, "seme %d squadra %d: evento retropassaggio" % [sd, tm])
	return done()


func test_poi_lo_gioca_coi_piedi() -> bool:
	for sd in [3, 11, 27]:
		var a := passaggio(sd, true)
		var m: SimMatchScript = a[0]
		var g: R.Player = a[1]
		var r := arriva(m, g)
		check(r.preso and not r.mani, "seme %d: pallone al portiere tra i piedi" % sd)
		var via := false
		for i in 600: # 10 s: la CPU lo passa o lo spazza
			m.step(DT)
			m.events.clear()
			if m.ball.owner != g:
				via = true
				break
		check(via, "seme %d: il portiere se ne libera coi piedi" % sd)
	return done()


func test_di_testa_si_prende_in_mano() -> bool:
	var a := passaggio(5, true, 1, true)
	var r := arriva(a[0], a[1])
	check(r.preso and r.mani, "colpo di testa di un compagno: in mano come sempre")
	check(not r.retro, "niente evento retropassaggio")
	return done()


func test_senza_opzione_come_prima() -> bool:
	for sd in [3, 11]:
		var a := passaggio(sd, false)
		var r := arriva(a[0], a[1])
		check(r.preso and r.mani, "seme %d: senza opzione il portiere lo prende in mano" % sd)
	return done()


## passaggio disegnato dalla persona (squadra 0) al suo portiere, come nel gioco (tratto, human, opzioni del gioco)
func passaggio_persona(sd: int, gk_auto: bool, tipo: String = "ground") -> Array:
	var m := H.scene(sd, [true, false])
	m.rifiniture = true
	m.retroOn = true
	m.portaAuto = true
	m.paraCtl = true
	m.autoGk[0] = gk_auto
	for p: R.Player in m.players:
		H.wake(p, (p.i % 11 - 5) * 5.0, 25.0 + (p.team - 0.5) * 2.0)
	var g := m.gk(0)
	H.wake(g, 1.0, -C.HL + 4.0)
	var d: R.Player = m.team(0)[3]
	H.wake(d, 6.0, -C.HL + 24.0)
	H.give(m, d)
	m.kick(d, {"type": tipo, "tx": g.x, "ty": g.y, "tratto": true, "human": true})
	m.events.clear()
	return [m, g]


func test_passaggio_della_persona_niente_mani() -> bool:
	for auto in [true, false]:
		for sd in [2, 9, 21]:
			var a := passaggio_persona(sd, auto)
			var r := arriva(a[0], a[1])
			check(r.preso, "seme %d auto %s: il portiere arriva sul pallone" % [sd, auto])
			check(not r.mani, "seme %d auto %s: non lo prende in mano" % [sd, auto])
	return done()
