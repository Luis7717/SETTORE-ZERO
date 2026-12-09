# Tiri da fuori area della CPU (Luis 2026-12-09: "l'avversario tira spesso da lontano al posto di cercare di
# avvicinarsi, soprattutto dalle zone centrali. Un tiro da lontano ogni tanto non è un problema, tutti o quasi invece
# si"). Con "rifiniture" oltre LONG_DA m: campo libero davanti = avanza; il tentativo si decide una volta per pallone
# ricevuto (_lontanoK in sim/ai.gd). Misura in partite vere: tools/misura_tiri_cpu.gd.
extends "test_base.gd"


## portatore della CPU (squadra 1, attacca verso −y) a `dist` m dalla porta, al centro; nessuno davanti a lui.
## Ritorna [partita, portatore]
func scena(sd: int, dist: float, rif: bool) -> Array:
	var m := H.scene(sd, [true, false])
	m.rifiniture = rif
	var c: R.Player = m.team(1)[9]
	H.wake(c, 0.0, -C.HL + dist)
	c.fx = 0.0
	c.fy = -1.0
	H.give(m, c)
	for p: R.Player in m.team(0): # tutti gli altri lontani, dietro di lui
		if p.pos != "P":
			H.wake(p, p.x, -C.HL + dist + 15.0)
	H.wake(m.gk(0), 0.0, -C.HL + 1.0)
	m.events.clear()
	return [m, c]


## tira entro `sec` secondi? (e da quanti metri)
func tira_entro(m: SimMatchScript, c: R.Player, sec: float) -> float:
	for i in int(sec * 60.0):
		m.step(DT)
		m.events.clear()
		var k = m.ball.kick
		if k != null and k.type == "shot" and k.kicker == c:
			return C.hyp(m.ball.x, m.ball.y + C.HL)
		if m.ball.owner != c:
			return -1.0
	return -1.0


func test_campo_libero_avanza_invece_di_tirare_da_24_m() -> bool:
	var lontani := 0
	var prima := 0
	for sd in range(1, 11):
		var a := scena(sd, 24.0, true)
		var d := tira_entro(a[0], a[1], 1.0)
		if d > 20.0:
			lontani += 1
		var b := scena(sd, 24.0, false)
		if tira_entro(b[0], b[1], 1.0) > 20.0:
			prima += 1
	check(lontani <= 1, "con rifiniture e campo libero quasi mai il tiro da 24 m (%d su 10)" % lontani)
	check(prima >= 7, "senza rifiniture tirava quasi sempre (%d su 10)" % prima)
	return done()


func test_la_scelta_si_fa_una_volta_per_pallone() -> bool:
	var a := scena(3, 24.0, true)
	var m: SimMatchScript = a[0]
	var c: R.Player = a[1]
	m.step(DT)
	for i in 60:
		m.step(DT)
		m.events.clear()
	if m.ball.owner == c:
		check(c.lontanoDa == c.presaT, "decisione presa per questo pallone")
	return done()
