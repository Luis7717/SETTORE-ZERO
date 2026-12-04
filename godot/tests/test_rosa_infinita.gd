# Carte infinite (Luis 2026-12-04: "aumenta gli spazi delle carte, rendili infiniti... pulsante che fa lo switch tra
# rosa, panchina e inventario"): la rosa non ha più un massimo (Carriera.rosaInfinita), la panchina sono i
# PANCHINA_MAX convocati (s.panchina, chiave nuova) e gli altri stanno in tribuna. In partita vanno solo titolari e
# panchina; i salvataggi vecchi prendono una panchina predefinita; come il web (rosaInfinita falso) tutto come prima.
extends "test_base.gd"

const Salv := preload("res://scripts/carriera/salvataggio.gd")
const Car := preload("res://scripts/carriera/carriera.gd")
const Pacchetti := preload("res://scripts/carriera/pacchetti.gd")
const CambiPartita := preload("res://scripts/partita/cambi_partita.gd")
const DIR := "user://prove_carriera/"


func _nuova(nome_file: String, seme: int = 77) -> Car:
	DirAccess.make_dir_recursive_absolute(DIR)
	var c := Car.new()
	c.percorso = DIR + nome_file
	Salv.cancella(c.percorso)
	c.create("Prova Rosa", 3, seme)
	return c


## n giocatori in più (copie di un difensore con id nuovo), entrati come dai pacchetti
static func _aggiungi(c: Car, n: int) -> Array:
	var nuovi: Array = []
	for i in n:
		var q: Dictionary = c.s.squad[3].duplicate(true)
		q.id = int(c.s.nextId)
		c.s.nextId = int(c.s.nextId) + 1
		q.name = "Z. Nuovo%d" % i
		q.erase("num")
		q.erase("champ")
		c.s.squad.append(q)
		c.nuovoInRosa(q.id)
		nuovi.append(q.id)
	c.ensureNums()
	return nuovi


func _coerente(c: Car, msg: String) -> void:
	var pan := c.panchinaIds()
	check(pan.size() <= Car.PANCHINA_MAX, "%s: panchina al massimo %d (%d)" % [msg, Car.PANCHINA_MAX, pan.size()])
	var visti := {}
	for id: Variant in pan:
		check(not c.s.lineup.has(id), "%s: in panchina nessun titolare" % msg)
		check(c.player(id) != null, "%s: in panchina solo chi è in rosa" % msg)
		check(not visti.has(id), "%s: nessun doppione in panchina" % msg)
		visti[id] = true
	eq(c.s.lineup.size() + pan.size() + c.tribuna().size(), c.s.squad.size(), "%s: titolari + panchina + tribuna = rosa" % msg)


func test_rosa_senza_limite_coi_pacchetti() -> bool:
	var c := _nuova("infinita.json")
	c.s.money = 999999
	var giri := 0
	while c.s.squad.size() <= Car.SQUAD_MAX + 6 and giri < 40:
		giri += 1
		Pacchetti.apri(c, "bronzo")
		while not Pacchetti.in_attesa(c.s).is_empty():
			if Pacchetti.tieni(c, 0) != "":
				Pacchetti.scarta_nuovo(c, 0)
	check(c.s.squad.size() > Car.SQUAD_MAX, "più di %d giocatori in rosa (%d)" % [Car.SQUAD_MAX, c.s.squad.size()])
	check(not c.rosaPiena(), "la rosa non è mai piena")
	eq(c.panchinaIds().size(), Car.PANCHINA_MAX, "panchina piena: %d convocati" % Car.PANCHINA_MAX)
	check(c.tribuna().size() > 0, "gli altri in tribuna (%d)" % c.tribuna().size())
	_coerente(c, "dopo i pacchetti")
	c.reset()
	return done()


func test_nuovi_in_panchina_poi_in_tribuna() -> bool:
	var c := _nuova("nuovi.json")
	var posto := Car.PANCHINA_MAX - c.panchinaIds().size()
	check(posto > 0, "carriera nuova: posto libero in panchina (%d)" % posto)
	var nuovi := _aggiungi(c, posto + 3)
	for i in nuovi.size():
		eq(c.inPanchina(nuovi[i]), i < posto, "nuovo %d: %s" % [i, "in panchina" if i < posto else "in tribuna"])
	_coerente(c, "nuovi")
	c.reset()
	return done()


