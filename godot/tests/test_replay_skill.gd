# Giochetti del dribbling nel replay del gol (Luis 2026-12-04, "le skill si devono vedere nei replay"): il buffer
# tiene gli eventi 'dribble' / 'dribble_go' (con l'esito della regia e il numero del giochetto) e il pallone staccato
# del giochetto (ball.finto: tunnel, pallonetti); il replay li rimanda alla vista al loro tempo, con le posizioni
# registrate, parte prima se il giochetto è poco prima e lo fa vedere più piano.
extends "test_base.gd"

const Replay := preload("res://scripts/partita/replay.gd")
const ReplayBuffer := preload("res://scripts/partita/replay_buffer.gd")
const DribblingRegia := preload("res://scripts/partita/dribbling_regia.gd")
const TD := preload("test_dribbling.gd")


# vista finta: segna cosa le chiede il replay e com'è la partita in quel momento
class VistaFinta:
	extends Node
	var replay := false
	var m: Object = null
	var rp: Object = null          # il replay (tempo di gioco del replay: rp._t; m.time il buffer non lo cambia)
	var chiamate: Array = []      # [tipo, tempo di gioco del replay, p.x, p.y, e, es, r]
	var azzerata := 0
	var finti: Array = []         # [m.time, Vector3 finto o null] a ogni fotogramma del replay
	var x_prima := 0.0            # x del portatore e tempo della partita prima del replay (dopo la festa)
	var t_prima := 0.0

	func dribbling(e: Dictionary, es: Dictionary, r: float = -1.0) -> Dictionary:
		chiamate.append(["dribble", rp._t, e.p.x, e.p.y, e, es, r])
		return {}

	func dribbling_go(e: Dictionary) -> void:
		chiamate.append(["dribble_go", rp._t, e.p.x, e.p.y, e, {}, -1.0])

	func azzera_dribbling() -> void:
		azzerata += 1

	func update_view(_dg: float, _dr: float) -> void:
		var f: Variant = m.ball.finto
		finti.append([rp._t, null if f == null else Vector3(f.x, f.y, f.h)])

	func clear_path() -> void:
		pass


# azione dal tasto Dribbling (giochetto `id`, riuscito) fino a `dopo` s dopo lo scatto, registrata come in gioco.gd:
# eventi al replay e un campione a ogni passo. Ritorna {m, p, r (Replay), dribble {t, x, y, e, es, rr}, go {t},
# finti [[t, Vector3]]} o {} se il dribbling non riesce
static func azione(sd: int, id: String, dopo: float) -> Dictionary:
	var s := TD.setup(sd, 5.0)
	var m: SimMatchScript = s[0]
	var p: R.Player = s[1]
	var o: R.Player = s[2]
	m.rifiniture = true
	m.skillForza = id
	p.st.dri = 99
	o.st.dif = 20
	var r: Replay = Replay.new()
	for i in 20: # un po' di corsa prima, nel buffer
		m.step(DT)
		m.events.clear()
		r.registra(m)
	if not m.userDribble(0):
		r.free()
		m.dispose()
		return {}
	var out := {"m": m, "p": p, "r": r, "dribble": {}, "go": {}, "finti": []}
	var t_go := -1.0
	var passi := 0
	while passi < 600 and (t_go < 0.0 or m.time - t_go < dopo):
		m.step(DT)
		passi += 1
		for e: Dictionary in m.events:
			if e.type == "dribble":
				if not bool(e.ok):
					r.free()
					m.dispose()
					return {}
				var es := DribblingRegia.esito(e)
				var rr := 0.37 # il numero con cui la vista avrebbe scelto il giochetto (tk.r)
				r.evento(m, "dribble", e, es, rr)
				out.dribble = {"t": m.time, "x": p.x, "y": p.y, "e": e, "es": es, "rr": rr}
			elif e.type == "dribble_go":
				r.evento(m, "dribble_go", e)
				t_go = m.time
				out.go = {"t": m.time}
		m.events.clear()
		r.registra(m)
		var f: Variant = m.ball.finto
		if f != null:
			(out.finti as Array).append([m.time, Vector3(f.x, f.y, f.h)])
	return out


