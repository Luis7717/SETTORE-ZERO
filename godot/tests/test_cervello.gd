# Cervello dei compagni senza palla (sim/cervello.gd, opzione "cervello", Luis 2026-12-03: "spesso il giocatore senza
# palla mi corre incontro o taglia dalla parte sbagliata"). Scene brevi e ripetibili: niente corsa incontro al
# portatore libero, appoggio solo se è pressato, taglio sul lato cieco del difensore e mai addosso a lui, niente due
# compagni nello stesso spazio, mai oltre il fuorigioco, niente cambi di meta continui; opzione spenta = motore identico.
extends "test_base.gd"

const Cervello := preload("../sim/cervello.gd")


static func _impronta(m: SimMatchScript) -> float:
	var h: float = m.ball.x * 3.0 + m.ball.y * 7.0 + m.ball.h * 11.0
	for p: R.Player in m.players:
		h = h * 1.0000001 + p.x * 13.0 + p.y * 17.0 + p.vx * 19.0 + p.vy * 23.0
	return h


func _traccia(extra: Dictionary, sec: float, sd: int) -> Array:
	var ta := H.mkTeam("A", 62, sd * 7 + 1, "4-3-3")
	var tb := H.mkTeam("B", 62, sd * 13 + 5)
	var m := H.newMatch(sd, 60.0, [false, false], ta, tb, "", extra)
	var out: Array = []
	for i in int(sec * 60.0):
		m.step(DT)
		out.append(_impronta(m))
		m.events.clear()
	out.append(m.score.duplicate())
	return out


func test_spento_come_prima_acceso_cambia() -> bool:
	var opz := {"attacco": true, "rifiniture": true, "contatti": true}
	var base := _traccia(opz, 30.0, 4)
	var spento := opz.duplicate()
	spento["cervello"] = false
	eq(_traccia(spento, 30.0, 4), base, "opzione spenta = come senza opzione")
	var acceso := opz.duplicate()
	acceso["cervello"] = true
	var a1 := _traccia(acceso, 30.0, 4)
	check(a1 != base, "opzione accesa: la partita cambia")
	eq(_traccia(acceso, 30.0, 4), a1, "acceso: la partita resta ripetibile (stesso seme = stessa partita)")
	var pesi := acceso.duplicate()
	pesi["cervelloPesi"] = Cervello.PESI.duplicate()
	eq(_traccia(pesi, 30.0, 4), a1, "pesi passati uguali alle costanti = stessa partita")
	return done()


# Scena: squadra 0 (CPU) col pallone a centrocampo, 4-4-2 contro 4-4-2 schierato; il portatore è libero (nessuno entro
# 10 m) e guarda avanti. cx, cy = portatore; difesa della squadra 1 con la linea a `linea`.
func _scena(on: bool, cx: float = 0.0, cy: float = -6.0, linea: float = 16.0) -> SimMatchScript:
	var m := H.scene(9, [false, false])
	m.attaccoOn = true
	m.rifiniture = true
	m.cervelloOn = [on, on]
	var t0 := m.team(0)
	var t1 := m.team(1)
	H.wake(t0[0], 0.0, -46.0)
	H.wake(t0[1], -26.0, -14.0)
	H.wake(t0[2], -9.0, -22.0)
	H.wake(t0[3], 9.0, -22.0)
	H.wake(t0[4], 26.0, -14.0)
	H.wake(t0[5], -24.0, 2.0)
	H.wake(t0[6], cx, cy)
	H.wake(t0[7], 10.0, -2.0)
	H.wake(t0[8], 24.0, 4.0)
	H.wake(t0[9], -7.0, linea - 2.0)
	H.wake(t0[10], 8.0, linea - 3.0)
	H.wake(t1[0], 0.0, 47.0)
	for k in range(1, 5):
		H.wake(t1[k], -21.0 + (k - 1) * 14.0, linea)
	for k in range(5, 9):
		H.wake(t1[k], -21.0 + (k - 5) * 14.0, linea - 12.0)
	H.wake(t1[9], -14.0, linea - 26.0)
	H.wake(t1[10], 15.0, linea - 24.0)
	var c: R.Player = t0[6]
	c.fx = 0.0
	c.fy = 1.0
	H.give(m, c)
	c.aiT = 99.0 # il portatore non decide da solo durante la scena
	m.computeLines()
	m.computeChasers()
	return m


## passi del motore col portatore fermo sul posto (non passa, non dribbla): si guardano solo i compagni
func _avanza(m: SimMatchScript, sec: float, cb: Callable = Callable()) -> void:
	var c: R.Player = m.ball.owner
	for i in int(sec * 60.0):
		c.aiT = 99.0
		c.tx = c.x
		c.ty = c.y
		m.step(DT)
		m.events.clear()
		if m.ball.owner != c:
			return
		if cb.is_valid():
			cb.call(m)