func test_partita_solo_con_titolari_e_panchina() -> bool:
	var c := _nuova("partita.json")
	_aggiungi(c, 20)
	var pan := c.panchinaIds()
	var t := c.squadraPartita()
	eq(t.players.size(), 11, "11 titolari")
	var ids: Array = t.bench.map(func(p: Dictionary) -> Variant: return p.id)
	check(ids.size() <= Car.PANCHINA_MAX, "in partita al massimo %d riserve (%d)" % [Car.PANCHINA_MAX, ids.size()])
	for id: Variant in ids:
		check(pan.has(id), "in partita solo i convocati")
	for p: Dictionary in c.tribuna():
		check(not ids.has(p.id), "%s (tribuna) non va in partita" % p.name)
	eq(c.myMatchTeam().bench.size(), pan.size(), "myMatchTeam: la stessa panchina")
	c.reset()
	return done()


func test_scambi_panchina_tribuna_e_titolari() -> bool:
	var c := _nuova("scambi.json")
	var nuovi := _aggiungi(c, 16)
	var trib: Array = c.tribuna().map(func(p: Dictionary) -> Variant: return p.id)
	check(trib.size() >= 2, "qualcuno in tribuna")
	var posto := 9 if not c.player(c.s.lineup[9]).get("champ", false) else 10
	var tit: Variant = c.s.lineup[posto]
	# dalla tribuna non si entra in campo
	c.swap(tit, trib[0])
	eq(c.s.lineup[posto], tit, "titolare ⇄ tribuna: niente")
	# titolare ⇄ panchina: chi esce prende il posto in panchina di chi entra
	var pan := c.panchinaIds()
	var riserva: Variant = pan[2]
	c.swap(tit, riserva)
	eq(c.s.lineup[posto], riserva, "la riserva entra")
	eq(c.panchinaIds()[2], tit, "il titolare uscito va al suo posto in panchina")
	# panchina piena: convocare non si può, scambiare sì
	eq(c.panchinaIds().size(), Car.PANCHINA_MAX, "panchina piena")
	check(c.convoca(trib[0]).begins_with("Panchina piena"), "panchina piena: non si convoca")
	check(c.scambiaRiserve(trib[0], pan[0]), "tribuna ⇄ panchina")
	check(c.inPanchina(trib[0]) and c.inTribuna(pan[0]), "scambiati")
	eq(c.panchinaIds()[0], trib[0], "stesso posto in panchina")
	check(not c.scambiaRiserve(pan[1], pan[3]), "panchina ⇄ panchina: niente")
	# in tribuna e di nuovo in panchina
	var via: Variant = c.panchinaIds()[1]
	check(c.mandaInTribuna(via), "in tribuna")
	check(c.inTribuna(via), "ora è in tribuna")
	eq(c.convoca(trib[1]), "", "c'è un posto: convocato")
	check(c.inPanchina(trib[1]), "ora è in panchina")
	check(not c.mandaInTribuna(c.s.lineup[0]), "un titolare non va in tribuna")
	_coerente(c, "dopo gli scambi")
	# il salvataggio tiene la panchina
	var c2 := Car.new()
	c2.percorso = c.percorso
	check(c2.load(), "si ricarica")
	eq(c2.panchinaIds(), c.panchinaIds(), "stessa panchina dopo il caricamento")
	check(nuovi.size() == 16, "nuovi aggiunti")
	c.reset()
	return done()


