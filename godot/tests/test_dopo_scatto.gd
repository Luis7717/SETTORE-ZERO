# Dopo lo Scatto (Luis 2026-12-04: "dopo uno scatto il giocatore viene facilmente raggiunto di nuovo dagli avversari,
# ci sta che lo raggiungano ma non così in fretta... fallo continuare ad una velocità leggermente superiore"): con
# portaAuto e rifiniture, finito lo scatto il portatore resta di corsa per SCATTO_SLANCIO s, con l'andatura che scende
# piano, e non si mette a proteggere palla (duel.gd SCATTO_SLANCIO, ai.gd humanCarrierAuto).
extends "test_base.gd"

const D := preload("../sim/duel.gd")
const AI := preload("../sim/ai.gd")
const FINESTRA_DOPO := 4.0   # s di misura dopo lo slancio


# fuga: portatore della persona verso +y, avversario poco dietro di lato; Scatto premuto
static func dopo_lo_scatto(seme: int, vecchio: bool, vel_p := -1.0, vel_o := -1.0) -> Dictionary:
	var m := H.scene(seme)
	m.rifiniture = true
	m.portaAuto = true
	var p: R.Player = m.players[9]
	var o: R.Player = m.players[11 + 3]
	H.wake(p, 0.0, -10.0)
	p.fx = 0.0
	p.fy = 1.0
	p.vy = 5.0
	H.give(m, p)
	m.updateCtrl(0)
	H.wake(o, 1.0, -11.5)
	o.fx = 0.0
	o.fy = 1.0
	o.vy = 5.0
	if vel_p >= 0.0:
		velocita(p, vel_p)
	if vel_o >= 0.0:
		velocita(o, vel_o)
	H.run(m, DT)
	var out := {"fuga": m.fleeFor(0)}
	if not m.fleeFor(0):
		m.dispose()
		return out
	m.userSprint(0)
	if vecchio:
		p.dopoScatto = 0.0 # come prima del 2026-12-04
	var ripreso := -1.0
	var t := 0.0
	var vel: Array = []
	while t < D.BURST_T + D.SCATTO_SLANCIO + FINESTRA_DOPO:
		m.step(DT)
		t += DT
		if not suo(m, p):
			ripreso = t if ripreso < 0.0 else ripreso
			break
		if t > D.BURST_T and t < D.BURST_T + D.SCATTO_SLANCIO:
			vel.append(C.hyp(p.vx, p.vy))
		if ripreso < 0.0 and dist(o, p) < 1.5:
			ripreso = t
	var media := 0.0
	for v: float in vel:
		media += v / maxf(1.0, vel.size())
	out.merge({"ripreso": ripreso, "vel": media, "dist": dist(o, p), "palla": suo(m, p), "vmax": m.vmax(p)})
	m.dispose()
	return out


# Velocità e Velocità massima del giocatore (vmax di base.gd la legge dalla sotto-statistica, se c'è)
static func velocita(p: R.Player, v: float) -> void:
	p.st.vel = v
	p.st.sub["vmax"] = v
	p.st.sub["acc"] = v


# il pallone è ancora suo: tra i piedi o allungato da lui con lo Scatto (duel.gd allungo)
static func suo(m: SimMatchScript, p: R.Player) -> bool:
	var b := m.ball
	if b.owner != null:
		return b.owner == p
	return b.kick != null and b.kick.kicker == p and b.kick.type == "allungo"


