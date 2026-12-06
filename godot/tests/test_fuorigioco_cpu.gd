# Passaggi della CPU e fuorigioco (Luis 2026-12-06, "ho notato spesso l'avversario in fuorigioco"): con le rifiniture
# la CPU non passa (né in profondità) a chi è già oltre la linea; senza, come prima.
extends "res://tests/test_base.gd"


# squadra 0 col pallone a centrocampo, un attaccante 6 m oltre la linea del fuorigioco e nessun altro compagno libero
func _scena(rif: bool) -> Array:
	var m := H.newMatch(3, 9999.0, [false, false], H.mkTeam("A", 70, 11, "4-4-2"), H.mkTeam("B", 60, 22), "",
		{"rifiniture": rif, "attacco": true})
	m.phase = "play"
	m.restart = null
	var c: R.Player = m.players[6]
	H.wake(c, 0.0, 0.0)
	H.give(m, c)
	# difesa avversaria alta a 20 m: penultimo difensore lì
	for o: R.Player in m.team(1):
		if o.pos == "P":
			H.wake(o, 0.0, 45.0)
		else:
			H.wake(o, (o.i % 5 - 2) * 9.0, 20.0 + (o.i % 3))
	var punta: R.Player = m.players[9]
	H.wake(punta, 2.0, 26.0) # oltre la linea
	for q: R.Player in m.team(0):
		if q != c and q != punta and q.pos != "P":
			H.wake(q, q.x, -30.0) # gli altri dietro e lontani
	m.computeLines()
	return [m, c, punta]


func test_niente_passaggi_a_chi_e_in_fuorigioco() -> bool:
	var s := _scena(true)
	var m: SimMatchScript = s[0]
	var volte := 0
	for k in 60:
		var o: Variant = m.passOptions(s[1])
		if o != null and o.m == s[2]:
			volte += 1
	eq(volte, 0, "con le rifiniture mai alla punta in fuorigioco (né filtrante)")
	m.dispose()
	# senza rifiniture il filtrante a lui c'era (motore di prima, confronti col JS)
	var s2 := _scena(false)
	var m2: SimMatchScript = s2[0]
	var prima := 0
	for k in 60:
		var o2: Variant = m2.passOptions(s2[1])
		if o2 != null and o2.m == s2[2]:
			prima += 1
	note("senza rifiniture: %d/60 alla punta in fuorigioco" % prima)
	m2.dispose()
	return done()


# chi era in fuorigioco al calcio del compagno lascia correre il pallone: non ci va e non lo tocca
func test_chi_e_in_fuorigioco_lascia_correre() -> bool:
	var s := _scena(true)
	var m: SimMatchScript = s[0]
	var c: R.Player = s[1]
	var punta: R.Player = s[2]
	# passaggio rasoterra della squadra 0 che arriva addosso alla punta in fuorigioco
	m.kick(c, {"type": "ground", "tx": punta.x, "ty": punta.y})
	check(m.ball.kick != null and m.ball.kick.off.has(punta), "la punta è segnata in fuorigioco al calcio")
	check(m.lasciaFuorigioco(punta), "la lascia correre")
	check(not m.lasciaFuorigioco(c), "chi calcia no")
	var fischi := 0
	var sua := false
	for k in 240:
		m.step(1.0 / 60.0)
		for e: Dictionary in m.events:
			if String(e.type) == "offside":
				fischi += 1
		m.events.clear()
		if m.ball.owner == punta:
			sua = true
		if m.phase != "play":
			break
	eq(fischi, 0, "niente fischio")
	check(not sua, "la punta non l'ha presa")
	m.dispose()
	# senza rifiniture come prima
	var s2 := _scena(false)
	var m2: SimMatchScript = s2[0]
	m2.kick(s2[1], {"type": "ground", "tx": s2[2].x, "ty": s2[2].y})
	check(not m2.lasciaFuorigioco(s2[2]), "senza rifiniture niente cambia")
	m2.dispose()
	return done()
