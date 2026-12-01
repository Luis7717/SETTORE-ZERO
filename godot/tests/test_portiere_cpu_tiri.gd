# Portiere della CPU sui tiri della persona (Luis 2026-12-01: "5 tiri 4 gol", "mi è capitato di tirare male e segnare
# comunque"). Con "rifiniture": reazione legata ai riflessi (GK_REACT_R in match.gd) e tuffo che non va oltre
# paraReachX (parata.gd). Il tiro vicino al portiere lo para di più un portiere bravo; l'angolino vero resta gol.
extends "test_base.gd"


## rasoterra disegnato della persona da (sx, dist m) al punto tx della porta della CPU; ritorna l'esito
func tiro(sd: int, sx: float, dist: float, tx: float, por: float, rif: bool = true) -> String:
	var m := H.scene(sd, [true, false])
	m.paraCtl = true
	m.rifiniture = rif
	m.paraSeed = sd
	var k: R.Player = m.team(0)[9]
	H.wake(k, sx, C.HL - dist)
	k.fx = 0.0
	k.fy = 1.0
	k.st.tir = 65.0
	var g := m.gk(1)
	H.wake(g, 0.0, C.HL - 0.6)
	g.st.por = por
	H.give(m, k)
	m.kick(k, {"type": "shot", "tx": tx, "ty": C.HL, "th": 0.0, "human": true, "tratto": true})
	m.events.clear()
	for i in 180:
		m.step(DT)
		for e: Dictionary in m.events:
			if e.type == "save" and e.p.team == 1:
				return "parata"
			if e.type == "goal":
				return "gol"
		m.events.clear()
		if m.phase != "play":
			return "fuori"
	return "fuori"


func _gol(tx: float, por: float, rif: bool = true) -> int:
	var n := 0
	for sd in range(1, 25):
		if tiro(sd, float(sd % 3 - 1) * 3.0, 10.0 + float(sd % 3) * 3.0, tx, por, rif) == "gol":
			n += 1
	return n


func test_tiro_vicino_al_portiere_conta_la_bravura() -> bool:
	var scarso := _gol(2.0, 50.0)
	var bravo := _gol(2.0, 85.0)
	var prima := _gol(2.0, 85.0, false)
	check(bravo < scarso, "a 2 m dal portiere: il bravo para di più (gol %d contro %d su 24)" % [bravo, scarso])
	check(bravo < prima, "il portiere bravo para più di prima (gol %d contro %d su 24)" % [bravo, prima])
	check(scarso >= 6, "contro lo scarso si segna ancora (%d su 24)" % scarso)
	return done()


func test_angolino_resta_gol() -> bool:
	var g := _gol(3.3, 85.0)
	check(g >= 14, "rasoterra nell'angolino: gol anche col portiere bravo (%d su 24)" % g)
	return done()
