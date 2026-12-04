# Misura del "senso" dei movimenti senza palla (non è un test: il runner lo ignora). Gioca partite vere a livello di
# motore con le opzioni del gioco e conta, ogni CAMPIONE_S secondi di gioco col pallone in possesso, cosa fanno i
# compagni del portatore: chi gli corre incontro quando è libero, chi gli sta addosso, coppie troppo vicine, compagni
# sulla stessa linea di passaggio, linee di passaggio libere, profondità, ampiezza, tagli (lato cieco o addosso al
# difensore), spazio alla ricezione, occasioni, xG, fuorigioco. Squadra 0 = la persona simulata (tools/dito_motore.gd,
# come tools/controllo_gameplay.gd), squadra 1 = CPU; con --modo=cpu tutte e due CPU (più veloce).
#   $G --headless --path godot -s res://tools/misura_cervello.gd -- --partite=10 [--cervello=1] [--seme=1]
#   opzioni: --tempo=60 (secondi di un tempo) · --modo=dito|cpu · --forza=60 --mia=60 · --pesi=FILE.json (pesi del
#            cervello, per tools/allena_cervello.gd) · --zone=1 (caselle di movimento, sim/zone.gd) · --json=FILE (scrive i totali) · --righe (una riga per partita)
# Formazioni e stili cambiano col seme (stessi semi = stesse squadre con e senza cervello).
extends SceneTree

const H := preload("res://tests/harness.gd")
const C := preload("res://sim/core.gd")
const R := preload("res://sim/records.gd")
const SimMatchScript := preload("res://sim/match.gd")
const Stili := preload("res://sim/stili.gd")
const Dito := preload("res://tools/dito_motore.gd")
const Regia := preload("res://scripts/partita/dribbling_regia.gd")

const FRAME := 1.0 / 60.0
const TEMPO_K := 14.0
const CAMPIONE_S := 0.2       # ogni quanto si guarda la squadra col pallone (s di gioco)
const PRESSATO_R := 4.0       # avversario più vicino di così = portatore pressato (m)
const VICINO_D := 15.0        # compagni entro tanto dal portatore libero: base della percentuale "incontro" (m)
const INCONTRO_D := 12.0      # ... gli corre incontro: entro tanto ...
const INCONTRO_V := 2.0       # ... e con la velocità verso di lui oltre tanto (m/s)
const ADDOSSO_D := 8.0        # compagno più vicino di così al portatore libero = gli sta addosso (m)
const COPPIA_D := 6.0         # due compagni più vicini di così = stesso spazio (m)
const STESSA_LINEA := 1.8     # compagno entro tanto dalla linea di passaggio di un altro, in mezzo = la copre (m)
const LINEA_MIN := 5.0        # linee di passaggio contate da tanto ...
const LINEA_MAX := 40.0       # ... a tanto (m)
const TAGLIO_V := 4.0         # corsa senza palla oltre tanto (m/s) ...
const TAGLIO_AVANTI := 2.5    # ... con almeno tanto in avanti (m/s) = taglio
const TAGLIO_DIF_R := 7.0     # difensore entro tanto dal taglio: si guarda da che parte gli passa (m)
const TAGLIO_ADDOSSO := 1.6   # la corsa (fino alla sua meta, al massimo TAGLIO_GUARDA m) passa entro tanto dal difensore (m)
const TAGLIO_GUARDA := 8.0
const PROF_GAP := 3.0         # compagno entro tanto dalla linea del fuorigioco (in gioco) = offre profondità (m)
const LARGO_X := 18.0         # oltre tanto di lato = ampiezza (m)
const LIBERO_R := 3.0         # ricezione con l'avversario più lontano di tanto = libera (m)

var tot := {}
var righe := false


