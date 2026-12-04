# Portiere della CPU sui tiri da vicino (Luis 2026-12-04: "se un giocatore è davanti al portiere da solo ma defilato il
# portiere para sempre il tiro, anche facendolo a giro... la rapidità di tuffo deve essere contestuale anche dalla
# distanza a cui il tiro parte"). Con "rifiniture" il tiro che parte vicino al portiere della CPU (Shot.vicino) gli
# lascia meno tempo: reagisce più tardi (match.gd GK_REACT_VICINO), il tuffo arriva meno lontano (parata.gd
# PARA_DIVE_VICINO) e para meno largo (motion.gd GK_PARA_R_VICINO, GK_FETTA_VICINO); col pallone defilato resta vicino
# alla linea sul primo palo (ai.gd _gkDefilato) invece di uscire 4 m sulla strada del tiro sul palo lontano.
# Il tiro addosso resta parato; da lontano niente cambia. Misura: tools/misura_portiere_vicino.gd.
extends "test_base.gd"

const MV := preload("res://tools/misura_portiere_vicino.gd")


## [gol, tiri in porta] su n tiri della persona dalla zona z (vedi misura_portiere_vicino.gd) con la mira data;
## linea = portiere messo al centro della linea invece che dove lo mette la sua IA
func _gol(z: String, mira: String, por: float, linea: bool = false, n: int = 16) -> Array:
	var v: Array = MV.cella(z, mira, 70.0, por, n, linea, false)
	H.disposeAll()
	return v


func _pc(v: Array) -> int:
	return roundi(100.0 * v[0] / maxf(1, v[1]))


func test_vicinanza_secondo_la_distanza_dal_portiere() -> bool:
	near(SimMatchScript.gkVicinoDa(4.0), 1.0, 1e-9, "a 4 m: vicinanza piena")
	near(SimMatchScript.gkVicinoDa(11.0), 0.5, 1e-9, "a metà strada: metà")
	near(SimMatchScript.gkVicinoDa(20.0), 0.0, 1e-9, "da lontano: niente")
	return done()


## tiro della persona da (sx, dist) verso tx; ritorna [tiro, portiere]
func _tiro(sd: int, sx: float, dist: float, tx: float, rif: bool, human1: bool = false) -> Array:
	var m := H.scene(sd, [true, human1])
	m.paraCtl = true
	m.rifiniture = rif
	m.paraSeed = sd
	var k: R.Player = m.team(0)[9]
	H.wake(k, sx, C.HL - dist)
	k.fx = 0.0
	k.fy = 1.0
	var g := m.gk(1)
	H.wake(g, 0.0, C.HL - 0.6)
	g.st.por = 70.0
	H.give(m, k)
	m.kick(k, {"type": "shot", "tx": tx, "ty": C.HL, "th": 0.0, "human": true, "tratto": true})
	return [m.ball.shot, g]


func test_da_vicino_reagisce_piu_tardi_da_lontano_come_prima() -> bool:
	var vic: Array = _tiro(3, 2.0, 7.0, -3.0, true)
	var lon: Array = _tiro(3, 2.0, 22.0, -3.0, true)
	var base_: float = maxf(SimMatchScript.GK_REACT_R_MIN, SimMatchScript.GK_REACT_R - 70.0 * SimMatchScript.GK_REACT_R_RIF)
	check(vic[0].vicino > 0.9, "tiro da 7 m: vicinanza %.2f" % vic[0].vicino)
	check(vic[1].reactT > lon[1].reactT + 0.08, "da vicino reagisce più tardi (%.3f s contro %.3f s)" % [vic[1].reactT, lon[1].reactT])
	eq(lon[0].vicino, 0.0, "da 22 m vicinanza")
	check(lon[1].reactT < base_ * 1.2, "da lontano reazione di prima (%.3f s)" % lon[1].reactT)
	H.disposeAll()
	return done()


func test_senza_rifiniture_e_col_portiere_della_persona_niente_cambia() -> bool:
	var a: Array = _tiro(5, 1.0, 7.0, 3.0, false)
	eq(a[0].vicino, 0.0, "senza rifiniture vicinanza")
	var b: Array = _tiro(5, 1.0, 7.0, 3.0, true, true)
	eq(b[0].vicino, 0.0, "portiere della persona vicinanza")
	H.disposeAll()
	return done()