# replay "dopo il gol" (fine dell'azione) con la vista finta; ritorna la vista
static func rigioca(a: Dictionary) -> VistaFinta:
	var m: SimMatchScript = a.m
	var r: Replay = a.r
	var v := VistaFinta.new()
	v.m = m
	v.rp = r
	r.gol(m)
	for i in int(3.2 / DT): # la festa del gol (3,2 s): la partita va avanti e gioco.gd continua a chiamare registra
		m.step(DT)
		m.events.clear()
		r.registra(m)
	v.x_prima = (a.p as R.Player).x
	v.t_prima = m.time
	if not r.avvia(v, null):
		return v
	var giri := 0
	while r.attivo() and giri < 2000:
		r.fotogramma(m, v, 1.0 / 60.0)
		giri += 1
	return v


func _primo_ok(id: String, dopo: float) -> Dictionary:
	for sd in range(1, 30):
		var a := azione(sd, id, dopo)
		if not a.is_empty() and not (a.dribble as Dictionary).is_empty() and not (a.go as Dictionary).is_empty():
			return a
	return {}


func test_il_replay_rigioca_il_giochetto_con_le_posizioni_registrate() -> bool:
	# Arrange: finta di corpo riuscita, poi 1,2 s di corsa
	var a := _primo_ok("finta", 1.2)
	check(not a.is_empty(), "un dribbling riuscito")
	if a.is_empty():
		return done()
	var m: SimMatchScript = a.m
	var d: Dictionary = a.dribble
	# Act
	var v := rigioca(a)
	# Assert: stesso evento, stesso esito e stesso numero del giochetto, prima il giochetto poi lo scatto
	var tipi: Array = v.chiamate.map(func(c: Array) -> String: return c[0])
	eq(tipi, ["dribble", "dribble_go"], "giochetto e scatto rigiocati, una volta e in ordine")
	if tipi.size() == 2:
		var c: Array = v.chiamate[0]
		check(c[4] == d.e, "lo stesso evento del motore")
		check(c[5] == d.es, "lo stesso esito della regia")
		eq(c[6], d.rr, "lo stesso numero: la vista sceglie lo stesso giochetto")
		near(float(c[1]), float(d.t), ReplayBuffer.PASSO + 1e-4, "al tempo del giochetto")
		near(float(c[2]), float(d.x), 0.35, "portatore dove stava al giochetto (x)")
		near(float(c[3]), float(d.y), 0.35, "... (y)")
		near(float(v.chiamate[1][1]), float(a.go.t), ReplayBuffer.PASSO + 1e-4, "scatto al suo tempo")
	check(v.azzerata >= 2, "coreografie azzerate all'inizio e alla fine del replay (%d)" % v.azzerata)
	eq((a.p as R.Player).x, v.x_prima, "finito il replay la partita è com'era")
	eq(m.time, v.t_prima, "... anche il tempo")
	m.dispose()
	(a.r as Replay).free()
	v.free()
	return done()


func test_il_replay_parte_prima_per_far_vedere_il_giochetto_da_capo() -> bool:
	# Arrange: dopo lo scatto 3 s di corsa: il giochetto starebbe prima dei PRIMA s del replay, e senza fermare la
	# registrazione durante la festa del gol (3,2 s) sarebbe già uscito dal buffer
	var a := _primo_ok("finta", 3.0)
	check(not a.is_empty(), "un dribbling riuscito")
	if a.is_empty():
		return done()
	var m: SimMatchScript = a.m
	var r: Replay = a.r
	var t_drib: float = a.dribble.t
	check(m.time - t_drib > Replay.PRIMA, "giochetto prima della finestra di sempre (%.2f s)" % (m.time - t_drib))
	# Act
	var v := rigioca(a)
	# Assert
	check(r._t0 <= t_drib - Replay.SKILL_ANTICIPO + 1e-3 or r._t0 <= r.buffer.intervallo().x + 1e-3,
		"il replay parte prima del giochetto (t0 %.2f, giochetto %.2f)" % [r._t0, t_drib])
	check(v.chiamate.size() >= 1 and v.chiamate[0][0] == "dribble", "il giochetto si rivede da capo (anche dopo la festa)")
	eq(Replay.velocita(t_drib + 0.05, NAN, r._finestre), Replay.SKILL_LENTO, "durante il giochetto più piano")
	m.dispose()
	r.free()
	v.free()
	return done()


