# Allenamento guidato (scripts/partita/allenamento.gd, porting di src/tutorial.js): gli stessi casi di
# test/unit/tutorial.test.mjs e le due prove della lezione Dribbling di test/unit/dribble-beat.test.mjs
# (il difensore saltato non si attacca al portatore, il tasto della prova nuova funziona subito).
extends "test_base.gd"

const Allenamento := preload("res://scripts/partita/allenamento.gd")
const REPS := Allenamento.REPS
const FocoAllenamento := preload("res://scripts/partita/foco_allenamento.gd")


## interfaccia finta che registra quello che l'allenamento mostra
class Registro:
	extends RefCounted
	var texts: Array = []      # [titolo, testo, prova, prove, bene, male]
	var cards: Array = []      # titolo della lezione, o null alla fine

	func text(titolo: String, testo: String, prova: int, prove: int, bene: bool, male := false) -> void:
		texts.append([titolo, testo, prova, prove, bene, male])

	func card(lezione: Variant, _i: int, _n: int) -> void:
		cards.append(lezione.title if lezione != null else null)


func nuova_partita(seed_value: int = 5, a: float = 60.0, b: float = 40.0, sa: int = 1, sb: int = 2) -> SimMatchScript:
	return H.newMatch(seed_value, Allenamento.HALF_LEN, [true, false], H.mkTeam("A", a, sa), H.mkTeam("B", b, sb))


# un fotogramma come in gioco.gd: blocca, muove, controlla gli eventi, poi li consuma
func fotogramma(m: SimMatchScript, t: Allenamento, dt: float = DT) -> void:
	t.before()
	m.step(dt)
	t.after(dt)
	m.events.clear()


func a_lezione(t: Allenamento, titolo: String) -> void:
	while t.lesson().title != titolo:
		t.next_lesson()


# comandi "da telefono" che superano ogni lezione (DRIVE del test JS)
func comanda(m: SimMatchScript, t: Allenamento) -> void:
	var c: R.Player = m.ctrl[0]
	var b := m.ball
	match t.lesson().title:
		"Passaggio rasoterra", "Passaggio a effetto": # linea dalla palla al compagno: dritta o curva
			var q: R.Player = m.players[9]
			if c != null and b.owner == c:
				var curva := 6.0 if t.lesson().id == "passaggio_alto" else 0.0
				m.userKick(0, {"type": "auto", "tx": q.x, "ty": q.y, "curve": curva, "tratto": true})
		"Tiro rasoterra", "Tiro a giro":
			if c != null and b.owner == c:
				var giro: bool = t.lesson().id == "tiro_giro"
				# curva come la guida (un quarto della lunghezza): 4 m fissi erano una linea dritta da 28 m
				var curva := 0.25 * Vector2(2.0 - b.x, 50.0 - b.y).length() if giro else 0.0
				m.userKick(0, {"type": "shot", "tx": 2.0, "ty": 50.0, "th": 1.2 if giro else 0.5, "curve": curva, "tratto": true})
		"Recupera palla": # linea dal proprio giocatore fino al portatore avversario
			if c != null and b.owner != null and b.owner.team == 1 and m.runOf(c) == null:
				m.userRun(0, c, [{"x": (c.x + b.x) / 2.0, "y": (c.y + b.y) / 2.0}, {"x": b.x, "y": b.y}])
		"Dribbling":
			if m.duelFor(0):
				m.userDribble(0)
			elif c != null:
				m.userMove(0, c.x, c.y + 4.0, true)
		"Scatto": # avversario alle spalle: la fuga si apre da sola, poi il tasto
			if m.fleeFor(0):
				m.userSprint(0)
		"Portiere":
			if m.diveWin(0):
				var s := b.shot
				var g := m.gk(0)
				m.userDive(0, s.cx - g.x, s.ch)


