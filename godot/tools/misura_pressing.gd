# Misura della pressione della CPU sul portatore della persona (non è un test). Luis 2026-12-09: "i difensori restano
# indietro e non pressano il portatore". Partite vere col dito finto (tools/dito_motore.gd) e le opzioni del gioco;
# ogni CAMPIONE_S col pallone al portatore della persona (squadra 0, attacca verso +y): avversario più vicino,
# il più vicino tra lui e la porta (davanti), il pressatore scelto davanti o dietro, quante volte nessuno entro
# LIBERO_M, distanza della linea difensiva. Diviso per zona del pallone (metri dalla porta avversaria).
#   $G --headless --path godot -s res://tools/misura_pressing.gd -- --partite=6 [--seme=1] [--tempo=90] [--senza-dito]
extends SceneTree

const H := preload("res://tests/harness.gd")
const R := preload("res://sim/records.gd")
const Stili := preload("res://sim/stili.gd")
const Dito := preload("res://tools/dito_motore.gd")

const CAMPIONE_S := 0.2
const LIBERO_M := 6.0
const DAVANTI_M := 8.0 # nessuno davanti entro tanto: strada libera verso la porta
const ZONE := [["nostra_meta", 50.0, 200.0], ["centro", 32.0, 50.0], ["trequarti", 0.0, 32.0]]

var tot := {}
var senza_dito := false
var righe := false


func _init() -> void:
	var opz := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			opz[kv[0]] = kv[1] if kv.size() > 1 else "1"
	righe = opz.has("righe")
	senza_dito = opz.has("senza-dito") # il portatore va da solo e non passa mai (come prima di disegnare)
	var partite := int(opz.get("partite", "6"))
	var seme0 := int(opz.get("seme", "1"))
	for k in partite:
		_partita(seme0 + k, float(opz.get("tempo", "90")))
	for z: Array in ZONE:
		var n: float = tot.get(z[0] + ".n", 0.0)
		if n == 0.0:
			continue
		print("%-12s campioni %5d · più vicino %4.1f m · davanti %4.1f m · pressatore dietro %3d%% · nessuno entro %d m %3d%% · linea dif. a %4.1f m · uscita %3d%% · davanti oltre %d m %3d%% · solo davanti al portiere %3d%%" % [
			z[0], n, tot[z[0] + ".vic"] / n, tot.get(z[0] + ".dav", 0.0) / maxf(1.0, tot.get(z[0] + ".ndav", 0.0)), int(100.0 * tot.get(z[0] + ".pdietro", 0.0) / n),
			int(LIBERO_M), int(100.0 * tot.get(z[0] + ".libero", 0.0) / n), tot[z[0] + ".linea"] / n,
			int(100.0 * tot.get(z[0] + ".blk", 0.0) / n), int(DAVANTI_M), int(100.0 * tot.get(z[0] + ".davlon", 0.0) / n), int(100.0 * tot.get(z[0] + ".fuga", 0.0) / n)])
	H.disposeAll()
	quit(0)


func _add(k: String, v: float = 1.0) -> void:
	tot[k] = float(tot.get(k, 0.0)) + v


func _partita(sd: int, tempo: float) -> void:
	var ta := H.mkTeam("A", 62.0, sd * 7 + 1, "4-4-2")
	var tb := H.mkTeam("B", 62.0, sd * 13 + 5, ["4-4-2", "4-3-3", "3-5-2", "4-2-3-1"][sd % 4] if false else "4-4-2")
	var st := Stili.perSquadra(sd, "Real", 62.0, String(tb.formation))
	tb["stileAtt"] = st.get("att", "equilibrato")
	tb["stileDif"] = st.get("dif", "equilibrata")
	var extra := {"portaAuto": true, "testa": true, "rifiniture": true, "falli": true, "contatti": true, "attacco": true,
		"retropassaggio": true, "cervello": true, "zone": true}
	var m := H.newMatch(sd, tempo, [true, false], ta, tb, "", extra)
	var dito: Dito = Dito.new(sd * 31 + 7)
	var t := 0.0
	var frames := 0
	while m.phase != "full" and frames < 60 * 60 * 30:
		frames += 1
		if not senza_dito:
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
	if m.phase != "play" or b.owner == null or b.owner.team != 0:
		return
	var c: R.Player = b.owner
	var dg: float = m.HL - c.y
	var z := ""
	for zz: Array in ZONE:
		if dg >= zz[1] and dg < zz[2]:
			z = zz[0]
	var vic := 1e9
	var dav := 60.0
	var linea := 0.0
	var nd := 0
	for o: R.Player in m.players:
		if o.team != 1 or o.off or o.pos == "P":
			continue
		var d: float = Vector2(o.x - c.x, o.y - c.y).length()
		vic = minf(vic, d)
		if o.y > c.y + 0.5:
			dav = minf(dav, d)
		if o.pos == "D":
			linea += o.y - c.y
			nd += 1
	_add(z + ".n")
	_add(z + ".vic", vic)
	if dav >= 60.0:
		_add(z + ".fuga") # nessuno tra lui e la porta: la difesa è già saltata
	else:
		_add(z + ".dav", dav)
		_add(z + ".ndav")
	_add(z + ".linea", linea / maxf(1, nd))
	if vic > LIBERO_M:
		_add(z + ".libero")
	if dav > DAVANTI_M:
		_add(z + ".davlon")
	if m.blocker[1] != null:
		_add(z + ".blk")
	elif righe and z == "trequarti" and dav > DAVANTI_M:
		var pr2: R.Player = m.presser[1]
		var best := ""
		var bd := 1e9
		for o: R.Player in m.players:
			if o.team == 1 and not o.off and o.pos != "P" and o.y > c.y + 0.5 and o != pr2:
				var dd: float = Vector2(o.x - c.x, o.y - c.y).length()
				if dd < bd:
					bd = dd
					best = "%s%d d=%.1f pen=%.1f st=%s" % [o.pos, o.i, dd, m.zonaPen(o, c.x, c.y), o.state]
		print("NULLO c=(%.1f,%.1f) zona=%s presser=%s dy=%.1f · primo davanti %s" % [c.x, dg, m.aggrZona(c, 1),
			("%s%d" % [pr2.pos, pr2.i]) if pr2 else "-", (pr2.y - c.y) if pr2 else 0.0, best])
	var pr: R.Player = m.presser[1]
	if pr != null and pr.y < c.y:
		_add(z + ".pdietro")