func _init() -> void:
	var opz := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			opz[kv[0]] = kv[1] if kv.size() > 1 else "1"
	righe = opz.has("righe")
	if opz.has("somma"): # somma dei totali scritti da più processi con --json
		for f: String in String(opz.somma).split(","):
			var d0: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
			if d0 is Dictionary:
				for k: String in d0:
					_add(k, float(d0[k]))
			else:
				push_error("misura_cervello: file non leggibile %s" % f)
		stampa(tot, opz)
		quit(0)
		return
	var pesi := {}
	if opz.has("pesi"):
		var testo := FileAccess.get_file_as_string(String(opz.pesi))
		var d: Variant = JSON.parse_string(testo)
		if d is Dictionary:
			pesi = d
		else:
			push_error("misura_cervello: pesi non leggibili in %s" % opz.pesi)
			quit(2)
			return
	var partite := int(opz.get("partite", "10"))
	var seme0 := int(opz.get("seme", "1"))
	for k in partite:
		_partita(seme0 + k, opz, pesi)
	if opz.has("json"):
		var f := FileAccess.open(String(opz.json), FileAccess.WRITE)
		if f == null:
			push_error("misura_cervello: non riesco a scrivere %s" % opz.json)
		else:
			f.store_string(JSON.stringify(tot))
			f.close()
	if not opz.has("zitto"):
		stampa(tot, opz)
	H.disposeAll()
	quit(0)


func _add(k: String, v: float = 1.0) -> void:
	tot[k] = float(tot.get(k, 0.0)) + v


static func _v(d: Dictionary, k: String) -> float:
	return float(d.get(k, 0.0))


func _squadre(sd: int, opz: Dictionary) -> Array:
	var forme := ["4-4-2", "4-3-3", "3-5-2", "4-2-3-1"]
	var ta := H.mkTeam("A", float(opz.get("mia", "60")), sd * 7 + 1, forme[sd % 4])
	var tb := H.mkTeam("B", float(opz.get("forza", "60")), sd * 13 + 5, forme[(sd / 4 + 1) % 4])
	ta["stileAtt"] = Stili.ATTACCO[(sd * 3) % Stili.ATTACCO.size()]
	var st := Stili.perSquadra(sd, "Atletico" if sd % 3 == 0 else ("Real" if sd % 3 == 1 else "Fortitudo"), float(opz.get("forza", "60")), String(tb.formation))
	tb["stileAtt"] = st.get("att", "equilibrato")
	tb["stileDif"] = st.get("dif", "equilibrata")
	return [ta, tb]


func _partita(sd: int, opz: Dictionary, pesi: Dictionary) -> void:
	var sq := _squadre(sd, opz)
	var cpu: bool = String(opz.get("modo", "dito")) == "cpu"
	var extra := {"portaAuto": true, "testa": true, "rifiniture": true, "falli": true, "contatti": true, "attacco": true,
		"retropassaggio": true, "cervello": opz.get("cervello", "0") == "1", "zone": opz.get("zone", "0") == "1"}
	if not pesi.is_empty():
		extra["cervelloPesi"] = pesi
	var meteo: String = ["sereno", "sereno", "nuvoloso", "pioggia", "neve"][sd % 5]
	var m := H.newMatch(sd, float(opz.get("tempo", "60")), [false, false] if cpu else [true, false], sq[0], sq[1], meteo, extra)
	var dito: Dito = null if cpu else Dito.new(sd * 31 + 7)
	var st := {"ts": 1.0, "testa_reale": -1.0, "campione": 0.0, "pass": null, "tiri": [0, 0], "poss": -1, "area": false,
		"off_prima": [0, 0]}
	var regia := Regia.new()
	var frames := 0
	var cap := 60 * 60 * 30
	var g0 := tot.duplicate()
	while m.phase != "full" and frames < cap:
		frames += 1
		if dito != null:
			dito.passo(m, FRAME, FRAME * float(st.ts))
			_tempo(m, dito, regia, st)
		var sdt: float = FRAME * float(st.ts)
		if sdt > 0.0:
			var t0 := Time.get_ticks_usec()
			m.step(sdt)
			_add("us_motore", Time.get_ticks_usec() - t0)
			_add("passi_motore")
		if dito != null:
			regia.passo(m, 0, sdt, st.ts)
			for e: Dictionary in m.events:
				regia.evento(e, 0)
		if m.phase == "half":
			m.startSecondHalf()
		for e: Dictionary in m.events:
			_evento(m, e, st)
		_tiri(m, st)
		st.campione = float(st.campione) + sdt
		if float(st.campione) >= CAMPIONE_S:
			st.campione = float(st.campione) - CAMPIONE_S
			_campione(m, st)
		m.events.clear()
	if frames >= cap:
		_add("bug_partita_non_finita")
	_add("partite")
	_add("gioco_s", m.time)
	var gf: int = m.score[0]
	var gs: int = m.score[1]
	_add("gol_u", gf)
	_add("gol_c", gs)
	_add("vinte" if gf > gs else ("pari" if gf == gs else "perse"))
	for t in 2:
		_add("tiri" + _suf(t), m.stats.shots[t])
		_add("inporta" + _suf(t), m.stats.onT[t])
	if righe:
		print("seme %d  %d-%d  tiri %d-%d  xG %.2f-%.2f  incontro %s" % [sd, gf, gs, m.stats.shots[0], m.stats.shots[1],
			_v(tot, "xg_u") - _v(g0, "xg_u"), _v(tot, "xg_c") - _v(g0, "xg_c"),
			_pct(_v(tot, "incontro_u") - _v(g0, "incontro_u"), _v(tot, "vicini_u") - _v(g0, "vicini_u"))])


