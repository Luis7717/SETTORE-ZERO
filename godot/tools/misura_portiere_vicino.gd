# Tiri della persona da vicino contro il portiere della CPU (Luis 2026-12-04: "se un giocatore è davanti al portiere da
# solo ma defilato il portiere para sempre il tiro, anche facendolo a giro... la rapidità di tuffo deve essere
# contestuale anche dalla distanza a cui il tiro parte"). Non è un test.
# Tiratore solo (difesa parcheggiata), portiere della CPU con le opzioni del gioco (parata, rifiniture), messo dove lo
# mette la sua IA col pallone fermo lì (piazzato) o al centro della linea (--linea). Per zona del tiro (centrale vicino
# 6-9 m, centrale 10-14 m, defilato 8-14 m di lato a 6-12 m dalla linea, lontano 20-25 m) e mira (palo lontano, palo
# vicino, addosso al portiere; dritto = rasoterra; giro / giroL = a giro sul palo lontano, pancia verso il campo o
# verso la linea di fondo) stampa i gol in % dei tiri in porta.
#   $G --headless --path godot -s res://tools/misura_portiere_vicino.gd -- [--n=24] [--tir=70] [--linea] [--righe]
#   [--por=70] [--zona=defilato] [--mira=giro]
extends SceneTree

const H := preload("res://tests/harness.gd")
const C := preload("res://sim/core.gd")
const R := preload("res://sim/records.gd")
const SimMatchScript := preload("res://sim/match.gd")
const DT := 1.0 / 60.0
const POR := [55.0, 70.0, 85.0]
const ZONE := ["centrale6-9", "centrale10-14", "defilato", "lontano20-25"]
const MIRE := ["lontano", "vicino", "addosso", "giro", "giroL"]
const PALO := 3.1  # mira sul palo: tanti metri dal centro della porta


func _init() -> void:
	var n := 24
	var tir := 70.0
	var linea := false
	var righe := false
	var pors: Array = POR
	var zone: Array = ZONE
	var mire: Array = MIRE
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--tir="):
			tir = float(a.substr(6))
		elif a == "--linea":
			linea = true
		elif a == "--righe":
			righe = true
		elif a.begins_with("--por="):
			pors = [float(a.substr(6))]
		elif a.begins_with("--zona="):
			zone = [a.substr(7)]
		elif a.begins_with("--mira="):
			mire = [a.substr(7)]
	print("== tiri della persona (tir %d) contro il portiere della CPU %s: gol %% dei tiri in porta (tiri in porta) ==" % [tir, "sulla linea" if linea else "piazzato"])
	for por: float in pors:
		print("-- por %d --" % por)
		for z: String in zone:
			var celle := PackedStringArray()
			for mira: String in mire:
				var v := cella(z, mira, tir, por, n, linea, righe)
				celle.append("%-7s %3d%% (%2d)" % [mira, roundi(100.0 * v[0] / maxf(1, v[1])), v[1]])
			print("%-14s | %s" % [z, " | ".join(celle)])
	quit()


## posizione del tiratore per zona e seme: [x, distanza dalla linea di porta]
static func posto(z: String, sd: int) -> Array:
	var lato: float = 1.0 if sd % 2 == 0 else -1.0
	match z:
		"centrale6-9":
			return [float(sd % 5 - 2) * 1.0, 6.0 + float(sd % 4)]
		"centrale10-14":
			return [float(sd % 5 - 2) * 1.5, 10.0 + float(sd % 5)]
		"defilato":
			return [lato * (8.0 + float(sd % 4) * 2.0), 6.0 + float((sd / 2) % 4) * 2.0]
		_:
			return [float(sd % 5 - 2) * 3.0, 20.0 + float(sd % 6)]


## [gol, tiri in porta]
static func cella(z: String, mira: String, tir: float, por: float, n: int, linea: bool, righe: bool) -> Array:
	var gol := 0
	var tot := 0
	for sd in range(1, n + 1):
		var ps := posto(z, sd)
		var r := tiro(sd, float(ps[0]), float(ps[1]), mira, tir, por, linea)
		var m: SimMatchScript = r[0]
		var s: R.Shot = m.ball.shot
		if s == null or not s.on:
			H.disposeAll()
			continue
		tot += 1
		var e := esito(m)
		if e == "gol":
			gol += 1
		if not righe:
			e = e.get_slice(" ", 0)
		if righe:
			print("  %s %s por %d sd %d: da (%.1f, %.1f) gk (%.1f, %.1f) cx %.2f ch %.2f tc %.2f reaz %.2f -> %s" % [z, mira, por, sd, ps[0], ps[1], r[1], r[2], s.cx, s.ch, s.tc, r[3], e])
		H.disposeAll()
	return [gol, tot]


## [partita col tiro appena partito, x del portiere, distanza del portiere dalla linea, reazione]
static func tiro(sd: int, sx: float, dist: float, mira: String, tir: float, por: float, linea: bool) -> Array:
	var m := H.scene(sd, [true, false])
	m.paraCtl = true
	m.rifiniture = true
	m.paraSeed = sd
	var k: R.Player = m.team(0)[9]
	H.wake(k, sx, C.HL - dist)
	var gx := 0.0 - sx
	var gy := dist
	var dd := C.hyp(gx, gy)
	k.fx = gx / dd
	k.fy = gy / dd
	k.st.tir = tir
	var g := m.gk(1)
	H.wake(g, 0.0, C.HL - 0.6)
	g.st.por = por
	for key: String in ["tuf", "rif", "pre", "pia"]:
		if g.st.sub.has(key):
			g.st.sub[key] = por
	H.give(m, k)
	if not linea:
		m.att = k.team # (think non è ancora passato: senza, gkAI userebbe chi attaccava prima)
		m.gkAI(g) # dove la sua IA lo mette col pallone fermo lì
		H.wake(g, g.tx, g.ty)
	var lato: float = 1.0 if sx >= 0.0 else -1.0
	if absf(sx) < 0.5:
		lato = 1.0 if sd % 2 == 0 else -1.0 # centrale: palo "vicino" a caso
	var tx: float
	match mira:
		"vicino":
			tx = lato * PALO
		"addosso":
			tx = g.x
		_:
			tx = -lato * PALO
	var th := 0.0
	var sp := {"type": "shot", "tx": tx, "ty": C.HL, "th": th, "human": true, "tratto": true}
	if mira.begins_with("giro"):
		# tratto curvo (25% della corda: effetto quasi pieno) sul palo lontano; "giro" = pancia verso il campo (gira
		# intorno al portiere dalla parte del campo e rientra), "giroL" = pancia verso la linea di fondo
		var corda := C.hyp(tx - sx, dist)
		sp["th"] = 1.0
		sp["curve"] = (lato if mira == "giro" else -lato) * corda * 0.25
	m.kick(k, sp)
	m.events.clear()
	return [m, g.x, C.HL - g.y, g.reactT]


static func esito(m: SimMatchScript) -> String:
	for i in 180:
		m.step(DT)
		for e: Dictionary in m.events:
			if e.type == "save" and e.p.team == 1:
				var g: R.Player = e.p
				return "parata (%s, gk %.2f %.2f, palla %.2f %.2f h %.2f, t %.2f)" % [g.state, g.x, C.HL - g.y, m.ball.x, C.HL - m.ball.y, m.ball.h, i * DT]
			if e.type == "goal":
				return "gol"
		m.events.clear()
		if m.phase != "play":
			return "fuori"
	return "fuori"