func test_dopo_lo_scatto_corre_piu_svelto_e_lo_riprendono_piu_tardi() -> bool:
	var semi := 0
	var nuovi := 0.0
	var vecchi := 0.0
	var vn := 0.0
	var vv := 0.0
	for seme in range(1, 7):
		var a := dopo_lo_scatto(seme, false)
		var b := dopo_lo_scatto(seme, true)
		if not a.fuga or not b.fuga:
			continue
		semi += 1
		var fine := D.BURST_T + D.SCATTO_SLANCIO + FINESTRA_DOPO
		nuovi += a.ripreso if a.ripreso >= 0.0 else fine
		vecchi += b.ripreso if b.ripreso >= 0.0 else fine
		vn += a.vel
		vv += b.vel
		note("seme %d: ripreso dopo %.2f s (prima %.2f), andatura %.2f m/s (prima %.2f), vmax %.2f" % [seme, a.ripreso, b.ripreso, a.vel, b.vel, a.vmax])
		check(a.vel > b.vel, "seme %d: dopo lo scatto più svelto (%.2f contro %.2f m/s)" % [seme, a.vel, b.vel])
		check(a.vel < a.vmax * 1.2, "seme %d: non più dello scatto (%.2f m/s, vmax %.2f)" % [seme, a.vel, a.vmax])
	check(semi >= 4, "fuga aperta in quasi tutti i semi (%d)" % semi)
	if semi > 0:
		note("raggiunto (entro 1,5 m) dopo %.2f s, prima %.2f s · andatura dopo lo scatto %.2f m/s, prima %.2f" % [nuovi / semi, vecchi / semi, vn / semi, vv / semi])
		check(nuovi > vecchi + 0.3 * semi, "lo raggiungono più tardi")
		check(nuovi < (D.BURST_T + D.SCATTO_SLANCIO + FINESTRA_DOPO - 0.5) * semi, "ma lo raggiungono ancora (Luis: \"ci sta che lo raggiungano\")")
	return done()


func test_finito_lo_slancio_torna_all_andatura_normale() -> bool:
	var m := H.scene(3)
	m.rifiniture = true
	m.portaAuto = true
	var p: R.Player = m.players[9]
	H.wake(p, 0.0, -10.0)
	H.give(m, p)
	m.updateCtrl(0)
	p.dopoScatto = 0.5
	H.run(m, 1.0)
	eq(p.dopoScatto <= 0.0, true, "lo slancio finisce")
	check(p.spdF <= AI.AUTO_SPD + 1e-6, "andatura normale (%.2f)" % p.spdF)
	m.dispose()
	return done()


func test_senza_rifiniture_lo_scatto_non_lascia_slancio() -> bool:
	var m := H.scene(4)
	m.portaAuto = true
	var p: R.Player = m.players[9]
	var o: R.Player = m.players[11 + 3]
	H.wake(p, 0.0, -10.0)
	p.fy = 1.0
	p.vy = 5.0
	H.give(m, p)
	m.updateCtrl(0)
	H.wake(o, 1.0, -11.5)
	H.run(m, DT)
	if m.fleeFor(0):
		m.userSprint(0)
	eq(p.dopoScatto, 0.0, "niente slancio senza rifiniture")
	m.dispose()
	return done()


# Luis 2026-12-04: "ovviamente deve dipendere dalla velocità del giocatore con il pallone e di quello senza. Se uno è
# nettamente più veloce questo gap deve ridursi o aumentare". L'andatura dopo lo scatto è una frazione della velocità
# massima del portatore (vmax), chi insegue corre con la sua: il portatore veloce si stacca, quello lento viene ripreso
func test_il_distacco_dipende_dalle_velocita_dei_due() -> bool:
	var fine := D.BURST_T + D.SCATTO_SLANCIO + FINESTRA_DOPO
	var casi := {"veloce contro lento": [90.0, 45.0], "pari": [65.0, 65.0], "lento contro veloce": [45.0, 90.0]}
	var tempi := {}
	for nome: String in casi:
		var somma := 0.0
		var n := 0
		for seme in range(1, 5):
			var a := dopo_lo_scatto(seme, false, casi[nome][0], casi[nome][1])
			if not a.fuga:
				continue
			somma += a.ripreso if a.ripreso >= 0.0 else fine
			n += 1
		check(n >= 3, "%s: fuga aperta (%d)" % [nome, n])
		tempi[nome] = somma / maxf(1.0, n)
	note("raggiunto dopo: veloce contro lento %.2f s · pari %.2f s · lento contro veloce %.2f s (oltre %.1f = mai)" % [tempi["veloce contro lento"], tempi["pari"], tempi["lento contro veloce"], fine - 0.01])
	check(tempi["veloce contro lento"] > tempi["pari"] + 0.5, "il portatore più veloce si stacca di più")
	check(tempi["lento contro veloce"] < tempi["pari"] - 0.5, "il portatore più lento viene ripreso prima")
	return done()