static func _suf(t: int) -> String:
	return "_u" if t == 0 else "_c"


## velocità del tempo come gioco.gd (rallenty, fermatempo del colpo di testa, regia del dribbling)
func _tempo(m, dito, regia, st: Dictionary) -> void:
	var hw = m.headWin
	if hw != null and hw.team == 0 and not hw.lost:
		if hw.aimed:
			st.testa_reale = -1.0
			st.ts = 1.0
			return
		st.testa_reale = 0.0 if st.testa_reale < 0.0 else st.testa_reale + FRAME
		if st.testa_reale < Dito.TESTA_FERMO_S or dito.draw_mode == "head":
			st.ts = 0.0
			return
		m.headExpire()
		st.testa_reale = -1.0
		st.ts = 1.0
		return
	st.testa_reale = -1.0
	var target: float = dito.velocita_voluta(m)
	var rv: float = regia.velocita()
	if rv >= 0.0 and dito.draw_mode == "" and not (m.diveWin(0) and not m.autoGk[0]):
		target = rv
	st.ts += (target - st.ts) * minf(1.0, FRAME * regia.k_tempo(TEMPO_K))


# ------------------------------------------------------------ eventi: passaggi, ricezioni, fuorigioco
func _evento(m, e: Dictionary, st: Dictionary) -> void:
	var t := String(e.type)
	if t == "kick":
		var p: R.Player = e.get("p")
		var kind := String(e.get("kind", ""))
		if p == null or kind == "shot" or e.get("clear", false):
			st.pass = null
			return
		st.pass = {"p": p, "team": p.team, "x": p.x, "y": p.y}
		_add("pass" + _suf(p.team))
	elif t == "control":
		var q: R.Player = e.get("p")
		var ps: Variant = st.pass
		st.pass = null
		if ps == null or q == null or q == ps.p:
			return
		var tm: int = int(ps.team)
		if q.team != tm:
			_add("pass_persi" + _suf(tm))
			return
		var dir: float = 1.0 if tm == 0 else -1.0
		var sp: float = _spazio(m, q)
		_add("ric" + _suf(tm))
		_add("ric_spazio" + _suf(tm), minf(sp, 15.0))
		if sp > LIBERO_R:
			_add("ric_libere" + _suf(tm))
		_add("ric_avanti" + _suf(tm), clampf((q.y - float(ps.y)) * dir, -20.0, 40.0))
	elif t == "offside":
		var o: R.Player = e.get("p")
		if o != null:
			_add("fuorigioco" + _suf(o.team))


## distanza dall'avversario di movimento più vicino
static func _spazio(m, q: R.Player) -> float:
	var d := 99.0
	for o: R.Player in m.players:
		if o.team != q.team and not o.off:
			d = minf(d, C.hyp(o.x - q.x, o.y - q.y))
	return d