func test_ogni_meccanica_ha_una_scheda_e_tre_prove_superate() -> bool:
	# Arrange
	var m := nuova_partita()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	var passed := {}
	# Act
	var guard := 0
	while guard < 60 * 60 * 8 and not t.finished:
		guard += 1
		if t.card:
			t.go()
			continue
		var L := t.lesson()
		var k_prima := t.k
		if t.done <= 0.0:
			comanda(m, t)
		fotogramma(m, t)
		if t.done > 1.25 and k_prima == t.k:
			passed[L.title] = int(passed.get(L.title, 0)) + 1
	# Assert
	check(t.finished, "allenamento concluso; lezioni superate: %s" % passed)
	var titoli: Array = []
	for l: Dictionary in t.lessons:
		titoli.append(l.title)
	eq(r.cards.slice(0, r.cards.size() - 1), titoli, "una scheda per lezione, in ordine")
	eq(r.cards[-1], null, "scheda finale di chiusura")
	var bravo := 0
	for x: Array in r.texts:
		if x[1] == Allenamento.BRAVO:
			bravo += 1
	eq(bravo, t.lessons.size() * REPS, "tre riuscite per lezione")
	eq(t.lessons.size(), 8, "otto lezioni (passaggi e tiri dritti e curvi; il motore sa fare dribbling e scatto)")
	note("lezioni superate (fotogrammi di Bravo!): %s · %d fotogrammi" % [passed, guard])
	H.disposeAll()
	return done()


func test_le_tre_prove_partono_da_situazioni_diverse() -> bool:
	for L: Dictionary in Allenamento.LESSONS:
		var pos: Array = []
		for k in REPS:
			var m := _partita_del_gioco() if L.id == "testa" else nuova_partita()
			var t := Allenamento.new(m, Registro.new())
			a_lezione(t, L.title)
			t.go()
			t.k = k
			t.reset()
			var who: R.Player = m.ball.owner if m.ball.owner != null else t.st.get("mate") # colpo di testa: cross già partito
			pos.append("%.0f,%.0f" % [who.x, who.y])
		var unici := {}
		for p: String in pos:
			unici[p] = true
		eq(unici.size(), pos.size(), "%s: %s" % [L.title, " | ".join(pos)])
	H.disposeAll()
	return done()


func test_se_la_prova_non_riesce_entro_il_tempo_si_rimette_a_posto() -> bool:
	var m := nuova_partita()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	t.go()
	for i in 18 * 60: # nessun comando
		fotogramma(m, t)
	eq(t.li, 0, "stessa lezione")
	eq(t.k, 0, "stessa prova")
	check(r.texts.size() >= 2, "la prova è stata riproposta")
	check(m.ball.owner == m.players[7], "pallone di nuovo al portatore della prova")
	H.disposeAll()
	return done()


func test_passaggi_e_tiri_hanno_la_linea_guida_dritta_o_curva() -> bool:
	var m := nuova_partita()
	var t := Allenamento.new(m, Registro.new())
	for titolo: String in ["Passaggio rasoterra", "Passaggio a effetto", "Tiro rasoterra", "Tiro a giro"]:
		a_lezione(t, titolo)
		check(t.guida().is_empty(), "%s: scheda aperta, niente guida" % titolo)
		t.go()
		var g: Array = t.guida()
		check(g.size() > 2, "%s: linea guida" % titolo)
		if g.size() < 3:
			continue
		var a: Vector3 = g[0]
		var b: Vector3 = g[-1]
		var meta: Vector3 = g[g.size() / 2]
		var corda := Vector2(b.x - a.x, b.y - a.y)
		var pancia: float = absf(corda.normalized().cross(Vector2(meta.x - a.x, meta.y - a.y)))
		var curva: bool = t.lesson().guida == "curva"
		check(SimMatchScript.curveIsCurved(corda.length(), pancia) == curva, "%s: guida %s (pancia %.1f m su %.1f m)" % [titolo, "curva" if curva else "dritta", pancia, corda.length()])
	a_lezione(t, "Recupera palla")
	t.go()
	check(t.guida().is_empty(), "le altre lezioni non hanno la guida")
	H.disposeAll()
	return done()


func test_passaggio_a_effetto_il_rasoterra_non_basta() -> bool:
	var m := nuova_partita()
	var t := Allenamento.new(m, Registro.new())
	a_lezione(t, "Passaggio a effetto")
	t.go()
	var q: R.Player = m.players[9]
	m.userKick(0, {"type": "auto", "tx": q.x, "ty": q.y, "curve": 0.0, "tratto": true})
	var bravo := false
	for i in 240:
		fotogramma(m, t)
		if t.done > 0.0:
			bravo = true
			break
	check(not bravo, "passaggio dritto (rasoterra) nella lezione del passaggio a effetto: non vale")
	H.disposeAll()
	return done()


