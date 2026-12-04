# Guida dei menu (scripts/menu/guida.gd, velo_guida.gd; Luis 2026-12-04): stato nel salvataggio, ordine della casa,
# passi delle schermate col ‹ in fondo, Salta e Rivedi, posto della scritta (in basso se il bersaglio è in alto).
# I bersagli nelle schermate vere e il velo coi tocchi sono in controlli_menu.gd (test_guida_*).
extends "test_base.gd"

const Guida := preload("res://scripts/menu/guida.gd")
const Velo := preload("res://scripts/menu/velo_guida.gd")


func test_salvataggio_vecchio_senza_guida_parte_dalla_prima_voce() -> bool:
	# Arrange
	var s := {"squad": []}
	# Act
	var g := Guida.stato(s)
	# Assert
	eq(g.hub, 0, "casa dalla prima voce")
	eq(g.spenta, false, "accesa")
	check(g.viste is Dictionary and (g.viste as Dictionary).is_empty(), "nessuna schermata vista")
	check(s.has("guida"), "chiave nuova nel salvataggio")
	return done()


func test_casa_una_voce_alla_volta_e_gioca_per_ultima() -> bool:
	var s := {}
	eq(Guida.HUB[0][0], "rosa", "si comincia dalla Rosa")
	eq(Guida.HUB[-1][0], "gioca", "si finisce con GIOCA")
	check(bool(Guida.HUB[-1][2]), "GIOCA va toccato")
	for i in Guida.HUB.size():
		eq(Guida.voce_hub(s), i, "voce %d" % i)
		Guida.avanza_hub(s)
	eq(Guida.voce_hub(s), -1, "casa finita")
	Guida.avanza_hub(s)
	eq(Guida.voce_hub(s), -1, "non va oltre")
	return done()


func test_ogni_voce_da_toccare_della_casa_ha_la_sua_guida() -> bool:
	for v: Array in Guida.HUB:
		if bool(v[2]) and v[0] != "gioca":
			check(Guida.PASSI.has(v[0]), "%s ha i suoi passi" % v[0])
	return done()


func test_passi_della_rosa_finiscono_col_tasto_indietro_e_poi_non_tornano() -> bool:
	var s := {}
	var p := Guida.passi(s, "rosa")
	eq(p.size(), (Guida.PASSI.rosa as Array).size() + 1, "passi della Rosa più il ‹")
	eq(p[-1][0], "indietro", "ultimo passo: il tasto ‹")
	var chiavi: Array = p.map(func(x: Array) -> String: return x[0])
	for k: String in ["formazione", "attacco", "difesa", "piazzati", "slot", "carta", "campo", "panchina"]:
		check(k in chiavi, "la Rosa spiega %s" % k)
	Guida.segna_vista(s, "rosa")
	eq(Guida.passi(s, "rosa").size(), 0, "vista: la seconda volta niente guida")
	eq(Guida.passi(s, "pacchetti").size(), (Guida.PASSI.pacchetti as Array).size() + 1, "le altre restano")
	eq(Guida.passi(s, "editor").size(), 0, "schermata senza guida")
	eq((Guida.PASSI.rosa as Array).size() + 1, p.size(), "PASSI non cambiato da passi()")
	return done()


func test_salta_spegne_e_rivedi_ricomincia() -> bool:
	Guida.abilitata = true   # (run_tests la spegne per le schermate)
	var s := {"x": 1}
	Guida.avanza_hub(s)
	Guida.segna_vista(s, "rosa")
	Guida.salta(s)
	check(not Guida.attiva(s), "saltata: spenta")
	Guida.ricomincia(s)
	check(Guida.attiva(s), "rivedi: accesa")
	eq(Guida.voce_hub(s), 0, "dalla prima voce")
	eq(Guida.passi(s, "rosa").size(), (Guida.PASSI.rosa as Array).size() + 1, "anche le schermate da capo")
	check(not Guida.attiva({}), "senza carriera niente guida")
	Guida.abilitata = false
	check(not Guida.attiva(s), "spenta nelle prove: mai attiva")
	return done()


func test_ricomincia_da_capo_tiene_la_guida() -> bool:
	Guida.abilitata = true
	var c := Carriera.new()
	c.percorso = "user://test_guida_ricomincia.json"
	c.create("Prova Guida", 3, 7)
	check(Guida.attiva(c.s), "carriera nuova: guida accesa")
	Guida.salta(c.s)
	c.ricomincia()
	check(not Guida.attiva(c.s), "dopo Ricomincia da capo la guida resta saltata")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(c.percorso))
	Guida.abilitata = false
	return done()


func test_scritta_in_basso_se_il_bersaglio_sta_in_alto() -> bool:
	var area := Rect2(0, 40, 390, 770)
	var sopra := Rect2(16, 52, 358, 120)
	var sotto := Rect2(16, 678, 358, 120)
	check(not Velo.scegli_in_basso(Rect2(), sopra, sotto, area), "senza bersaglio: in alto")
	check(Velo.scegli_in_basso(Rect2(16, 70, 120, 60), sopra, sotto, area), "bersaglio sotto la scritta in alto: in basso")
	check(Velo.scegli_in_basso(Rect2(16, 250, 120, 60), sopra, sotto, area), "bersaglio nella parte alta: in basso")
	check(not Velo.scegli_in_basso(Rect2(16, 500, 120, 60), sopra, sotto, area), "bersaglio in basso: in alto")
	check(not Velo.scegli_in_basso(Rect2(16, 700, 120, 60), sopra, sotto, area), "bersaglio sotto la scritta in basso: in alto")
	check(not Velo.scegli_in_basso(Rect2(0, 0, 390, 844), sopra, sotto, area), "bersaglio grande quanto lo schermo: dove copre uguale, in alto")
	return done()