## tiri: xG approssimato dal punto del tiro (distanza, angolo di porta visto dal tiratore, pressione)
func _tiri(m, st: Dictionary) -> void:
	var b: R.Ball = m.ball
	for t in 2:
		var n: int = m.stats.shots[t]
		if n > int(st.tiri[t]):
			st.tiri[t] = n
			var dir: float = 1.0 if t == 0 else -1.0
			var p: R.Player = b.kick.kicker if b.kick != null else b.last
			_add("xg" + _suf(t), xg(b.x, b.y, dir, _spazio(m, p) if p != null else 9.0))


static func xg(x: float, y: float, dir: float, press: float) -> float:
	var gy: float = dir * C.HL
	var dy: float = absf(gy - y)
	var d: float = C.hyp(x, dy)
	var ang: float = absf(atan2(x - C.GW / 2.0, dy) - atan2(x + C.GW / 2.0, dy))
	var lo: float = -1.3 + 1.6 * ang - 0.085 * d - (0.6 if press < 1.5 else 0.0)
	return 1.0 / (1.0 + exp(-lo))


# ------------------------------------------------------------ campione: compagni del portatore
func _campione(m, st: Dictionary) -> void:
	var b: R.Ball = m.ball
	var c: R.Player = b.owner
	if m.phase != "play" or c == null or c.pos == "P":
		return
	var tm: int = c.team
	var s := _suf(tm)
	var dir: float = 1.0 if tm == 0 else -1.0
	if int(st.poss) != tm:
		st.poss = tm
		st.area = false
	_add("camp" + s)
	var libero: bool = _spazio(m, c) >= PRESSATO_R
	var mates: Array = []
	for q: R.Player in m.players:
		if q.team == tm and q != c and not q.off and q.pos != "P" and q.state == "play":
			mates.append(q)
	# occasioni: il possesso arriva in area avversaria
	if not bool(st.area) and absf(c.x) < C.BOX_W / 2.0 and c.y * dir > C.HL - C.BOX_D:
		st.area = true
		_add("occasioni" + s)
	var off_line: float = maxf(maxf(m.offLine[tm], b.y * dir), 0.0)
	var linee := 0
	var linee_av := 0
	var prof := 0
	var dx := false
	var sx := false
	for q: R.Player in mates:
		var d: float = C.hyp(q.x - c.x, q.y - c.y)
		if libero:
			_add("mate_libero" + s)
			if d < ADDOSSO_D:
				_add("addosso" + s)
			# davanti o di fianco al portatore (chi sale da dietro non gli "corre incontro")
			if d < VICINO_D and (q.y - c.y) * dir > -2.0:
				_add("vicini" + s)
				var ux: float = (c.x - q.x) / maxf(d, 0.1)
				var uy: float = (c.y - q.y) / maxf(d, 0.1)
				var vr: float = q.vx * ux + q.vy * uy                      # sua velocità verso il portatore
				var vrel: float = (q.vx - c.vx) * ux + (q.vy - c.vy) * uy  # quanto si accorcia davvero la distanza
				if d < INCONTRO_D and vr > INCONTRO_V and vrel > 1.0:
					_add("incontro" + s)
		if d >= LINEA_MIN and d <= LINEA_MAX and m.lane(c.x, c.y, q.x, q.y, tm, 16.0) > 0.0:
			linee += 1
			if (q.y - c.y) * dir > 3.0:
				linee_av += 1
		var qy: float = q.y * dir
		if qy > off_line + 0.2 and qy > 0.0:
			_add("in_fuorigioco" + s)
		elif qy > off_line - PROF_GAP and qy > 0.0:
			prof += 1
		if q.x > LARGO_X:
			dx = true
		elif q.x < -LARGO_X:
			sx = true
		_taglio(m, q, tm, dir, s)
	_add("linee" + s, linee)
	_add("linee_avanti" + s, linee_av)
	if linee == 0:
		_add("senza_linee" + s)
	_add("profondita" + s, prof)
	if dx and sx:
		_add("ampiezza" + s)
	# coppie nello stesso spazio (portatore compreso) e compagni sulla linea di passaggio di un altro
	var tutti: Array = mates.duplicate()
	tutti.append(c)
	for i in tutti.size():
		for j in range(i + 1, tutti.size()):
			var a: R.Player = tutti[i]
			var bb: R.Player = tutti[j]
			if C.hyp(a.x - bb.x, a.y - bb.y) < COPPIA_D:
				_add("coppie" + s)
	for q: R.Player in mates:
		var dq: float = C.hyp(q.x - c.x, q.y - c.y)
		if dq < LINEA_MIN:
			continue
		for r: R.Player in mates:
			if r == q:
				continue
			var si := C.segInfo(r.x, r.y, c.x, c.y, q.x, q.y)
			if si[1] > 0.15 and si[1] < 0.9 and si[0] < STESSA_LINEA:
				_add("stessa_linea" + s)
				break