func test_ogni_prova_riparte_senza_linee_rimaste() -> bool:
	var m := nuova_partita()
	var t := Allenamento.new(m, Registro.new())
	a_lezione(t, "Recupera palla")
	m.userRun(0, m.players[7], [{"x": 10.0, "y": 10.0}])
	m.userRun(0, m.players[4], [{"x": -10.0, "y": 0.0}])
	t.go()
	eq(m.runs[0].size(), 0, "nessuna linea all'inizio della prova")
	var me: R.Player = m.ctrl[0]
	var x0 := me.x
	var y0 := me.y
	for i in 60:
		fotogramma(m, t)
	check(C.hyp(me.x - x0, me.y - y0) < 0.5, "il giocatore non parte da solo (%.2f m)" % C.hyp(me.x - x0, me.y - y0))
	H.disposeAll()
	return done()


# ---------------------------------------------------------------- lezione Dribbling, come sul telefono
func _nuovo_dribbling(seed_value: int) -> Allenamento:
	var m := H.newMatch(seed_value, Allenamento.HALF_LEN, [true, false], H.mkTeam("A", 55, seed_value), H.mkTeam("B", 40, seed_value + 1))
	var t := Allenamento.new(m, Registro.new())
	a_lezione(t, "Dribbling")
	t.go()
	return t


# un fotogramma vero (1/60 s) col rallenty del duello come gioco.gd (velocità del tempo verso 0,08)
func _fotogramma_rallenty(t: Allenamento, g: Dictionary) -> void:
	var m: SimMatchScript = t.m
	var target := 0.08 if m.duelFor(0) else 1.0
	g.ts += (target - g.ts) * minf(1.0, DT * 14.0)
	fotogramma(m, t, DT * g.ts)


func test_dribbling_dopo_un_tentativo_fallito_il_tasto_funziona_subito() -> bool:
	# Arrange: come dopo un dribbling fallito, attese ancora in corso quando la prova riparte
	var t := _nuovo_dribbling(3)
	var m: SimMatchScript = t.m
	var c0: R.Player = t.st.c
	c0.dribCd = 1.2
	m.duelCd[0] = 1.0
	m.duelCdP[0] = c0
	t.reset()
	# Act: il duello si apre al primo passo (difensore a 7 m)
	_fotogramma_rallenty(t, {"ts": 1.0})
	# Assert
	eq(m.duelFor(0), true, "duello aperto subito")
	eq(m.userDribble(0), true, "il tasto Dribbling funziona")
	H.disposeAll()
	return done()


func test_dribbling_si_supera_e_il_difensore_saltato_non_si_attacca() -> bool:
	const SEEDS := 8
	var attempts := 0
	var sticky := 0
	var passed := 0
	for seed_i in range(1, SEEDS + 1):
		# Arrange
		var t := _nuovo_dribbling(seed_i * 31)
		var m: SimMatchScript = t.m
		var g := {"ts": 1.0}
		var L := t.lesson()
		var since := 0.0
		var tap_c: R.Player = null
		var tap_o: R.Player = null
		# Act: tocco del tasto 1 s vero dopo l'apertura del duello, finché le 3 prove non sono superate
		var f := 0
		while f < 60 * 120 and not t.finished and t.lesson() == L:
			f += 1
			if m.duelFor(0):
				since += DT
				if since >= 1.0 and tap_c == null and m.userDribble(0):
					attempts += 1
					tap_c = t.st.c
					tap_o = t.st.o
			else:
				since = 0.0
			_fotogramma_rallenty(t, g)
			# durante il "Bravo!" (giochetto in corso) il difensore saltato, ormai superato, non sta addosso al portatore
			if t.done > 0.0 and tap_c != null and tap_c.y > tap_o.y + 0.5 and dist(tap_c, tap_o) < 1.2:
				sticky += 1
			if t.done <= 0.0 and not m.duelFor(0):
				tap_c = null
				tap_o = null
		if t.finished or t.lesson() != L:
			passed += 1
	# Assert
	eq(passed, SEEDS, "lezione superata in tutte le partite")
	check(attempts <= SEEDS * REPS * 1.5, "tentativi %d per %d prove superate" % [attempts, SEEDS * REPS])
	eq(sticky, 0, "fotogrammi col difensore saltato attaccato al portatore")
	note("dribbling: %d tentativi per %d prove superate" % [attempts, SEEDS * REPS])
	H.disposeAll()
	return done()