func test_non_corre_incontro_al_portatore_libero() -> bool:
	var m := _scena(true)
	var c: R.Player = m.ball.owner
	check(m.nearOpp(c.x, c.y, 0) > 8.0, "scena: portatore libero")
	var peggio := {"v": 0.0, "d": 99.0, "chi": ""}
	var contati := {"n": 0}
	_avanza(m, 2.5, func(mm: SimMatchScript) -> void:
		# conta solo finché il portatore è libero e ha linee di passaggio (lì venirgli incontro non serve)
		if mm.cvPress[0] or mm.cvOpz[0] < Cervello.CV_FREE_OPZ:
			return
		contati.n += 1
		for q: R.Player in mm.team(0):
			if q == c or q.pos == "P":
				continue
			var d: float = C.hyp(q.x - c.x, q.y - c.y)
			if d > 15.0 or (q.y - c.y) < -2.0:
				continue
			var vr: float = (q.vx * (c.x - q.x) + q.vy * (c.y - q.y)) / maxf(d, 0.1)
			if vr > float(peggio.v):
				peggio.v = vr
				peggio.chi = q.name
			peggio.d = minf(float(peggio.d), d))
	check(int(contati.n) > 30, "scena: portatore libero con linee per almeno mezzo secondo (%d passi)" % contati.n)
	check(float(peggio.v) < 2.0, "nessun compagno davanti corre verso il portatore libero (max %.1f m/s, %s)" % [peggio.v, peggio.chi])
	check(float(peggio.d) > 6.0, "nessuno gli va addosso (minimo %.1f m)" % peggio.d)
	# per confronto: col motore di prima i due d'appoggio gli venivano incontro sul cerchio di 8-11 m
	var m0 := _scena(false)
	var c0: R.Player = m0.ball.owner
	var vmax0 := {"v": 0.0}
	_avanza(m0, 2.5, func(mm: SimMatchScript) -> void:
		for q: R.Player in mm.team(0):
			if q == c0 or q.pos == "P":
				continue
			var d: float = C.hyp(q.x - c0.x, q.y - c0.y)
			if d < 15.0 and (q.y - c0.y) >= -2.0:
				vmax0.v = maxf(float(vmax0.v), (q.vx * (c0.x - q.x) + q.vy * (c0.y - q.y)) / maxf(d, 0.1)))
	note("prima: corsa verso il portatore fino a %.1f m/s" % vmax0.v)
	return done()


func test_appoggio_se_pressato() -> bool:
	var m := _scena(true)
	var c: R.Player = m.ball.owner
	# due avversari addosso al portatore e le linee chiuse: uno dei due più vicini viene a offrirsi
	var t1 := m.team(1)
	H.wake(t1[6], c.x + 1.2, c.y + 1.5)
	H.wake(t1[7], c.x - 1.5, c.y + 1.0)
	t1[6].stun = 999.0 # fermi addosso a lui: pressano senza contrastare (la scena guarda i compagni)
	t1[7].stun = 999.0
	m.computeChasers()
	check(m.cvPress[0], "portatore pressato")
	_avanza(m, 1.5)
	var vicino := 99.0
	for q: R.Player in m.team(0):
		if q != c and q.pos != "P":
			vicino = minf(vicino, C.hyp(q.tx - c.x, q.ty - c.y))
	check(vicino < Cervello.CV_SUP_R + 3.0, "un compagno si offre vicino al portatore pressato (meta a %.1f m)" % vicino)
	return done()


func test_taglio_sul_lato_cieco_mai_addosso() -> bool:
	# portatore libero sulla sinistra che guarda avanti, punta davanti al difensore centrale destro, tanto spazio
	# dietro la difesa: se taglia, taglia dalla parte opposta al pallone e senza passare addosso al difensore
	var m := _scena(true, -16.0, 0.0, 14.0)
	var a: R.Player = m.team(0)[10]
	var dd: R.Player = m.team(1)[3] # difensore a x = 7, y = 14
	H.wake(a, dd.x - 0.5, 9.0)
	m.computeLines()
	m.computeChasers()
	var tagli := {"n": 0, "cieco": 0, "addosso": 0}
	_avanza(m, 2.0, func(mm: SimMatchScript) -> void:
		if a.cvK != Cervello.K_TAGLIO:
			return
		tagli.n += 1
		if signf(a.cvX - dd.x) == -signf(mm.ball.x - dd.x):
			tagli.cieco += 1
		var si := C.segInfo(dd.x, dd.y, a.x, a.y, a.cvX, a.cvY)
		if si[1] > 0.08 and si[1] < 0.95 and si[0] < 1.0:
			tagli.addosso += 1)
	check(int(tagli.n) > 0, "la punta davanti a tanto spazio taglia in profondità")
	eq(int(tagli.cieco), int(tagli.n), "il taglio va sul lato cieco del difensore (opposto al pallone)")
	eq(int(tagli.addosso), 0, "la corsa non passa addosso al difensore")
	check(a.cvY <= m.offLine[0] - Cervello.CV_OFF_GAP + 0.01, "meta mai oltre il fuorigioco (%.1f, linea %.1f)" % [a.cvY, m.offLine[0]])
	return done()


