# CPU che aggredisce il portatore della persona vicino alla sua area (Luis 2026-12-01: "quando un giocatore si
# avvicina all'area di rigore la CPU lo deve aggredire. Al momento corrono indietro e mi permettono un tiro in porta
# veramente troppo pulito"). Con "rifiniture" il difensore tra il portatore e la porta gli esce addosso (blocker in
# sim/ai.gd); lontano dall'area e senza "rifiniture" tutto come prima.
extends "test_base.gd"


## portatore della persona (squadra 0, attacca verso +y) a `dist` m dalla linea di fondo della CPU, un difensore della
## CPU 10 m davanti a lui verso la porta e uno dietro (il più vicino, che insegue); ritorna [partita, portatore, difensore]
func scena(sd: int, dist: float, rif: bool) -> Array:
	var m := H.scene(sd, [true, false])
	m.rifiniture = rif
	m.portaAuto = false
	var c: R.Player = m.team(0)[9]
	H.wake(c, 4.0, C.HL - dist)
	c.fx = 0.0
	c.fy = 1.0
	H.give(m, c)
	var d: R.Player = m.team(1)[2]
	H.wake(d, 1.0, C.HL - dist + 10.0)
	var dietro: R.Player = m.team(1)[6]
	H.wake(dietro, 7.0, C.HL - dist - 7.0)
	H.wake(m.gk(1), 0.0, C.HL - 1.0)
	m.events.clear()
	return [m, c, d]


## distanza tra difensore e portatore dopo `sec` secondi (o quando il portatore perde il pallone)
func distanza_dopo(m: SimMatchScript, c: R.Player, d: R.Player, sec: float) -> float:
	for i in int(sec * 60.0):
		m.step(DT)
		m.events.clear()
		if m.ball.owner != c:
			break
	return C.hyp(d.x - c.x, d.y - c.y)


func test_vicino_area_il_difensore_esce() -> bool:
	for sd in [2, 9, 21]:
		var a := scena(sd, 26.0, true)
		var m: SimMatchScript = a[0]
		check(m.blocker[1] == null, "seme %d: prima del primo passo nessun blocker" % sd)
		var dd := distanza_dopo(m, a[1], a[2], 1.2)
		var b := scena(sd, 26.0, false)
		var dp := distanza_dopo(b[0], b[1], b[2], 1.2)
		check(dd < 3.0, "seme %d: con rifiniture il difensore è addosso al portatore (%.1f m)" % [sd, dd])
		check(dd < dp - 2.0, "seme %d: più vicino che senza (%.1f contro %.1f m)" % [sd, dd, dp])
	return done()


func test_lontano_dall_area_niente_blocker() -> bool:
	var a := scena(4, 55.0, true)
	var m: SimMatchScript = a[0]
	for i in 30:
		m.step(DT)
		m.events.clear()
	check(m.blocker[1] == null, "a 55 m dalla porta nessuno esce apposta")
	return done()


func test_blocker_e_quello_davanti() -> bool:
	var a := scena(6, 26.0, true)
	var m: SimMatchScript = a[0]
	m.step(DT)
	# dal 2026-12-09 (pressing su chi sta davanti) il difensore davanti può essere già il pressatore: esce addosso lo stesso
	check(m.blocker[1] == a[2] or m.presser[1] == a[2], "esce il difensore tra il portatore e la porta, non quello che insegue")
	check(m.blocker[1] != m.team(1)[6], "quello che insegue da dietro non fa il blocker")
	return done()