# Luis 2026-12-04: "se si sbaglia fai ricominciare quel pezzo del tutorial" (prima andava avanti finché non riusciva
# o la palla usciva): il calcio sbagliato mostra perché ("Riprova", rosso) e poi la stessa prova riparte da capo
func test_calcio_sbagliato_riprova_e_rifa_la_stessa_prova() -> bool:
	var m := nuova_partita()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	a_lezione(t, "Passaggio a effetto")
	t.go()
	t.k = 1
	t.reset()
	var portatore: R.Player = m.ball.owner
	var x0 := portatore.x
	var y0 := portatore.y
	var q: R.Player = m.players[9]
	m.userKick(0, {"type": "auto", "tx": q.x, "ty": q.y, "curve": 0.0, "tratto": true}) # dritta: non vale
	fotogramma(m, t)
	check(t.errore > 0.0, "linea dritta nella lezione a effetto: errore subito")
	var ultimo: Array = r.texts[-1]
	eq(ultimo[1], Allenamento.SBAGLIO_CURVA, "spiega cosa è sbagliato")
	check(bool(ultimo[5]) and not bool(ultimo[4]), "riquadro rosso (male), non verde")
	for i in int(Allenamento.ERRORE_PAUSA * 60.0) + 60:
		fotogramma(m, t)
		if t.errore <= 0.0:
			break
	eq(t.k, 1, "stessa prova (non torna alla prima, non va avanti)")
	eq(t.errore, 0.0, "pausa finita")
	check(m.ball.owner == portatore and Vector2(portatore.x - x0, portatore.y - y0).length() < 0.5, "pallone di nuovo al portatore, al posto di partenza")
	H.disposeAll()
	return done()


func test_tiro_della_lezione_sbagliata_e_passaggio_al_posto_del_tiro() -> bool:
	var m := nuova_partita()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	a_lezione(t, "Tiro a giro")
	t.go()
	m.userKick(0, {"type": "shot", "tx": 2.0, "ty": 50.0, "th": 0.5, "curve": 0.0, "tratto": true})
	fotogramma(m, t)
	eq(r.texts[-1][1], Allenamento.SBAGLIO_TIRO_CURVO, "tiro dritto nella lezione del tiro a giro")
	check(t.done <= 0.0, "niente Bravo")
	var m2 := nuova_partita()
	var r2 := Registro.new()
	var t2 := Allenamento.new(m2, r2)
	a_lezione(t2, "Tiro rasoterra")
	t2.go()
	m2.userKick(0, {"type": "auto", "tx": m2.ball.x + 8.0, "ty": m2.ball.y - 6.0, "curve": 0.0, "tratto": true})
	fotogramma(m2, t2)
	eq(r2.texts[-1][1], Allenamento.SBAGLIO_NON_TIRO, "passaggio al posto del tiro")
	H.disposeAll()
	return done()


func test_passaggio_che_non_arriva_e_errore() -> bool:
	var m := nuova_partita()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	t.go() # Passaggio rasoterra
	var c: R.Player = m.ball.owner
	m.userKick(0, {"type": "auto", "tx": c.x - 40.0, "ty": c.y - 2.0, "curve": 0.0, "tratto": true}) # fuori dal campo
	var visto := false
	for i in int((Allenamento.DOPO_CALCIO + 1.0) * 60.0):
		fotogramma(m, t)
		check(t.done <= 0.0, "nessun Bravo")
		if t.errore > 0.0:
			visto = true
			break
	check(visto, "passaggio lontano dal compagno: errore entro %.0f s" % Allenamento.DOPO_CALCIO)
	if visto:
		check(r.texts[-1][1] in [Allenamento.SBAGLIO_NON_ARRIVA, Allenamento.SBAGLIO_FUORI], "perché: %s" % r.texts[-1][1])
	H.disposeAll()
	return done()


