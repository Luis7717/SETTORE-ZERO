# Misura di chi resta in fuorigioco quando la sua squadra ha il pallone (non è un test: il runner lo ignora). Luis
# 2026-12-04: "in attacco a volte i giocatori vanno in area e rimangono lì in fuorigioco, non capisco come mai".
# Partite vere a livello di motore con le opzioni del gioco; squadra 0 = persona simulata (tools/dito_motore.gd).
# Ogni CAMPIONE_S s col pallone in mano a un compagno si guarda chi è oltre la linea del fuorigioco (in area o no), se
# la sua meta è anche lei oltre la linea (= il motore lo manda lì) o dietro (= sta tornando), e da dove viene la meta
# (corsa in area, taglio anticipato, appoggio, altro). Stampa anche i fuorigioco fischiati. Col dito il tempo va come
# nel gioco (rallenty di duello, fuga e area di tiro, regia del dribbling, come tools/misura_cervello.gd) e le durate
# sono in secondi veri.
#   $G --headless --path godot -s res://tools/misura_fuorigioco.gd -- --partite=8 [--seme=1] [--tempo=90] [--cpu] [--zone=0]
extends SceneTree

const H := preload("res://tests/harness.gd")
const R := preload("res://sim/records.gd")
const Dito := preload("res://tools/dito_motore.gd")
const Regia := preload("res://scripts/partita/dribbling_regia.gd")
const FRAME := 1.0 / 60.0
const TEMPO_K := 14.0

const CAMPIONE_S := 0.2
const OLTRE_M := 0.5           # oltre la linea di tanto = in fuorigioco
const MODULI := ["4-4-2", "4-3-3", "3-5-2", "4-2-3-1"]

var tot := {}
var zone_on := true
var oltre_da := {}             # chiave giocatore -> secondi di fila in fuorigioco


func _init() -> void:
	var opz := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			opz[kv[0]] = kv[1] if kv.size() > 1 else "1"
	zone_on = opz.get("zone", "1") == "1"
	var partite := int(opz.get("partite", "8"))
	var seme0 := int(opz.get("seme", "1"))
	for k in partite:
		_partita(seme0 + k, float(opz.get("tempo", "90")), opz.has("cpu"))
	_stampa(partite)
	H.disposeAll()
	quit(0)


func _add(k: String, v: float = 1.0) -> void:
	tot[k] = float(tot.get(k, 0.0)) + v


func _partita(sd: int, tempo: float, cpu: bool) -> void:
	var ta := H.mkTeam("A", 62.0, sd * 7 + 1, MODULI[sd % 4])
	var tb := H.mkTeam("B", 62.0, sd * 13 + 5, MODULI[(sd + 1) % 4])
	var extra := {"portaAuto": true, "testa": true, "rifiniture": true, "falli": true, "contatti": true, "attacco": true,
		"retropassaggio": true, "cervello": true, "zone": zone_on}
	var m := H.newMatch(sd, tempo, [not cpu, false], ta, tb, "", extra)
	var dito: Dito = null if cpu else Dito.new(sd * 31 + 7)
	var t := 0.0
	var frames := 0
	var ts := 1.0
	var regia := Regia.new()
	oltre_da.clear()
	while m.phase != "full" and frames < 60 * 60 * 60:
		frames += 1
		if dito != null:
			dito.passo(m, FRAME, FRAME * ts)
			var target: float = dito.velocita_voluta(m)
			var rv: float = regia.velocita()
			if rv >= 0.0 and dito.draw_mode == "":
				target = rv
			ts += (target - ts) * minf(1.0, FRAME * regia.k_tempo(TEMPO_K))
			if m.headWin != null and m.headWin.team == 0 and not m.headWin.lost and not m.headWin.aimed:
				m.headExpire()
		if FRAME * ts > 0.0:
			m.step(FRAME * ts)
		if dito != null:
			regia.passo(m, 0, FRAME * ts, ts)
			for e: Dictionary in m.events:
				regia.evento(e, 0)
		if m.phase == "half":
			m.startSecondHalf()
		for e: Dictionary in m.events:
			if String(e.type) == "offside" and e.get("p") != null:
				_add("fischiati_" + ("u" if m.human[e.p.team] else "c"))
		m.events.clear()
		t += FRAME # tempo vero
		if t >= CAMPIONE_S:
			t -= CAMPIONE_S
			_campione(m)