# formazione nuova o venduto un titolare: chi esce dal campo va in panchina se c'è posto, la panchina resta coerente
func test_cambi_dei_titolari_tengono_la_panchina_coerente() -> bool:
	var c := _nuova("coerente.json")
	_aggiungi(c, 14)
	for f: String in ["4-3-3", "3-5-2", "4-2-3-1", "4-4-2"]:
		if Car.FORMATIONS.has(f):
			c.s.formation = f
			c.autoLineup()
			_coerente(c, "formazione %s" % f)
	var tit: Variant = c.s.lineup[5]
	if not c.player(tit).get("champ", false):
		eq(Pacchetti.scarta(c, int(tit)), "", "scartato un titolare")
		eq(c.s.lineup.size(), 11, "il buco si riempie")
		_coerente(c, "dopo lo scarto")
	c.reset()
	return done()


# salvataggio vecchio senza s.panchina (24 giocatori, rosa del web): i migliori 12 non titolari, almeno un portiere
func test_salvataggio_vecchio_senza_panchina() -> bool:
	var c := _nuova("vecchio.json")
	_aggiungi(c, Car.SQUAD_MAX - c.s.squad.size())
	eq(c.s.squad.size(), Car.SQUAD_MAX, "24 giocatori come i salvataggi di prima")
	c.s.erase("panchina")
	c.save()
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(c.percorso))
	check(not dati.carriera.has("panchina"), "il file non ha la chiave nuova")
	var c2 := Car.new()
	c2.percorso = c.percorso
	check(c2.load(), "il salvataggio vecchio si carica")
	var pan := c2.panchinaIds()
	eq(pan.size(), Car.PANCHINA_MAX, "panchina di %d" % Car.PANCHINA_MAX)
	eq(c2.tribuna().size(), Car.SQUAD_MAX - 11 - Car.PANCHINA_MAX, "gli altri in tribuna")
	var portieri := pan.filter(func(id: Variant) -> bool: return c2.player(id).pos == "P")
	check(portieri.size() >= 1, "un portiere di riserva in panchina")
	var peggiore_pan := 99
	for id: Variant in pan:
		if c2.player(id).pos != "P":
			peggiore_pan = mini(peggiore_pan, Car.overall(c2.player(id)))
	for p: Dictionary in c2.tribuna():
		if p.pos != "P":
			check(Car.overall(p) <= peggiore_pan, "in tribuna i meno forti (%s %d)" % [p.name, Car.overall(p)])
	_coerente(c2, "salvataggio vecchio")
	c2.save()
	dati = JSON.parse_string(FileAccess.get_file_as_string(c2.percorso))
	check(dati.carriera.get("panchina") is Array, "salvata la chiave nuova")
	c.reset()
	return done()


# come il web (confronti col JS): rosa di 24 al massimo, panchina = tutti i non titolari, niente chiave nuova
func test_come_il_web_tutto_come_prima() -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var c := Car.new()
	c.rosaInfinita = false
	c.percorso = DIR + "web.json"
	Salv.cancella(c.percorso)
	c.create("Prova Web", 3, 77)
	check(not c.s.has("panchina"), "niente s.panchina")
	_aggiungi(c, Car.SQUAD_MAX - c.s.squad.size())
	check(c.rosaPiena(), "24 = rosa piena")
	eq(c.bench().size(), c.s.squad.size() - 11, "panchina = tutti i non titolari")
	eq(c.tribuna(), [], "nessuno in tribuna")
	check(not c.s.has("panchina"), "ancora niente s.panchina")
	c.reset()
	return done()


# nella pausa della partita la panchina cambia (chi esce prende il posto di chi entra), a fine partita torna com'era
func test_panchina_torna_come_prima_dopo_la_partita() -> bool:
	var c := _nuova("pausa.json")
	_aggiungi(c, 10)
	var cambi := CambiPartita.new()
	cambi.ricorda_prima(c)
	var pan_prima := c.panchinaIds().duplicate()
	var lineup_prima: Array = c.s.lineup.duplicate()
	var posto := 9 if not c.player(c.s.lineup[9]).get("champ", false) else 10
	c.swap(c.s.lineup[posto], pan_prima[0], true)
	check(c.panchinaIds() != pan_prima, "in partita la panchina cambia")
	cambi.ripristina(c)
	eq(c.s.lineup, lineup_prima, "titolari come prima")
	eq(c.panchinaIds(), pan_prima, "panchina come prima")
	c.reset()
	return done()