func test_tunnel_il_pallone_staccato_si_rivede() -> bool:
	# Arrange: tunnel (pallone che passa tra le gambe e il portatore lo va a riprendere)
	var a := _primo_ok("tunnel", 1.5)
	check(not a.is_empty(), "un tunnel riuscito")
	if a.is_empty():
		return done()
	var m: SimMatchScript = a.m
	var finti: Array = a.finti
	check(finti.size() > 5, "nel gioco il pallone staccato c'è (%d passi)" % finti.size())
	# Act
	var v := rigioca(a)
	# Assert: nei fotogrammi del replay dentro il tempo del pallone staccato c'è anche lui, dove stava
	var visti := 0
	var lontano := 0.0
	for fr: Array in v.finti:
		if fr[1] == null:
			continue
		visti += 1
		var t: float = fr[0]
		var best: Variant = null
		var bd := INF
		for q: Array in finti:
			var dd := absf(float(q[0]) - t)
			if dd < bd:
				bd = dd
				best = q[1]
		if best != null:
			lontano = maxf(lontano, Vector2(best.x - fr[1].x, best.y - fr[1].y).length())
	check(visti > 5, "nel replay il pallone staccato si vede (%d fotogrammi)" % visti)
	check(lontano < 0.6, "dove stava nel gioco (scarto massimo %.2f m)" % lontano)
	check(m.ball.finto == null, "finito il replay il pallone staccato vero è rimesso (nessuno)")
	m.dispose()
	(a.r as Replay).free()
	v.free()
	return done()


func test_eventi_del_buffer_tolti_quando_escono_e_al_tempo_indietro() -> bool:
	var m := H.scene(3)
	var buf := ReplayBuffer.new()
	buf.segna_evento(m.time, {"tipo": "dribble"})
	for i in 60 * 8: # più di DURATA s: l'evento esce dal buffer
		m.step(DT)
		m.events.clear()
		buf.registra(m)
	eq(buf.eventi_tra(-INF, INF).size(), 0, "evento più vecchio del buffer: tolto")
	buf.segna_evento(m.time, {"tipo": "dribble_go"})
	eq(buf.eventi_tra(m.time - 0.1, m.time).size(), 1, "evento nuovo trovato")
	eq(buf.eventi_tra(m.time, m.time + 1.0).size(), 0, "t0 escluso")
	buf.segna_evento(m.time - 5.0, {"tipo": "dribble"})
	eq(buf.eventi_tra(-INF, INF).size(), 1, "tempo tornato indietro: si riparte da capo")
	buf.svuota()
	eq(buf.eventi_tra(-INF, INF).size(), 0, "svuota toglie anche gli eventi")
	m.dispose()
	return done()


func test_finestre_e_inizio_dei_giochetti() -> bool:
	var p := Object.new()
	var ev := [
		{"tipo": "dribble", "t": 10.0, "e": {"ok": true, "p": p, "show": 0.5}, "es": {"dur": 0.75}},
		{"tipo": "dribble_go", "t": 10.5, "e": {"p": p}, "es": {}},
		{"tipo": "dribble", "t": 11.0, "e": {"ok": false, "p": p}, "es": {}},
	]
	var f := Replay.finestre_skill(ev)
	eq(f.size(), 1, "solo il dribbling riuscito")
	if f.size() == 1:
		near((f[0] as Vector2).x, 10.0, 1e-6, "dal giochetto")
		near((f[0] as Vector2).y, 10.5 + Replay.SKILL_DOPO, 1e-6, "a SKILL_DOPO dopo lo scatto")
	near(Replay.inizio_con_skill(11.8, 14.0, 8.0, ev), 10.0 - Replay.SKILL_ANTICIPO, 1e-6, "parte prima del giochetto")
	near(Replay.inizio_con_skill(11.8, 16.0, 8.0, ev), 11.8, 1e-6, "giochetto troppo prima del gol: niente")
	near(Replay.inizio_con_skill(11.8, 14.0, 9.9, ev), 9.9, 1e-6, "non prima del buffer")
	near(Replay.inizio_con_skill(9.0, 14.0, 8.0, ev), 9.0, 1e-6, "giochetto già dentro: niente")
	check(Replay.durata_vera(9.6, 12.0, NAN, f) > Replay.durata_vera(9.6, 12.0, NAN), "il giochetto allunga il replay")
	p.free()
	return done()