func test_compagni_mai_nello_stesso_spazio() -> bool:
	var m := _scena(true)
	var t0 := m.team(0)
	# due compagni messi uno sull'altro e uno sulla linea di passaggio di un altro
	H.wake(t0[9], -5.0, 12.0)
	H.wake(t0[10], -4.0, 12.5)
	H.wake(t0[7], -2.5, 3.0)
	m.computeChasers()
	var c: R.Player = m.ball.owner
	_avanza(m, 1.2)
	check(m.ball.owner == c, "scena: il portatore ha ancora il pallone")
	var mates: Array = []
	for q: R.Player in t0:
		if q != c and q.pos != "P":
			mates.append(q)
	var minimo := 99.0
	var stessa := 0
	for i in mates.size():
		var a: R.Player = mates[i]
		for j in mates.size():
			var b: R.Player = mates[j]
			if j > i:
				minimo = minf(minimo, C.hyp(a.tx - b.tx, a.ty - b.ty))
			if j != i and C.hyp(b.tx - c.x, b.ty - c.y) > 6.0:
				var si := C.segInfo(a.tx, a.ty, c.x, c.y, b.tx, b.ty)
				if si[1] > 0.15 and si[1] < 0.9 and si[0] < 1.0:
					stessa += 1
	check(minimo > 5.0, "mete dei compagni ad almeno 5 m l'una dall'altra (minimo %.1f m)" % minimo)
	eq(stessa, 0, "nessun compagno fermo sulla linea di passaggio di un altro")
	return done()


func test_mai_oltre_il_fuorigioco_e_niente_cambi_continui() -> bool:
	var m := _scena(true, 0.0, -6.0, 10.0)
	var c: R.Player = m.ball.owner
	var oltre := {"n": 0}
	var cambi: Dictionary = {}
	var prima: Dictionary = {}
	_avanza(m, 4.0, func(mm: SimMatchScript) -> void:
		for q: R.Player in mm.team(0):
			if q == c or q.pos == "P":
				continue
			# (il taglio anticipato della CPU di attacco.gd va oltre apposta: qualche fuorigioco)
			if not mm._gambling(q) and q.ty > mm.offLine[0] - Cervello.CV_OFF_GAP + 0.3 and q.ty > mm.ball.y + 0.3:
				oltre.n += 1
			var k: int = q.i
			if prima.has(k) and C.hyp(q.cvX - float(prima[k][0]), q.cvY - float(prima[k][1])) > 4.0:
				cambi[k] = int(cambi.get(k, 0)) + 1
			prima[k] = [q.cvX, q.cvY])
	eq(int(oltre.n), 0, "col pallone del portatore nessuna meta oltre la linea del fuorigioco")
	var peggio := 0
	for k: int in cambi:
		peggio = maxi(peggio, int(cambi[k]))
	check(peggio <= 4, "niente cambi di meta continui: al massimo 4 salti oltre 4 m in 4 s (%d)" % peggio)
	return done()


func test_pesi_con_nome() -> bool:
	# i pesi del punteggio sono le costanti W_* (regolate da tools/allena_cervello.gd) e si possono passare al Match
	for k: String in Cervello.PESI:
		check(float(Cervello.PESI[k]) >= 0.0, "peso %s non negativo" % k)
	var m := H.newMatch(1, 60.0, [false, false], H.mkTeam("A", 60, 8), H.mkTeam("B", 60, 18), "", {"cervello": [true, false], "cervelloPesi": {"run": 2.0}})
	check(m.cervelloOn[0] and not m.cervelloOn[1], "cervello per squadra")
	near(float(m.cvW.run), 2.0, 1e-9, "peso passato al Match")
	near(float(m.cvW.ctrl), Cervello.W_CTRL, 1e-9, "gli altri restano le costanti")
	return done()