# Luis 2026-12-04, "per i passaggi alti ad effetto fai partire il giocatore con la palla più indietro": col motore
# del gioco (rifiniture) il tratto curvo fino a 20 m che gira libero resta rasoterra e la lezione non valeva; ora il
# compagno è sempre oltre CURVE_GROUND_M e la linea curva come la guida va alta e arriva, in tutte e tre le prove
func test_passaggio_a_effetto_riesce_col_motore_del_gioco_in_ogni_prova() -> bool:
	for kk in REPS:
		var m := H.newMatch(5, Allenamento.HALF_LEN, [true, false], H.mkTeam("A", 60.0, 1), H.mkTeam("B", 40.0, 2), "", {"rifiniture": true, "contatti": true})
		var r := Registro.new()
		var t := Allenamento.new(m, r)
		a_lezione(t, "Passaggio a effetto")
		t.go()
		t.k = kk
		t.reset()
		var c: R.Player = m.ball.owner
		var q: R.Player = m.players[9]
		var D := Vector2(q.x - c.x, q.y - c.y).length()
		check(D > SimMatchScript.CURVE_GROUND_M + 3.0, "prova %d: compagno a %.1f m, oltre %.0f m" % [kk + 1, D, SimMatchScript.CURVE_GROUND_M])
		var g: Array = t.guida()
		var meta: Vector3 = g[g.size() / 2]
		var corda := Vector2(q.x - m.ball.x, q.y - m.ball.y)
		var pancia: float = corda.normalized().cross(Vector2(meta.x - m.ball.x, meta.y - m.ball.y))
		m.userKick(0, {"type": "auto", "tx": q.x, "ty": q.y, "curve": pancia, "tratto": true, "human": true})
		var esito := ""
		for i in 8 * 60:
			fotogramma(m, t)
			if t.done > 0.0:
				esito = "bravo"
				break
			if t.errore > 0.0:
				esito = str(r.texts[-1][1])
				break
		eq(esito, "bravo", "prova %d: la linea curva della guida riesce" % (kk + 1))
		H.disposeAll()
	return done()


# Luis 2026-12-04, "anche in questi tutorial metterei il focus su quello che bisogna fare sfocando leggermente il
# resto": punti da tenere nitidi per ogni lezione, niente sfocatura su scheda, "Bravo!" e "Riprova"
func test_punti_della_sfocatura_per_ogni_lezione() -> bool:
	var m := nuova_partita()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	eq(t.punti_foco(), [], "scheda aperta: niente sfocatura")
	for i in t.lessons.size():
		t.go()
		var L: Dictionary = t.lesson()
		var pts: Array = t.punti_foco()
		check(pts.size() >= 4, "%s: almeno due giocatori o la porta (%d punti)" % [L.title, pts.size()])
		var c: R.Player = t.st.get("c")
		if c != null:
			check(pts.has(Vector3(c.x, c.y, 0.0)), "%s: il portatore è nitido" % L.title)
		if L.id in ["tiro", "tiro_giro"]:
			check(pts.has(Vector3(C.GW / 2.0, C.HL, C.GH)), "%s: la porta è nitida" % L.title)
		if L.id == "portiere":
			var g: R.Player = m.gk(0)
			check(pts.has(Vector3(g.x, g.y, 0.0)), "portiere nitido")
		t.done = 1.0
		eq(t.punti_foco(), [], "%s: col Bravo niente sfocatura" % L.title)
		t.done = 0.0
		t.errore = 1.0
		eq(t.punti_foco(), [], "%s: col Riprova niente sfocatura" % L.title)
		t.errore = 0.0
		t.next_lesson()
	H.disposeAll()
	return done()


func test_rettangolo_della_sfocatura() -> bool:
	var schermo := Rect2(0, 0, 390, 844)
	var r: Rect2 = FocoAllenamento.contorno(PackedVector2Array([Vector2(100, 300), Vector2(260, 500)]), schermo)
	check(r.has_point(Vector2(100, 300)) and r.has_point(Vector2(260, 500)), "contiene i punti")
	near(r.position.x, 100 - FocoAllenamento.MARGINE, 0.01, "margine")
	var piccolo: Rect2 = FocoAllenamento.contorno(PackedVector2Array([Vector2(200, 400)]), schermo)
	near(piccolo.size.x, FocoAllenamento.MIN_LATO, 0.01, "mai più piccolo di MIN_LATO")
	check(piccolo.get_center().distance_to(Vector2(200, 400)) < 0.01, "centrato sul punto")
	var bordo: Rect2 = FocoAllenamento.contorno(PackedVector2Array([Vector2(5, 5), Vector2(500, 900)]), schermo)
	check(schermo.encloses(bordo), "dentro lo schermo")
	return done()