## corsa senza palla verso la porta avversaria: da che parte passa rispetto al difensore più vicino
func _taglio(m, q: R.Player, tm: int, dir: float, s: String) -> void:
	var v: float = C.hyp(q.vx, q.vy)
	if v < TAGLIO_V or q.vy * dir < TAGLIO_AVANTI or q.y * dir < -10.0:
		return
	var b: R.Ball = m.ball
	var dd: R.Player = null
	var md: float = TAGLIO_DIF_R
	for o: R.Player in m.players:
		if o.team == tm or o.off or o.pos == "P":
			continue
		if o.y * dir < q.y * dir - 1.0:
			continue # già alle spalle del taglio
		var d: float = C.hyp(o.x - q.x, o.y - q.y)
		if d < md:
			md = d
			dd = o
	_add("tagli" + s)
	if dd == null:
		_add("tagli_liberi" + s)
		return
	# la corsa fino alla meta (al massimo TAGLIO_GUARDA m) passa addosso al difensore?
	var ux: float = q.tx - q.x
	var uy: float = q.ty - q.y
	var lu: float = C.hyp(ux, uy)
	if lu < 0.5:
		ux = q.vx
		uy = q.vy
		lu = v
	var k: float = minf(lu, TAGLIO_GUARDA) / maxf(lu, 0.01)
	var si := C.segInfo(dd.x, dd.y, q.x, q.y, q.x + ux * k, q.y + uy * k)
	if si[1] > 0.05 and si[1] < 0.98 and si[0] < TAGLIO_ADDOSSO:
		_add("tagli_addosso" + s)
		return
	# lato del pallone o lato cieco del difensore (pallone centrale rispetto a lui: non si conta)
	var lb: float = b.x - dd.x
	if absf(lb) < 1.5:
		_add("tagli_centrali" + s)
		return
	if signf(q.x - dd.x) == signf(lb):
		_add("tagli_lato_palla" + s)
	else:
		_add("tagli_lato_cieco" + s)


# ------------------------------------------------------------ stampa
static func _pct(a: float, b: float) -> String:
	return "-" if b <= 0.0 else "%.1f%%" % (100.0 * a / b)


static func _media(a: float, b: float) -> String:
	return "-" if b <= 0.0 else "%.2f" % (a / b)


