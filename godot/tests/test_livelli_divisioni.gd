# Forza delle squadre del computer (Luis 2026-12-09: "nella seconda divisione aumenta il livello delle squadre verso
# una media di 70-75, per la prima 80-85, per la champions 90-95"). Carriera.DIV_LVL_GODOT / divLvl, salvataggi
# vecchi rialzati una volta (_rialza_livelli, s.livelliDiv), Champions.OSPITI_LVL.
extends "test_base.gd"

const Salv := preload("res://scripts/carriera/salvataggio.gd")
const CarrieraScript := preload("res://scripts/carriera/carriera.gd")
const Champions := preload("res://scripts/carriera/champions.gd")
const DIR := "user://prove_carriera/"


func _nuova(nome_file: String, seme: int = 17) -> CarrieraScript:
	DirAccess.make_dir_recursive_absolute(DIR)
	var c := CarrieraScript.new()
	c.percorso = DIR + nome_file
	Salv.cancella(c.percorso)
	c.create("Prova Livelli", 3, seme)
	return c


func _media(c: CarrieraScript, d: int) -> Array:
	var v: Array = []
	for id: Variant in c.s.divs[d]:
		if id != "me":
			v.append(int(c.s.teams[id].rating))
	var tot := 0
	for x: int in v:
		tot += x
	return [float(tot) / v.size(), v.min(), v.max()]


func test_carriera_nuova_livelli_per_divisione() -> bool:
	var c := _nuova("livelli_a.json")
	var p := _media(c, 0)
	var s2 := _media(c, 1)
	var t := _media(c, 2)
	check(p[1] >= 80 and p[2] <= 85, "Prima Divisione tra 80 e 85 (%d-%d, media %.1f)" % [p[1], p[2], p[0]])
	check(s2[1] >= 70 and s2[2] <= 75, "Seconda Divisione tra 70 e 75 (%d-%d, media %.1f)" % [s2[1], s2[2], s2[0]])
	check(t[1] >= 50 and t[2] <= 60, "Terza come prima, tra 50 e 60 (%d-%d)" % [t[1], t[2]])
	return done()


func test_salvataggio_vecchio_rialzato_una_volta() -> bool:
	var c := _nuova("livelli_b.json")
	var ids: Array = c.s.divs[1].filter(func(id: Variant) -> bool: return id != "me")
	c.s.teams[ids[0]].rating = 60 # fascia del web: 60-70
	c.s.teams[ids[1]].rating = 70
	c.s.erase("livelliDiv")
	c._rialza_livelli()
	eq(int(c.s.teams[ids[0]].rating), 70, "la più debole della fascia vecchia va in fondo a quella nuova")
	eq(int(c.s.teams[ids[1]].rating), 75, "la più forte in cima")
	c.s.teams[ids[0]].rating = 61
	c._rialza_livelli()
	eq(int(c.s.teams[ids[0]].rating), 61, "una volta sola")
	return done()


func test_champions_ospiti_tra_90_e_95() -> bool:
	var c := _nuova("livelli_c.json")
	var tab0: Array = [{"id": "me"}]
	for id: Variant in c.s.divs[0]:
		if id != "me":
			tab0.append({"id": id})
	Champions.qualifica(c, tab0, int(c.s.season) + 1)
	var ch: Dictionary = c.s.champions
	check(ch.ospiti.size() > 0, "squadre inedite")
	for id: Variant in ch.ospiti:
		var r: int = int(ch.ospiti[id].rating)
		check(r >= 90 and r <= 95, "%s: forza %d tra 90 e 95" % [id, r])
	return done()


func test_come_il_web_senza_livelli_godot() -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var c := CarrieraScript.new()
	c.livelliGodot = false
	c.percorso = DIR + "livelli_d.json"
	Salv.cancella(c.percorso)
	c.create("Prova Livelli", 3, 17)
	var p := _media(c, 0)
	check(p[1] >= 70 and p[2] <= 82, "Prima come il web, 70-82 (%d-%d)" % [p[1], p[2]])
	return done()