# Colpo di testa (Luis 2026-12-08, "aggiungi nei tutorial iniziali il colpo di testa"): c'è solo col colpo di testa
# controllato del motore (opzione "testa", come nel gioco); cross dalla fascia, fermatempo, linea in porta = Bravo
func _partita_del_gioco(seed_value: int = 5) -> SimMatchScript:
	return H.newMatch(seed_value, Allenamento.HALF_LEN, [true, false], H.mkTeam("A", 60.0, 1), H.mkTeam("B", 40.0, 2), "",
		{"testa": true, "parata": true, "rifiniture": true, "attacco": true, "contatti": true})


func test_colpo_di_testa_solo_col_motore_del_gioco_e_tre_prove_superate() -> bool:
	var senza := Allenamento.new(nuova_partita(), Registro.new())
	check(senza.lessons.all(func(l: Dictionary) -> bool: return l.id != "testa"), "senza opzione testa niente lezione")
	var m := _partita_del_gioco()
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	eq(t.lessons.size(), 9, "nel gioco nove lezioni")
	a_lezione(t, "Colpo di testa")
	eq(t.lessons[4].id, "testa", "dopo i tiri")
	t.go()
	var fermi := 0
	var guide := 0
	var guard := 0
	while guard < 60 * 60 * 2 and t.lesson().id == "testa" and not t.finished:
		guard += 1
		if t.card:
			break
		if m.headFor(0) and t.done <= 0.0:
			fermi += 1
			if not t.guida().is_empty():
				guide += 1
			check(t.punti_foco().size() >= 4, "attaccante e porta nitidi")
			m.userHeader(0, {"goal": true, "tx": -1.5, "th": 1.0})
		fotogramma(m, t)
	var bravo := r.texts.filter(func(x: Array) -> bool: return x[0] == "Colpo di testa" and x[1] == Allenamento.BRAVO).size()
	eq(bravo, REPS, "tre colpi di testa riusciti")
	eq(r.texts.filter(func(x: Array) -> bool: return x[0] == "Colpo di testa" and x[5]).size(), 0, "nessun Riprova")
	check(fermi >= REPS, "il fermatempo si apre a ogni prova (%d)" % fermi)
	eq(guide, fermi, "linea guida dalla testa alla porta nel fermatempo")
	H.disposeAll()
	return done()


func test_colpo_di_testa_sponda_o_tempo_finito_e_riprova() -> bool:
	var m := _partita_del_gioco(7)
	var r := Registro.new()
	var t := Allenamento.new(m, r)
	a_lezione(t, "Colpo di testa")
	t.go()
	# prima prova: sponda verso il campo invece che in porta
	var guard := 0
	while guard < 600 and t.errore <= 0.0 and t.done <= 0.0:
		guard += 1
		if m.headFor(0):
			m.userHeader(0, {"tx": 10.0, "ty": 20.0})
		fotogramma(m, t)
	eq(r.texts[-1][1], Allenamento.SBAGLIO_TESTA_SPONDA, "sponda = Riprova")
	eq(t.k, 0, "stessa prova")
	# rifatta: fermatempo finito senza linea (lo decide il gioco: headExpire)
	guard = 0
	while guard < 600 and t.errore > 0.0:
		guard += 1
		fotogramma(m, t)
	guard = 0
	while guard < 600 and t.errore <= 0.0 and t.done <= 0.0:
		guard += 1
		if m.headFor(0):
			m.headExpire()
		fotogramma(m, t)
	eq(r.texts[-1][1], Allenamento.SBAGLIO_TESTA_TEMPO, "tempo finito = Riprova")
	eq(t.k, 0, "ancora la stessa prova")
	H.disposeAll()
	return done()
