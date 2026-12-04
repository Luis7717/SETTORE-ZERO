# Misura di dove stanno le ali (AD/AS: attaccanti larghi, |bx| > 0,6) quando la loro squadra difende (non è un test:
# il runner lo ignora). Luis 2026-12-04: "le ali tornano troppo indietro in fase difensiva". Partite vere a livello di
# motore con le opzioni del gioco, moduli con le ali (4-3-3, 3-4-3, 4-2-4, 4-3-3 offensivo), tutte e due le squadre
# CPU (con --dito la squadra 0 è la persona simulata, tools/dito_motore.gd: le sue ali sono compagni CPU, humanDefend).
# Ogni CAMPIONE_S secondi col pallone in mano agli avversari si guarda ogni ala: metri dalla propria linea di
# fondo (posizione, meta, posto difensivo), quanto sta dietro il pallone, quante volte è negli ultimi 30 m, quante
# volte la marcatura la tira più giù del suo posto. Diviso per zona del pallone.
#   $G --headless --path godot -s res://tools/misura_ali.gd -- --partite=8 [--seme=1] [--tempo=90] [--dito] [--zone=0]
extends SceneTree

const H := preload("res://tests/harness.gd")
const R := preload("res://sim/records.gd")
const Stili := preload("res://sim/stili.gd")
const Dito := preload("res://tools/dito_motore.gd")

const CAMPIONE_S := 0.2
const FONDO_M := 30.0          # ala negli ultimi tanti metri della propria metà = "in fondo"
const DIETRO_M := 5.0          # ala più indietro del pallone di tanto = dietro la palla
const TIRATA_M := 3.0          # meta più giù del posto difensivo di tanto = tirata giù dalla marcatura
const MODULI := ["4-3-3", "3-4-3", "4-2-4", "4-3-3 offensivo"]
const ZONE := ["sua_area", "sua_meta", "loro_meta"]   # pallone: ultimi 33 m nostri, fino a metà campo, oltre

var tot := {}
var dito_on := false
var zone_on := true


func _init() -> void:
	var opz := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			opz[kv[0]] = kv[1] if kv.size() > 1 else "1"
	dito_on = opz.has("dito")
	zone_on = opz.get("zone", "1") == "1"
	var partite := int(opz.get("partite", "8"))
	var seme0 := int(opz.get("seme", "1"))
	for k in partite:
		_partita(seme0 + k, float(opz.get("tempo", "90")))
	_stampa(partite)
	H.disposeAll()
	quit(0)


func _add(k: String, v: float = 1.0) -> void:
	tot[k] = float(tot.get(k, 0.0)) + v


func _partita(sd: int, tempo: float) -> void:
	var ta := H.mkTeam("A", 62.0, sd * 7 + 1, MODULI[sd % MODULI.size()])
	var tb := H.mkTeam("B", 62.0, sd * 13 + 5, MODULI[(sd + 1) % MODULI.size()])
	var st := Stili.perSquadra(sd, "Real", 62.0, String(tb.formation))
	tb["stileAtt"] = st.get("att", "equilibrato")
	tb["stileDif"] = st.get("dif", "equilibrata")
	var extra := {"portaAuto": true, "testa": true, "rifiniture": true, "falli": true, "contatti": true, "attacco": true,
		"retropassaggio": true, "cervello": true, "zone": zone_on}
	var m := H.newMatch(sd, tempo, [dito_on, false], ta, tb, "", extra)
	var dito: Dito = Dito.new(sd * 31 + 7) if dito_on else null
	var t := 0.0
	var frames := 0
	while m.phase != "full" and frames < 60 * 60 * 30:
		frames += 1
		if dito != null:
			dito.passo(m, H.DT, H.DT)
		m.step(H.DT)
		if m.phase == "half":
			m.startSecondHalf()
		m.events.clear()
		t += H.DT
		if t >= CAMPIONE_S:
			t -= CAMPIONE_S
			_campione(m)


func _campione(m) -> void:
	var b = m.ball
	if m.phase != "play" or b.owner == null:
		return
	var tm: int = 1 - b.owner.team
	var dir: float = -1.0 if tm else 1.0
	var bd: float = b.y * dir + m.HL
	var z: String = ("u_" if m.human[tm] else "c_") + (ZONE[0] if bd < 33.0 else (ZONE[1] if bd < 50.0 else ZONE[2]))
	for p: R.Player in m.players:
		if p.team != tm or p.off or p.pos != "A" or absf(p.bx) <= 0.6:
			continue
		if m.human[tm] and (p == m.ctrl[tm] or m.runs[tm].any(func(r) -> bool: return r.p == p)):
			continue # quello che muove la persona (dito o linea disegnata) non conta
		var ruolo := "altro"
		if p == m.presser[tm]:
			ruolo = "pressa"
		elif p == m.presser2[tm]:
			ruolo = "pressa2"
		elif p == m.cover[tm]:
			ruolo = "copre"
		_add(z + "_n")
		_add(z + "_" + ruolo)
		var d: float = p.y * dir + m.HL
		var dt: float = p.ty * dir + m.HL
		var an: PackedFloat64Array = m.defAnchor(p)
		var da: float = an[1] * dir + m.HL
		_add(z + "_pos", d)
		_add(z + "_meta", dt)
		_add(z + "_posto", da)
		_add(z + "_palla", bd)
		if d < FONDO_M:
			_add(z + "_fondo")
		if d < bd - DIETRO_M:
			_add(z + "_dietro")
		if ruolo == "altro" and dt < da - TIRATA_M:
			_add(z + "_tirata")
			_add(z + "_tirata_m", da - dt)


func _stampa(partite: int) -> void:
	print("=== ali in difesa: %d partite (u_ = compagni della persona, c_ = CPU) ===" % partite)
	for z0: String in ["u_" + ZONE[0], "u_" + ZONE[1], "u_" + ZONE[2], "c_" + ZONE[0], "c_" + ZONE[1], "c_" + ZONE[2]]:
		var z := z0
		if not tot.has(z + "_n"):
			continue
		var n: float = maxf(1.0, float(tot.get(z + "_n", 0.0)))
		var altro: float = maxf(1.0, float(tot.get(z + "_altro", 0.0)))
		print("%-12s campioni %5d | pallone %4.1f m | ala %4.1f m (meta %4.1f, posto %4.1f) | ultimi %d m %4.1f%% | dietro la palla %4.1f%% | tirata giù dalla marcatura %4.1f%% (%.1f m) | pressa %4.1f%% copre %4.1f%%" % [
			z, int(n), tot.get(z + "_palla", 0.0) / n, tot.get(z + "_pos", 0.0) / n, tot.get(z + "_meta", 0.0) / n,
			tot.get(z + "_posto", 0.0) / n, int(FONDO_M), 100.0 * tot.get(z + "_fondo", 0.0) / n,
			100.0 * tot.get(z + "_dietro", 0.0) / n, 100.0 * tot.get(z + "_tirata", 0.0) / altro,
			tot.get(z + "_tirata_m", 0.0) / maxf(1.0, float(tot.get(z + "_tirata", 0.0))),
			100.0 * (tot.get(z + "_pressa", 0.0) + tot.get(z + "_pressa2", 0.0)) / n, 100.0 * tot.get(z + "_copre", 0.0) / n])