func _campione(m) -> void:
	var b = m.ball
	if m.phase != "play" or b.owner == null:
		oltre_da.clear()
		return
	var tm: int = b.owner.team
	var dir: float = -1.0 if tm else 1.0
	var line: float = maxf(float(m.offLine[tm]), b.y * dir)
	var s: String = "u" if m.human[tm] else "c"
	for p: R.Player in m.players:
		if p.team != tm or p.off or p.pos == "P" or p == b.owner:
			continue
		var key: int = p.team * 11 + p.i
		var over: float = p.y * dir - line
		_add("campioni_" + s)
		if over <= OLTRE_M or p.y * dir < 0.0:
			oltre_da.erase(key)
			continue
		var dur: float = float(oltre_da.get(key, 0.0)) + CAMPIONE_S
		oltre_da[key] = dur
		var area: bool = absf(p.x) < m.BOX_W / 2.0 and p.y * dir > m.HL - m.BOX_D
		_add("oltre_" + s)
		if area:
			_add("oltre_area_" + s)
		if dur >= 2.0:
			_add("oltre_2s_" + s)
		var meta_oltre: bool = p.ty * dir - line > OLTRE_M
		_add(("meta_oltre_" if meta_oltre else "meta_dietro_") + s)
		var perche := "altro"
		if m.boxRun[tm].has(p):
			perche = "corsa_area"
		elif m._gambling(p):
			perche = "taglio"
		elif m.helpers[tm].has(p):
			perche = "appoggio"
		elif m.runs[tm].any(func(r) -> bool: return r.p == p):
			perche = "linea"
		_add("perche_" + perche + "_" + s)
		if meta_oltre:
			_add("perche_meta_" + perche + "_" + s)
		_add("vel_" + s, sqrt(p.vx * p.vx + p.vy * p.vy))
		if dur >= 2.0 and meta_oltre:
			_add("fermo_oltre_" + s)


func _stampa(partite: int) -> void:
	print("=== fuorigioco col pallone nostro: %d partite (u = squadra della persona, c = CPU) ===" % partite)
	for s: String in ["u", "c"]:
		var n: float = maxf(1.0, float(tot.get("campioni_" + s, 0.0)))
		var o: float = maxf(1.0, float(tot.get("oltre_" + s, 0.0)))
		var parti: Array = []
		for k: String in ["corsa_area", "taglio", "appoggio", "linea", "altro"]:
			parti.append("%s %.0f%% (meta oltre %d)" % [k, 100.0 * tot.get("perche_" + k + "_" + s, 0.0) / o, int(tot.get("perche_meta_" + k + "_" + s, 0.0))])
		print("%s: in fuorigioco %.2f%% dei compagni-campione (%d) · in area %.0f%% · da oltre 2 s %.0f%% · meta oltre la linea %.0f%% · fermi oltre da 2 s con meta oltre %d · vel media %.1f m/s · fischiati %d" % [
			s, 100.0 * tot.get("oltre_" + s, 0.0) / n, int(tot.get("oltre_" + s, 0.0)), 100.0 * tot.get("oltre_area_" + s, 0.0) / o,
			100.0 * tot.get("oltre_2s_" + s, 0.0) / o, 100.0 * tot.get("meta_oltre_" + s, 0.0) / o, int(tot.get("fermo_oltre_" + s, 0.0)),
			tot.get("vel_" + s, 0.0) / o, int(tot.get("fischiati_" + s, 0.0))])
		print("   perché: " + " · ".join(parti))