## indicatori riassunti per squadra (anche per tools/allena_cervello.gd)
static func indicatori(d: Dictionary, s: String) -> Dictionary:
	var camp: float = maxf(1.0, _v(d, "camp" + s))
	var n: float = maxf(1.0, _v(d, "partite"))
	var tagli: float = maxf(1.0, _v(d, "tagli" + s) - _v(d, "tagli_liberi" + s) - _v(d, "tagli_centrali" + s))
	return {
		"incontro": _v(d, "incontro" + s) / maxf(1.0, _v(d, "vicini" + s)),
		"addosso": _v(d, "addosso" + s) / maxf(1.0, _v(d, "mate_libero" + s)),
		"coppie": _v(d, "coppie" + s) / camp,
		"stessa_linea": _v(d, "stessa_linea" + s) / camp,
		"linee": _v(d, "linee" + s) / camp,
		"linee_avanti": _v(d, "linee_avanti" + s) / camp,
		"senza_linee": _v(d, "senza_linee" + s) / camp,
		"profondita": _v(d, "profondita" + s) / camp,
		"in_fuorigioco": _v(d, "in_fuorigioco" + s) / camp,
		"ampiezza": _v(d, "ampiezza" + s) / camp,
		"tagli_addosso": _v(d, "tagli_addosso" + s) / tagli,
		"tagli_lato_palla": _v(d, "tagli_lato_palla" + s) / tagli,
		"tagli_lato_cieco": _v(d, "tagli_lato_cieco" + s) / tagli,
		"ric_spazio": _v(d, "ric_spazio" + s) / maxf(1.0, _v(d, "ric" + s)),
		"ric_libere": _v(d, "ric_libere" + s) / maxf(1.0, _v(d, "ric" + s)),
		"pass_ok": _v(d, "ric" + s) / maxf(1.0, _v(d, "ric" + s) + _v(d, "pass_persi" + s)),
		"ric_avanti": _v(d, "ric_avanti" + s) / maxf(1.0, _v(d, "ric" + s)),
		"occasioni": _v(d, "occasioni" + s) / n,
		"xg": _v(d, "xg" + s) / n,
		"tiri": _v(d, "tiri" + s) / n,
		"gol": _v(d, "gol" + s) / n,
		"fuorigioco": _v(d, "fuorigioco" + s) / n,
	}


static func stampa(d: Dictionary, opz: Dictionary) -> void:
	var n: float = maxf(1.0, _v(d, "partite"))
	print("=== misura cervello: %d partite, cervello %s, modo %s, tempo %s s ===" % [int(n), opz.get("cervello", "0"),
		opz.get("modo", "dito"), opz.get("tempo", "60")])
	print("COSTO motore %.1f µs a passo (%d passi)" % [_v(d, "us_motore") / maxf(1.0, _v(d, "passi_motore")), int(_v(d, "passi_motore"))])
	print("RISULTATI V/N/P %d/%d/%d (squadra 0) · gol %.2f-%.2f · tiri %.2f-%.2f · in porta %.2f-%.2f" % [int(_v(d, "vinte")),
		int(_v(d, "pari")), int(_v(d, "perse")), _v(d, "gol_u") / n, _v(d, "gol_c") / n, _v(d, "tiri_u") / n,
		_v(d, "tiri_c") / n, _v(d, "inporta_u") / n, _v(d, "inporta_c") / n])
	for s: String in ["_u", "_c"]:
		var i := indicatori(d, s)
		print("--- %s" % ("squadra 0 (persona)" if s == "_u" else "squadra 1 (CPU)"))
		print("  corre incontro al portatore libero %.1f%% (compagni entro 15 m) · addosso sotto 8 m %.1f%% · coppie sotto 6 m %.2f · sulla stessa linea %.2f" % [
			100.0 * i.incontro, 100.0 * i.addosso, i.coppie, i.stessa_linea])
		print("  linee libere %.2f (in avanti %.2f, nessuna %.1f%%) · profondità %.2f · in fuorigioco %.2f · ampiezza %.1f%%" % [
			i.linee, i.linee_avanti, 100.0 * i.senza_linee, i.profondita, i.in_fuorigioco, 100.0 * i.ampiezza])
		print("  tagli %d: addosso al difensore %.1f%% · lato palla %.1f%% · lato cieco %.1f%% (liberi %d, centrali %d)" % [
			int(_v(d, "tagli" + s)), 100.0 * i.tagli_addosso, 100.0 * i.tagli_lato_palla, 100.0 * i.tagli_lato_cieco,
			int(_v(d, "tagli_liberi" + s)), int(_v(d, "tagli_centrali" + s))])
		print("  ricezione: spazio %.2f m · libere %.1f%% · avanti %.1f m · passaggi riusciti %.1f%% · occasioni %.2f · xG %.2f · tiri %.2f · gol %.2f · fuorigioco %.2f" % [
			i.ric_spazio, 100.0 * i.ric_libere, i.ric_avanti, 100.0 * i.pass_ok, i.occasioni, i.xg, i.tiri, i.gol, i.fuorigioco])