## dove la IA mette il portiere della CPU col portatore avversario in (bx, distanza dalla linea)
func _posto_portiere(bx: float, dist: float, rif: bool) -> Vector2:
	var m := H.scene(1, [true, false])
	m.rifiniture = rif
	var k: R.Player = m.team(0)[9]
	H.wake(k, bx, C.HL - dist)
	H.give(m, k)
	m.att = 0
	var g := m.gk(1)
	H.wake(g, 0.0, C.HL - 0.6)
	m.gkAI(g)
	var v := Vector2(g.tx, C.HL - g.ty)
	H.disposeAll()
	return v


func test_defilato_resta_sul_primo_palo() -> bool:
	var prima := _posto_portiere(12.0, 8.0, false)
	var ora := _posto_portiere(12.0, 8.0, true)
	note("pallone a 12 m di lato e 8 m dalla linea: portiere prima (%.1f, %.1f m fuori), ora (%.1f, %.1f m fuori)" % [prima.x, prima.y, ora.x, ora.y])
	check(prima.y > 3.0 and prima.x > C.GW / 2.0, "prima usciva oltre il palo e lontano dalla linea")
	check(ora.y <= SimMatchScript.GK_DEFILATO_PROF + 0.01, "ora resta vicino alla linea (%.2f m)" % ora.y)
	check(ora.x > 0.0 and ora.x <= C.GW / 2.0 - SimMatchScript.GK_DEFILATO_PALO + 0.01, "ora sta dentro il primo palo (x %.2f)" % ora.x)
	var c0 := _posto_portiere(1.0, 12.0, false)
	var c1 := _posto_portiere(1.0, 12.0, true)
	check(c0.distance_to(c1) < 1e-6, "pallone davanti alla porta: posto di prima")
	return done()


func test_defilato_palo_lontano_e_tiro_a_giro_entrano() -> bool:
	var lon := _gol("defilato", "lontano", 70.0)
	var giro := _gol("defilato", "giro", 70.0)
	var vic := _gol("defilato", "vicino", 70.0)
	note("defilato, portiere 70: palo lontano %d%%, a giro %d%%, primo palo %d%%" % [_pc(lon), _pc(giro), _pc(vic)])
	check(_pc(lon) >= 40, "rasoterra sul palo lontano: entra spesso (%d%%, prima ~20%%)" % _pc(lon))
	check(_pc(giro) >= 40, "a giro sul palo lontano: entra spesso (%d%%, prima ~5%%)" % _pc(giro))
	check(_pc(vic) <= 45, "il primo palo resta coperto (%d%%)" % _pc(vic))
	return done()


func test_portiere_sulla_linea_da_vicino_conta_la_bravura() -> bool:
	var scarso := _gol("defilato", "lontano", 55.0, true)
	var medio := _gol("defilato", "lontano", 70.0, true)
	var bravo := _gol("defilato", "lontano", 85.0, true)
	note("portiere al centro della linea, defilato sul palo lontano: %d%% / %d%% / %d%% (por 55/70/85)" % [_pc(scarso), _pc(medio), _pc(bravo)])
	check(_pc(medio) >= 25, "col portiere 70 si segna (%d%%, prima ~10%%)" % _pc(medio))
	check(_pc(scarso) > _pc(bravo), "il bravo para di più")
	return done()


func test_tiro_addosso_resta_parato() -> bool:
	for z: String in ["centrale6-9", "centrale10-14"]:
		var v := _gol(z, "addosso", 70.0)
		check(v[0] <= 1, "%s addosso al portiere: parato (%d gol su %d)" % [z, v[0], v[1]])
	return done()


func test_da_lontano_niente_cambia() -> bool:
	for sd in range(1, 13):
		var ps: Array = MV.posto("lontano20-25", sd)
		var r: Array = MV.tiro(sd, float(ps[0]), float(ps[1]), "lontano", 70.0, 70.0, false)
		var m: SimMatchScript = r[0]
		if m.ball.shot != null:
			eq(m.ball.shot.vicino, 0.0, "tiro da %.0f m: vicinanza" % ps[1])
		H.disposeAll()
	var a := _posto_portiere(5.0, 22.0, false)
	var b := _posto_portiere(5.0, 22.0, true)
	check(a.distance_to(b) < 1e-6, "da 22 m il portiere si piazza come prima")
	return done()
