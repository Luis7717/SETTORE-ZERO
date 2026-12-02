# Obiettivi giornalieri e traguardi (scripts/carriera/obiettivi.gd, Luis 2026-12-02): 3 al giorno sempre uguali per
# la stessa data, crediti una volta sola, bonus dei tre, giorno nuovo da capo; traguardi dalle soglie basse alle alte,
# anche per ruolo del posto (assist dei COC); salvataggio vecchio senza la chiave.
extends "test_base.gd"

const Salv := preload("res://scripts/carriera/salvataggio.gd")
const CarrieraScript := preload("res://scripts/carriera/carriera.gd")
const Ob := preload("res://scripts/carriera/obiettivi.gd")
const DIR := "user://prove_carriera/"


func _nuova(nome_file: String, seme: int = 41) -> CarrieraScript:
	DirAccess.make_dir_recursive_absolute(DIR)
	var c := CarrieraScript.new()
	c.percorso = DIR + nome_file
	Salv.cancella(c.percorso)
	c.create("Prova Obiettivi", 2, seme)
	return c


# esito finto di una partita: mie-loro, giocatori [{ruolo, champ, conti}]
static func _esito(mie: int, loro: int, giocatori: Array = []) -> Dictionary:
	return {"me": 0, "gol_a": mie, "gol_b": loro, "abbandonata": false, "tabellino": {"giocatori": giocatori}}


func test_tre_al_giorno_sempre_uguali_e_diversi() -> bool:
	var c := _nuova("ob_giorno.json")
	var a := Ob.del_giorno(c.s, "2026-12-02")
	var b := Ob.del_giorno(c.s, "2026-12-02")
	eq(a.size(), Ob.QUANTI_AL_GIORNO, "3 obiettivi")
	eq(str(a), str(b), "stessa data: stessi")
	var chiavi := {}
	for g: Array in a:
		chiavi[g[2]] = true
	eq(chiavi.size(), a.size(), "chiavi diverse")
	var diversi := false
	for d in range(3, 15):
		if str(Ob.del_giorno(c.s, "2026-12-%02d" % d)) != str(a):
			diversi = true
	check(diversi, "altri giorni, altri obiettivi")
	c.reset()
	return done()


func test_crediti_una_volta_e_bonus_dei_tre() -> bool:
	var c := _nuova("ob_crediti.json")
	var giorno := "2026-12-02"
	var soldi := int(c.s.money)
	# partite enormi: fanno tutti i giornalieri possibili (al massimo ne servono 3: "Gioca 3 partite")
	var tutti := [{"ruolo": "ATT", "champ": true, "conti": {"gol": 7, "assist": 3, "in_porta": 9, "dribbling": 5,
		"contrasti": 4, "intercetti": 4, "passaggi": 50, "gol_testa": 1}}]
	var e := _esito(7, 0, tutti)
	Ob.dopo_partita(c, e, null, giorno)
	Ob.dopo_partita(c, e, null, giorno)
	Ob.dopo_partita(c, e, null, giorno)
	var gg := Ob.giornalieri(c.s, giorno)
	check(gg.all(func(g: Dictionary) -> bool: return g.completato), "tre partite così fanno tutti e tre")
	check(c.s.obiettivi.tutti, "bonus dei tre dato")
	check(int(c.s.money) > soldi, "crediti dati (%d)" % (int(c.s.money) - soldi))
	var prima := int(c.s.money)
	var di_nuovo := Ob.dopo_partita(c, e, null, giorno)
	check(not di_nuovo.any(func(x: Dictionary) -> bool: return x.tipo != "traguardo"), "giornalieri e bonus una volta sola")
	var dai_traguardi := 0
	for x: Dictionary in di_nuovo:
		dai_traguardi += int(x.crediti)
	eq(int(c.s.money) - prima, dai_traguardi, "dopo, solo i crediti dei traguardi nuovi")
	var domani := Ob.giornalieri(c.s, "2026-12-03")
	check(domani.all(func(g: Dictionary) -> bool: return not g.completato), "domani nessuno fatto")
	check(not c.s.obiettivi.tutti, "domani niente bonus ancora")
	c.reset()
	return done()


func test_traguardi_dalle_soglie_basse_alle_alte() -> bool:
	var c := _nuova("ob_traguardi.json")
	var giorno := "2026-12-02"
	var e := _esito(2, 1, [{"ruolo": "COC", "champ": false, "conti": {"assist": 2}},
		{"ruolo": "ATT", "champ": true, "conti": {"gol": 2}}])
	var fatti := Ob.dopo_partita(c, e, null, giorno)
	var testi: Array = fatti.filter(func(x: Dictionary) -> bool: return x.tipo == "traguardo").map(func(x: Dictionary) -> String: return x.testo)
	check(testi.has("Gioca la prima partita"), "prima partita: subito un traguardo")
	check(testi.has("Vinci la prima partita"), "prima vittoria")
	check(not testi.any(func(t: String) -> bool: return t.contains("COC")), "2 assist coi COC: non ancora 3")
	var coc: Dictionary = Ob.traguardi(c.s).filter(func(t: Dictionary) -> bool: return t.chiave == "assist_COC")[0]
	eq(int(coc.totale), 2, "assist dei COC contati")
	eq(int(coc.soglia), 3, "prossima soglia 3")
	var dopo := Ob.dopo_partita(c, e, null, giorno)
	check(dopo.any(func(x: Dictionary) -> bool: return str(x.testo).contains("COC")), "4 assist coi COC: traguardo dei 3")
	var partite: Dictionary = Ob.traguardi(c.s).filter(func(t: Dictionary) -> bool: return t.chiave == "partite")[0]
	eq(int(partite.soglia), 5, "dopo 2 partite la prossima è 5")
	eq(int(partite.fatti), 1, "una stella")
	for k: String in Ob.TRAGUARDI: # le soglie salgono e anche i crediti
		var t: Array = Ob.TRAGUARDI[k]
		eq((t[1] as Array).size(), (t[2] as Array).size(), "%s: soglie e crediti" % k)
		for i in range(1, (t[1] as Array).size()):
			check(int(t[1][i]) > int(t[1][i - 1]) and int(t[2][i]) > int(t[2][i - 1]), "%s: sale" % k)
	c.reset()
	return done()


func test_fine_stagione_e_champions() -> bool:
	var st := Ob.conti_stagione({"season": {"div": 1, "newDiv": 0, "pos": 2}})
	eq(int(st.get("promozioni", 0)), 1, "promozione")
	st = Ob.conti_stagione({"season": {"div": 0, "newDiv": 0, "pos": 1}, "coppa": {"vinta": true}})
	eq(int(st.get("scudetti", 0)), 1, "Prima Divisione vinta")
	eq(int(st.get("champions", 0)), 1, "Champions vinta")
	eq(Ob.conti_stagione(null).size(), 0, "senza risultato niente")
	return done()


func test_salvataggio_vecchio_senza_obiettivi() -> bool:
	var s := {"money": 100}
	Ob.prepara(s)
	check(s.obiettivi is Dictionary and s.obiettivi.presi is Dictionary and s.obiettivi.fatti is Array, "valori predefiniti")
	eq(str(s.obiettivi.giorno), "", "nessun giorno ancora")
	return done()
